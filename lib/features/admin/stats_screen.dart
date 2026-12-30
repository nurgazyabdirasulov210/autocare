import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/app_strings.dart';
import '../jobs/jobs_cubit.dart';
import '../services/presentation/price_screen.dart';
import 'stats.dart';
import '../../core/widgets.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int days = 30;

  Widget row(String title, String value) =>
      Card(child: ListTile(title: Text(title), trailing: Text(value)));

  List<Widget> bars(String title, Map<String, int> data) {
    final max = data.values.fold(1, (a, b) => a > b ? a : b);
    final sorted = data.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      ),
      for (final e in sorted.take(5))
        ListTile(
          title: Text('${e.key}: ${e.value}'),
          subtitle: LinearProgressIndicator(value: e.value / max),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final stats = GetStatsUseCase()(context.watch<JobsCubit>().state,
        DateTime.now().subtract(Duration(days: days)));
    return Scaffold(
      appBar: const BigBar('Статистика', 'сервиса'),
      body: Sheet(
          child: ListView(
        children: [
          Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
            for (final d in [7, 30, 365])
              ChoiceChip(
                label: Text('$d ${AppStrings.days}'),
                selected: days == d,
                onSelected: (_) => setState(() => days = d),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const PriceScreen())),
              child: const Text(AppStrings.price),
            ),
          ),
          row(AppStrings.revenue, '${stats.revenue} ${AppStrings.som}'),
          row(AppStrings.orders, '${stats.count}'),
          row(AppStrings.average, '${stats.average} ${AppStrings.som}'),
          row(AppStrings.refusals, '${stats.refusals}%'),
          ...bars(AppStrings.topServices, stats.services),
          ...bars(AppStrings.masterLoad, stats.masterMinutes),
        ],
      )),
    );
  }
}
