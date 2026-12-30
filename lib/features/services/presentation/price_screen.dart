import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection.dart';
import '../../../core/app_strings.dart';
import '../../../core/base/base_state.dart';
import '../../../core/base/result.dart';
import '../../../core/enums/service_category.dart';
import '../../../core/enums/user_role.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/widgets.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../../jobs/booking_screen.dart';
import '../../jobs/jobs.dart';
import '../../jobs/jobs_cubit.dart';
import '../../masters/domain/master.dart';
import '../domain/services.dart';

class PriceScreen extends StatefulWidget {
  const PriceScreen({super.key, this.onBooked});
  final VoidCallback? onBooked;

  @override
  State<PriceScreen> createState() => _PriceScreenState();
}

class _PriceScreenState extends State<PriceScreen> {
  late Future<Result<List<Service>>> _services = _load('');
  ServiceCategory? _selectedCategory;
  String _query = '';

  Future<Result<List<Service>>> _load(String query) =>
      getIt<GetServicesUseCase>()(query);

  bool get _isAdmin {
    final state = context.read<AuthCubit>().state;
    return state is Success<AppUser?> && state.data?.role == UserRole.admin;
  }

  AppUser? get _currentUser {
    final state = context.read<AuthCubit>().state;
    return state is Success<AppUser?> ? state.data : null;
  }

  void _showServiceDetail(Service service) {
    final masterRepo = getIt<MasterRepository>();
    final masters = [
      for (final id in service.masterIds)
        if (masterRepo.getById(id) != null) masterRepo.getById(id)!,
    ];
    final user = _currentUser;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(service.category.icon),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          service.category.title,
                          style: TextStyle(
                            color: context.colors.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          service.title,
                          style: context.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (service.description.isNotEmpty) ...[
                Text(
                  service.description,
                  style: TextStyle(
                    color: context.colors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Цена',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: context.colors.onSurfaceVariant)),
                          Text(
                            '${AppStrings.from} ${service.priceFrom.money}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppStrings.totalDuration,
                              style: TextStyle(
                                  fontSize: 12,
                                  color: context.colors.onSurfaceVariant)),
                          Text(
                            '${service.durationMin} ${AppStrings.minutes}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (masters.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  AppStrings.mastersWhoDo,
                  style: context.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in masters)
                      Chip(
                        avatar: UserAvatar(
                          assetPath: m.avatarAsset,
                          name: m.name,
                          radius: 12,
                        ),
                        label: Text('${m.name} ★ ${m.ratingAvg}'),
                      ),
                  ],
                ),
              ],
              if (user != null && user.role == UserRole.client) ...[
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () async {
                    Navigator.pop(sheetCtx);
                    final job = await Navigator.push<Job>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BookingScreen(
                          ownerId: user.id,
                          clientName: user.name,
                          clientPhone: user.phone,
                          initialServiceTitle: service.title,
                        ),
                      ),
                    );
                    if (job != null && mounted) {
                      try {
                        await context.read<JobsCubit>().save(job);
                      } catch (e) {
                        if (mounted) context.showSnack(e.toString());
                        return;
                      }
                      if (mounted) {
                        context.showSnack(AppStrings.bookingCreated);
                        Navigator.pop(context);
                        widget.onBooked?.call();
                      }
                    }
                  },
                  child: const Text(AppStrings.bookThisService),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _edit(Service? old) async {
    final title = TextEditingController(text: old?.title);
    final price = TextEditingController(text: old?.priceFrom.toString());
    final time = TextEditingController(text: old?.durationMin.toString());
    var category = old?.category ?? ServiceCategory.maintenance;
    final masterIds = <String>{...?old?.masterIds};
    final masters = getIt<MasterRepository>().getAll();
    final repository = getIt<ServiceRepository>();
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
          builder: (dialog, setDialogState) => AlertDialog(
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: title,
                        decoration: const InputDecoration(
                            labelText: AppStrings.service),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<ServiceCategory>(
                        initialValue: category,
                        items: [
                          for (final c in ServiceCategory.values)
                            DropdownMenuItem(value: c, child: Text(c.title)),
                        ],
                        onChanged: (v) => category = v!,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: price,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Цена от, сом'),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: time,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Минуты'),
                      ),
                      if (masters.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Text('Мастера услуги'),
                        for (final master in masters)
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(master.name),
                            value: masterIds.contains(master.id),
                            onChanged: (selected) => setDialogState(() {
                              if (selected == true) {
                                masterIds.add(master.id);
                              } else {
                                masterIds.remove(master.id);
                              }
                            }),
                          ),
                      ],
                    ],
                  ),
                ),
                actions: [
                  if (old != null)
                    TextButton(
                      onPressed: () async {
                        await repository.delete(old.title);
                        if (dialog.mounted) Navigator.pop(dialog);
                      },
                      child: const Text(AppStrings.delete),
                    ),
                  TextButton(
                    onPressed: () async {
                      final cost = int.tryParse(price.text);
                      final minutes = int.tryParse(time.text);
                      final name = title.text.trim();
                      if (name.isEmpty ||
                          name.contains('/') ||
                          cost == null ||
                          minutes == null) {
                        return;
                      }
                      if (cost <= 0 || minutes <= 0) return;
                      await repository.save(
                        Service(name, category, cost, minutes,
                            description: old?.description ?? '',
                            masterIds: masterIds.toList(),
                            remindKm: old?.remindKm,
                            remindMonths: old?.remindMonths),
                        old?.title,
                      );
                      if (dialog.mounted) Navigator.pop(dialog);
                    },
                    child: const Text(AppStrings.save),
                  ),
                ],
              )),
    );
    if (mounted) {
      setState(() => _services = _load(_query));
    }
  }

  List<Widget> _rows(List<Service> list) {
    final masterRepo = getIt<MasterRepository>();
    final filtered = _selectedCategory == null
        ? list
        : list.where((s) => s.category == _selectedCategory).toList();
    if (filtered.isEmpty) {
      return [
        const SizedBox(height: 40),
        const EmptyStateView(
          icon: Icons.search_off,
          title: AppStrings.nothing,
        ),
      ];
    }
    return [
      for (final category in ServiceCategory.values)
        if (filtered.any((s) => s.category == category)) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
            child: Row(
              children: [
                Icon(category.icon,
                    size: 18, color: context.colors.onSurfaceVariant),
                const SizedBox(width: 8),
                Text(
                  category.title,
                  style: context.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          for (final s in filtered.where((s) => s.category == category))
            Card(
              child: ListTile(
                onTap: _isAdmin ? () => _edit(s) : () => _showServiceDetail(s),
                title: Text(
                  s.title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  [
                    '${s.durationMin} ${AppStrings.minutes}',
                    if (s.masterIds.isNotEmpty)
                      s.masterIds
                          .map((id) => masterRepo.getById(id)?.name ?? '')
                          .where((n) => n.isNotEmpty)
                          .join(', '),
                  ].join(' · '),
                ),
                trailing: Text(
                  '${AppStrings.from} ${s.priceFrom.money}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      const SizedBox(height: 24),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: _isAdmin
          ? FloatingActionButton(
              onPressed: () => _edit(null),
              child: const Icon(Icons.add),
            )
          : null,
      appBar: const BigBar('Прайс', 'услуг'),
      body: Sheet(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                decoration: const InputDecoration(
                  labelText: AppStrings.search,
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (q) => setState(() {
                  _query = q;
                  _services = _load(q);
                }),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text(AppStrings.all),
                      selected: _selectedCategory == null,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = null),
                    ),
                  ),
                  for (final cat in ServiceCategory.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat.title),
                        selected: _selectedCategory == cat,
                        onSelected: (_) =>
                            setState(() => _selectedCategory = cat),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: FutureBuilder(
                future: _services,
                builder: (context, snapshot) {
                  return switch (snapshot.data) {
                    null => const Center(child: CircularProgressIndicator()),
                    Ok(:final data) when data.isEmpty => const EmptyStateView(
                        icon: Icons.search_off,
                        title: AppStrings.nothing,
                      ),
                    Ok(:final data) => ListView(children: _rows(data)),
                    Err(:final failure) => EmptyStateView(
                        icon: Icons.error_outline,
                        title: failure.message,
                        actionLabel: AppStrings.retry,
                        onAction: () => setState(() => _services = _load('')),
                      ),
                  };
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
