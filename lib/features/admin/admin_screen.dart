import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/di/injection.dart';
import '../../core/enums/service_category.dart';
import '../jobs/jobs.dart';
import '../jobs/booking_screen.dart';
import '../jobs/jobs_cubit.dart';
import '../services/presentation/price_screen.dart';
import 'admin_repository.dart';
import 'admin_brands_screen.dart';
import 'stats_screen.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget screen) {
      final jobs = context.read<JobsCubit>();
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(value: jobs, child: screen),
      ));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Панель администратора')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          BlocBuilder<JobsCubit, List<Job>>(
              builder: (_, jobs) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.today),
                      title: const Text('Записи на сегодня'),
                      trailing: Text(
                          '${jobs.where((j) => DateUtils.isSameDay(j.date, DateTime.now()) && j.status.isActive).length}'),
                    ),
                  )),
          if (getIt.isRegistered<AdminRepository>()) ...[
            Card(
                child: ListTile(
              leading: const Icon(Icons.engineering_outlined),
              title: const Text('Мастера и графики'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(const AdminUsersScreen(master: true)),
            )),
            Card(
                child: ListTile(
              leading: const Icon(Icons.people_outline),
              title: const Text('Клиенты'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(const AdminUsersScreen(master: false)),
            )),
            Card(
                child: ListTile(
              leading: const Icon(Icons.directions_car_outlined),
              title: const Text('Марки и модели'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(const AdminBrandsScreen()),
            )),
          ],
          Card(
              child: ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('Редактор прайса'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(const PriceScreen()),
          )),
          Card(
              child: ListTile(
            leading: const Icon(Icons.bar_chart),
            title: const Text('Статистика'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(const StatsScreen()),
          )),
        ],
      ),
    );
  }
}

class AdminUsersScreen extends StatelessWidget {
  const AdminUsersScreen({super.key, required this.master});
  final bool master;

  @override
  Widget build(BuildContext context) {
    final repo = getIt<AdminRepository>();
    return Scaffold(
      appBar: AppBar(title: Text(master ? 'Мастера и графики' : 'Клиенты')),
      floatingActionButton: master
          ? FloatingActionButton(
              onPressed: () => showDialog<void>(
                  context: context, builder: (_) => MasterEditor(repo: repo)),
              child: const Icon(Icons.person_add_alt),
            )
          : null,
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: repo.users(master ? 'master' : 'client'),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Ошибка загрузки пользователей'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final users = snapshot.data!;
          if (users.isEmpty) {
            return const Center(child: Text('Пользователей пока нет'));
          }
          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final u = users[index];
              return Card(
                  child: ListTile(
                leading:
                    Icon(master ? Icons.engineering : Icons.person_outline),
                title: Text(u['name'] as String? ?? ''),
                subtitle: Text(master
                    ? (u['isActive'] == false ? 'Неактивен' : 'Активен')
                    : (u['phone'] as String? ?? '')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  if (master) {
                    showDialog<void>(
                        context: context,
                        builder: (_) => MasterEditor(repo: repo, initial: u));
                  } else {
                    final jobs = context
                        .read<JobsCubit>()
                        .state
                        .where((j) => j.ownerId == u['uid'])
                        .toList();
                    showDialog<void>(
                        context: context,
                        builder: (_) => AlertDialog(
                              title: Text(u['name'] as String? ?? 'Клиент'),
                              content: Text(
                                  'Телефон: ${u['phone'] ?? '—'}\nЗаказов: ${jobs.length}'),
                              actions: [
                                TextButton(
                                  onPressed: () async {
                                    Navigator.pop(context);
                                    final cubit = context.read<JobsCubit>();
                                    final job =
                                        await Navigator.of(context).push<Job>(
                                      MaterialPageRoute(
                                          builder: (_) => BookingScreen(
                                                ownerId: u['uid'] as String,
                                                clientName:
                                                    u['name'] as String? ??
                                                        'Клиент',
                                                clientPhone:
                                                    u['phone'] as String? ?? '',
                                              )),
                                    );
                                    if (job == null || !context.mounted) return;
                                    try {
                                      await cubit.save(job);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(const SnackBar(
                                                content:
                                                    Text('Запись создана')));
                                      }
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(SnackBar(
                                                content: Text(e.toString())));
                                      }
                                    }
                                  },
                                  child: const Text('Создать запись'),
                                ),
                                TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Закрыть'))
                              ],
                            ));
                  }
                },
              ));
            },
          );
        },
      ),
    );
  }
}

class MasterEditor extends StatefulWidget {
  const MasterEditor({super.key, required this.repo, this.initial});
  final AdminRepository repo;
  final Map<String, dynamic>? initial;
  @override
  State<MasterEditor> createState() => _MasterEditorState();
}

class _MasterEditorState extends State<MasterEditor> {
  static const days = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  static const labels = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final categories = <String>{};
  final schedule = <String, Map<String, String>?>{};
  bool active = true;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final u = widget.initial;
    name.text = u?['name'] as String? ?? '';
    active = u?['isActive'] as bool? ?? true;
    categories
        .addAll(List<String>.from(u?['specializations'] as List? ?? const []));
    final existing = u?['schedule'] as Map?;
    for (var i = 0; i < days.length; i++) {
      if (existing != null) {
        final day = existing[days[i]];
        schedule[days[i]] =
            day == null ? null : Map<String, String>.from(day as Map);
      } else {
        schedule[days[i]] = i < 6
            ? {
                'from': '09:00',
                'to': '18:00',
                'breakFrom': '13:00',
                'breakTo': '14:00'
              }
            : null;
      }
    }
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> pickTime(String day, String field) async {
    final parts = (schedule[day]![field] ?? '13:00').split(':');
    final time = await showTimePicker(
        context: context,
        initialTime:
            TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])));
    if (time == null || !mounted) return;
    setState(() => schedule[day]![field] =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}');
  }

  Future<void> save() async {
    if (name.text.trim().isEmpty ||
        categories.isEmpty ||
        (widget.initial == null &&
            (email.text.trim().isEmpty || password.text.length < 8))) {
      setState(() => error =
          'Укажите имя, специализацию и для нового мастера email и пароль от 8 символов');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.repo.saveMaster({
        if (widget.initial != null) 'uid': widget.initial!['uid'],
        if (widget.initial == null) 'email': email.text.trim(),
        if (widget.initial == null) 'password': password.text,
        'name': name.text.trim(),
        'isActive': active,
        'specializations': categories.toList(),
        'schedule': schedule,
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title:
            Text(widget.initial == null ? 'Новый мастер' : 'Настройка мастера'),
        content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Имя')),
                if (widget.initial == null) ...[
                  TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email')),
                  TextField(
                      controller: password,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Пароль')),
                ],
                SwitchListTile(
                    title: const Text('Активен'),
                    value: active,
                    onChanged: (v) => setState(() => active = v)),
                const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Специализации')),
                Wrap(spacing: 6, children: [
                  for (final c in ServiceCategory.values)
                    FilterChip(
                        label: Text(c.title),
                        selected: categories.contains(c.name),
                        onSelected: (v) => setState(() => v
                            ? categories.add(c.name)
                            : categories.remove(c.name))),
                ]),
                const SizedBox(height: 12),
                const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('График работы')),
                for (var i = 0; i < days.length; i++) ...[
                  SwitchListTile(
                      title: Text(labels[i]),
                      value: schedule[days[i]] != null,
                      onChanged: (v) => setState(() => schedule[days[i]] = v
                          ? {
                              'from': '09:00',
                              'to': '18:00',
                              'breakFrom': '13:00',
                              'breakTo': '14:00'
                            }
                          : null)),
                  if (schedule[days[i]] != null)
                    Wrap(spacing: 4, children: [
                      for (final field in [
                        'from',
                        'to',
                        'breakFrom',
                        'breakTo'
                      ])
                        TextButton(
                            onPressed: () => pickTime(days[i], field),
                            child: Text('${{
                              'from': 'С',
                              'to': 'До',
                              'breakFrom': 'Перерыв с',
                              'breakTo': 'до'
                            }[field]} ${schedule[days[i]]![field] ?? '—'}')),
                    ]),
                ],
                if (error != null)
                  Text(error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
              ]),
            )),
        actions: [
          TextButton(
              onPressed: saving ? null : () => Navigator.pop(context),
              child: const Text('Отмена')),
          FilledButton(
              onPressed: saving ? null : save,
              child: Text(saving ? 'Сохранение…' : 'Сохранить')),
        ],
      );
}
