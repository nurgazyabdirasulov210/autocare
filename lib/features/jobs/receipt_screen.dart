import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/app_strings.dart';
import '../../core/extensions/extensions.dart';
import '../../core/widgets.dart';
import 'jobs.dart';

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({super.key, required this.job});
  final Job job;

  String _plainText() {
    final buf = StringBuffer()
      ..writeln('${AppStrings.appName} — Квитанция ${job.displayNumber}')
      ..writeln('Авто: ${job.car}')
      ..writeln('Дата: ${job.date.formatted}')
      ..writeln('Мастер: ${job.master}')
      ..writeln('Услуги: ${job.service}');
    if (job.mileageAtService != null) {
      buf.writeln('Пробег: ${job.mileageAtService} ${AppStrings.km}');
    }
    if (job.paymentMethod != null) {
      buf.writeln('Оплата: ${job.paymentMethod!.title}');
    }
    buf.writeln('---');
    for (final i in job.items.where((e) => e.ok != false)) {
      final tag = i.clientOwn
          ? ' (запчасть клиента)'
          : i.isPart
              ? ' x${i.qty}'
              : '';
      buf.writeln('${i.title}$tag: ${i.lineTotal.money}');
    }
    buf.writeln('---');
    buf.writeln('${AppStrings.total}: ${job.total.money}');
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final items = job.items.where((e) => e.ok != false).toList();
    final works = items.where((e) => !e.isPart).toList();
    final parts = items.where((e) => e.isPart).toList();
    final text = _plainText();

    return Scaffold(
      appBar: BigBar('Квитанция', job.displayNumber),
      body: Sheet(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppStrings.appName,
                          style: context.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        StatusBadge(job.status, compact: true),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _meta('Авто', job.car),
                    _meta('Дата', job.date.formatted),
                    _meta('Мастер', job.master),
                    if (job.mileageAtService != null)
                      _meta('Пробег', '${job.mileageAtService} ${AppStrings.km}'),
                    if (job.paymentMethod != null)
                      _meta('Оплата', job.paymentMethod!.title),
                    if (works.isNotEmpty) ...[
                      const Divider(height: 24),
                      Text(
                        AppStrings.works,
                        style: context.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      for (final w in works)
                        _line(
                          w.hours > 0 ? '${w.title} (${w.hours} н/ч)' : w.title,
                          w.lineTotal.money,
                        ),
                    ],
                    if (parts.isNotEmpty) ...[
                      const Divider(height: 24),
                      Text(
                        AppStrings.parts,
                        style: context.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      for (final p in parts)
                        _line(
                          p.clientOwn
                              ? '${p.title} (${AppStrings.clientOwnPart})'
                              : '${p.title} ×${p.qty}',
                          p.clientOwn ? '0 сом' : p.lineTotal.money,
                        ),
                    ],
                    const Divider(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppStrings.total,
                          style: context.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          job.total.money,
                          style: context.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.share_outlined),
              label: const Text(AppStrings.share),
              onPressed: () async {
                try {
                  await Share.share(text);
                } catch (_) {
                  await Clipboard.setData(ClipboardData(text: text));
                  if (context.mounted) context.showSnack(AppStrings.copied);
                }
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.copy),
              label: const Text(AppStrings.copy),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: text));
                if (context.mounted) context.showSnack(AppStrings.copied);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _meta(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            SizedBox(
              width: 72,
              child: Text(label,
                  style: const TextStyle(color: Colors.grey, fontSize: 13)),
            ),
            Expanded(
              child: Text(
                value,
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ],
        ),
      );

  Widget _line(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            const SizedBox(width: 8),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
