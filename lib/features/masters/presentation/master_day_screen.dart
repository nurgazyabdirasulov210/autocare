import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/app_strings.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/widgets.dart';
import '../../auth/domain/app_user.dart';
import '../../jobs/job_screen.dart';
import '../../jobs/jobs.dart';
import '../../jobs/jobs_cubit.dart';

class MasterDayScreen extends StatefulWidget {
  const MasterDayScreen({super.key, required this.user});
  final AppUser user;

  @override
  State<MasterDayScreen> createState() => _MasterDayScreenState();
}

class _MasterDayScreenState extends State<MasterDayScreen> {
  DateTime _day = DateTime.now();

  void _shift(int days) =>
      setState(() => _day = _day.add(Duration(days: days)));

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final dayLabel = _day.isSameDay(today)
        ? 'сегодня'
        : _day.isSameDay(today.add(const Duration(days: 1)))
            ? 'завтра'
            : _day.formattedDay;

    return Scaffold(
      appBar: BigBar(
        AppStrings.myDay,
        dayLabel,
        actions: [
          IconButton(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _day,
                firstDate: today.subtract(const Duration(days: 30)),
                lastDate: today.add(const Duration(days: 60)),
              );
              if (picked != null && mounted) setState(() => _day = picked);
            },
            icon: const Icon(Icons.calendar_month_outlined),
          ),
        ],
      ),
      body: Sheet(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => _shift(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      '${_day.weekdayFull}, ${_day.formattedDay}',
                      textAlign: TextAlign.center,
                      style: context.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _shift(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
            Expanded(
              child: BlocBuilder<JobsCubit, List<Job>>(
                builder: (context, jobs) {
                  final cubit = context.read<JobsCubit>();
                  final dayJobs = jobs
                      .where((j) =>
                          j.date.isSameDay(_day) &&
                          j.status != JobStatus.cancelled)
                      .toList()
                    ..sort((a, b) => a.date.compareTo(b.date));

                  if (dayJobs.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.event_available_outlined,
                      title: AppStrings.noJobsToday,
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                    itemCount: dayJobs.length,
                    itemBuilder: (_, i) {
                      final job = dayJobs[i];
                      final endTime =
                          job.date.add(Duration(minutes: job.duration));
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BlocProvider.value(
                                value: cubit,
                                child: JobScreen(
                                  jobId: job.id,
                                  user: widget.user,
                                ),
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 60,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: context.colors.surface,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        job.date.formattedTime,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        endTime.formattedTime,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: context.colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      StatusBadge(job.status, compact: true),
                                      const SizedBox(height: 6),
                                      Text(
                                        job.car,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        job.service,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: context.colors.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${AppStrings.clientLabel}: ${job.clientName}',
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ],
                                  ),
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
          ],
        ),
      ),
    );
  }
}
