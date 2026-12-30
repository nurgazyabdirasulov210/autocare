import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection.dart';
import '../../../app/router.dart';
import '../../../core/app_strings.dart';
import '../../../core/base/base_state.dart';
import '../../../core/base/pagination.dart';
import '../../../core/base/result.dart';
import '../../../core/enums/user_role.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/ref_layout.dart';
import '../../../core/services/push_service.dart';
import '../../../core/widgets.dart';
import '../../admin/admin_screen.dart';
import '../../garage/domain/car.dart';
import '../../garage/domain/car_use_cases.dart';
import '../../garage/presentation/garage_screen.dart';
import '../../jobs/booking_screen.dart';
import '../../jobs/chats_list_screen.dart';
import '../../jobs/job_screen.dart';
import '../../jobs/jobs.dart';
import '../../jobs/jobs_cubit.dart';
import '../../jobs/receipt_screen.dart';
import '../../jobs/upcoming_job_heading.dart';
import '../../masters/presentation/master_day_screen.dart';
import '../../masters/presentation/master_schedule_screen.dart';
import '../../profile/settings.dart';
import '../../services/presentation/price_screen.dart';
import '../domain/app_user.dart';
import 'auth_cubit.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  int _carsRefreshKey = 0;
  StreamSubscription<String>? _pushSubscription;

  @override
  void initState() {
    super.initState();
    if (getIt.isRegistered<PushService>()) {
      _pushSubscription = getIt<PushService>().opens.listen((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _pushSubscription?.cancel();
    super.dispose();
  }

  void _refreshCars() => setState(() => _carsRefreshKey++);

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, BaseState<AppUser?>>(
      listener: (context, state) {
        if (state is Success<AppUser?> && state.data == null) {
          Navigator.pushReplacementNamed(context, Routes.login);
        }
      },
      builder: (context, state) {
        final user = state is Success<AppUser?> ? state.data : null;
        if (user == null) return const Scaffold();

        return BlocProvider(
          create: (_) => getIt<JobsCubit>(param1: user),
          child: Builder(
            builder: (context) {
              if (getIt.isRegistered<PushService>()) {
                final jobId = getIt<PushService>().takePending();
                if (jobId != null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (context.mounted) {
                      if (jobId == '__garage__') {
                        if (user.role == UserRole.client) {
                          setState(() {
                            _tab = 1;
                            _carsRefreshKey++;
                          });
                        }
                        return;
                      }
                      final jobs = context.read<JobsCubit>();
                      Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => BlocProvider.value(
                          value: jobs,
                          child: JobScreen(jobId: jobId, user: user),
                        ),
                      ));
                    }
                  });
                }
              }
              final isClient = user.role == UserRole.client;
              final isMaster = user.role == UserRole.master;
              final isAdmin = user.role == UserRole.admin;

              final pages = <Widget>[
                if (isClient) _clientHome(context, user),
                if (isClient)
                  GarageScreen(
                    ownerId: user.id,
                    onCarsChanged: _refreshCars,
                  ),
                if (isMaster) MasterDayScreen(user: user),
                if (isMaster) MasterScheduleScreen(user: user),
                _jobsTab(context, user),
                ChatsListScreen(user: user),
                if (isAdmin) const AdminScreen(),
                _profileTab(context, user),
              ];

              final safeIndex = _tab >= pages.length ? 0 : _tab;

              return Scaffold(
                body: BlocBuilder<JobsCubit, List<Job>>(
                  builder: (context, _) {
                    final jobs = context.read<JobsCubit>();
                    return Column(children: [
                      if (jobs.error != null)
                        MaterialBanner(
                          content: Text(jobs.error!),
                          actions: [
                            TextButton(
                                onPressed: jobs.retry,
                                child: const Text('Повторить')),
                          ],
                        ),
                      Expanded(
                          child:
                              IndexedStack(index: safeIndex, children: pages)),
                    ]);
                  },
                ),
                bottomNavigationBar: BlocSelector<JobsCubit, List<Job>, int>(
                  selector: (jobs) => jobs.fold(
                    0,
                    (sum, j) =>
                        sum +
                        (isClient ? j.unreadForClient : j.unreadForMaster),
                  ),
                  builder: (_, unread) => NavigationBar(
                    selectedIndex: safeIndex,
                    onDestinationSelected: (i) {
                      setState(() => _tab = i);
                      if (i == 0 && isClient) _refreshCars();
                    },
                    destinations: [
                      if (isClient)
                        const NavigationDestination(
                          icon: Icon(Icons.home_outlined),
                          selectedIcon: Icon(Icons.home),
                          label: AppStrings.home,
                        ),
                      if (isClient)
                        const NavigationDestination(
                          icon: Icon(Icons.directions_car_outlined),
                          selectedIcon: Icon(Icons.directions_car),
                          label: AppStrings.garageShort,
                        ),
                      if (isMaster)
                        const NavigationDestination(
                          icon: Icon(Icons.today_outlined),
                          selectedIcon: Icon(Icons.today),
                          label: AppStrings.myDay,
                        ),
                      if (isMaster)
                        const NavigationDestination(
                          icon: Icon(Icons.calendar_month_outlined),
                          selectedIcon: Icon(Icons.calendar_month),
                          label: AppStrings.schedule,
                        ),
                      const NavigationDestination(
                        icon: Icon(Icons.assignment_outlined),
                        selectedIcon: Icon(Icons.assignment),
                        label: AppStrings.jobs,
                      ),
                      NavigationDestination(
                        icon: Badge(
                          isLabelVisible: unread > 0,
                          label: Text('$unread'),
                          child: const Icon(Icons.chat_bubble_outline),
                        ),
                        selectedIcon: Badge(
                          isLabelVisible: unread > 0,
                          label: Text('$unread'),
                          child: const Icon(Icons.chat_bubble),
                        ),
                        label: AppStrings.chats,
                      ),
                      if (isAdmin)
                        const NavigationDestination(
                          icon: Icon(Icons.admin_panel_settings_outlined),
                          label: 'Админ',
                        ),
                      const NavigationDestination(
                        icon: Icon(Icons.person_outline),
                        selectedIcon: Icon(Icons.person),
                        label: AppStrings.profile,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _clientHome(BuildContext context, AppUser user) {
    return FutureBuilder(
      key: ValueKey(_carsRefreshKey),
      future: getIt<GetCarsPageUseCase>()((ownerId: user.id, cursor: null)),
      builder: (context, snapshot) {
        final result = snapshot.data;
        final car = result is Ok<PageData<Car>> && result.data.items.isNotEmpty
            ? result.data.items.first
            : null;
        final nextInfo = car == null
            ? null
            : getIt<CalculateNextServiceUseCase>()(
                currentMileage: car.mileage,
                nextServiceKm: car.nextServiceKm,
                nextServiceDate: car.nextServiceDate,
              );

        return BlocBuilder<JobsCubit, List<Job>>(
          builder: (context, jobs) {
            final cubit = context.read<JobsCubit>();
            final active = jobs.where((j) => j.status.isActive).toList()
              ..sort((a, b) => a.date.compareTo(b.date));
            final nearest = active.isNotEmpty ? active.first : null;

            return RefLayout(
              title: car == null ? 'AutoCare' : car.fullName,
              year: car == null ? 'сервис' : '${car.year}',
              image: LocalOrAssetImage(
                base64Data: car?.photoBase64,
                width: 340,
                height: 180,
                fit: car?.photoBase64 == null ? BoxFit.contain : BoxFit.cover,
                borderRadius: BorderRadius.circular(20),
              ),
              specs: [
                ('пробег', car == null ? '—' : '${car.mileage}'),
                ('топливо', car?.fuel.title ?? '—'),
                ('коробка', car?.gearbox.title ?? '—'),
                ('номер', car?.plate ?? '—'),
              ],
              details: [
                (
                  'следующее ТО',
                  nextInfo == null
                      ? 'после визита'
                      : '${nextInfo.kmLeft} км / ${nextInfo.daysLeft} дн.'
                ),
                ('график СТО', '09:00–18:00\nПн–Сб'),
              ],
              actionIcon: Icons.format_list_bulleted,
              onAction: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BlocProvider.value(
                    value: cubit,
                    child:
                        PriceScreen(onBooked: () => setState(() => _tab = 2)),
                  ),
                ),
              ),
              button: AppStrings.book,
              onButton: () async {
                final job = await Navigator.push<Job>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookingScreen(
                      ownerId: user.id,
                      clientName: user.name,
                      clientPhone: user.phone,
                      initialCarId: car?.id,
                    ),
                  ),
                );
                if (job == null) return;
                try {
                  await cubit.save(job);
                  if (context.mounted) {
                    context.showSnack(AppStrings.bookingCreated);
                    setState(() => _tab = 2);
                  }
                } catch (e) {
                  if (context.mounted) context.showSnack(e.toString());
                }
              },
              extra: [
                if (nearest != null) ...[
                  const SizedBox(height: 18),
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BlocProvider.value(
                          value: cubit,
                          child: JobScreen(jobId: nearest.id, user: user),
                        ),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UpcomingJobHeading(status: nearest.status),
                          const SizedBox(height: 6),
                          Text(
                            nearest.service,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${nearest.date.formatted} · ${nearest.master}',
                            style: TextStyle(
                              fontSize: 13,
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.price_change_outlined, size: 18),
                        label: const Text('Прайс'),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BlocProvider.value(
                              value: cubit,
                              child: PriceScreen(
                                onBooked: () => setState(() => _tab = 2),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon:
                            const Icon(Icons.directions_car_outlined, size: 18),
                        label: const Text(AppStrings.garageShort),
                        onPressed: () => setState(() => _tab = 1),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _jobsTab(BuildContext context, AppUser user) {
    final isClient = user.role == UserRole.client;
    return Scaffold(
      appBar: BigBar(isClient ? 'Мои' : 'Все', 'заявки'),
      floatingActionButton: isClient
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text(AppStrings.book),
              onPressed: () async {
                final cubit = context.read<JobsCubit>();
                final job = await Navigator.push<Job>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookingScreen(
                      ownerId: user.id,
                      clientName: user.name,
                      clientPhone: user.phone,
                    ),
                  ),
                );
                if (job == null) return;
                try {
                  await cubit.save(job);
                  if (context.mounted) {
                    context.showSnack(AppStrings.bookingCreated);
                  }
                } catch (e) {
                  if (context.mounted) context.showSnack(e.toString());
                }
              },
            )
          : null,
      body: Sheet(
        child: BlocBuilder<JobsCubit, List<Job>>(
          builder: (context, list) {
            final cubit = context.read<JobsCubit>();
            if (list.isEmpty) {
              return const EmptyStateView(
                icon: Icons.assignment_outlined,
                title: AppStrings.noJobs,
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(0, 6, 0, 96),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final job = list[i];
                final unread =
                    isClient ? job.unreadForClient : job.unreadForMaster;
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BlocProvider.value(
                          value: cubit,
                          child: JobScreen(jobId: job.id, user: user),
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: StatusBadge(job.status, compact: true),
                              ),
                              if (unread > 0)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: Badge(label: Text('$unread')),
                                ),
                              Text(
                                job.displayNumber,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            job.service,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${job.car}\n${job.date.formatted} · ${job.master}',
                            style: TextStyle(
                              fontSize: 13,
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                          if (job.total > 0) ...[
                            const SizedBox(height: 6),
                            Text(
                              '${AppStrings.total}: ${job.total.money}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            children: [
                              TextButton.icon(
                                icon: const Icon(Icons.open_in_new, size: 16),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => BlocProvider.value(
                                      value: cubit,
                                      child:
                                          JobScreen(jobId: job.id, user: user),
                                    ),
                                  ),
                                ),
                                label: Text(
                                  job.waitingApproval && isClient
                                      ? AppStrings.waiting
                                      : AppStrings.open,
                                ),
                              ),
                              if (job.status == JobStatus.ready ||
                                  job.status == JobStatus.completed)
                                TextButton.icon(
                                  icon: const Icon(Icons.receipt_long_outlined,
                                      size: 16),
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ReceiptScreen(job: job),
                                    ),
                                  ),
                                  label: const Text(AppStrings.receipt),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _profileTab(BuildContext context, AppUser user) {
    return Scaffold(
      appBar: const BigBar('Ваш', 'профиль'),
      body: Sheet(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            ProfileSettings(user: user),
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.logout, color: Colors.red),
                onPressed: context.read<AuthCubit>().signOut,
                label: const Text(
                  AppStrings.signOut,
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
