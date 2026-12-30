import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection.dart';
import '../../../core/app_strings.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/widgets.dart';
import '../../auth/domain/app_user.dart';
import '../../jobs/jobs.dart';
import '../../jobs/jobs_cubit.dart';
import '../domain/master.dart';

class MasterScheduleScreen extends StatelessWidget {
  const MasterScheduleScreen({super.key, required this.user});
  final AppUser user;

  static const _weekdays = [
    (DateTime.monday, 'Понедельник'),
    (DateTime.tuesday, 'Вторник'),
    (DateTime.wednesday, 'Среда'),
    (DateTime.thursday, 'Четверг'),
    (DateTime.friday, 'Пятница'),
    (DateTime.saturday, 'Суббота'),
    (DateTime.sunday, 'Воскресенье'),
  ];

  @override
  Widget build(BuildContext context) {
    final masterRepo = getIt<MasterRepository>();
    final master =
        masterRepo.getById(user.id) ?? masterRepo.getByName(user.name);
    if (master == null) {
      return const Scaffold(
          body: Center(child: Text('График мастера не найден')));
    }

    return Scaffold(
      appBar: const BigBar('Мой', 'график'),
      body: Sheet(
        child: BlocBuilder<JobsCubit, List<Job>>(
          builder: (context, jobs) {
            final reviews = jobs
                .where((j) => j.status == JobStatus.completed && j.rating > 0)
                .toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        UserAvatar(
                          assetPath: master.avatarAsset,
                          name: master.name,
                          radius: 28,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                master.name,
                                style: context.textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '★ ${master.ratingAvg} (${master.ratingCount} отз.) · опыт ${master.experienceYears} лет',
                                style: TextStyle(
                                  color: context.colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SectionHeader(AppStrings.specializations),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in master.specializations)
                      Chip(
                        avatar: Icon(c.icon, size: 16),
                        label: Text(c.title),
                      ),
                  ],
                ),
                const SectionHeader(AppStrings.workSchedule),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        for (final (dayNum, title) in _weekdays)
                          () {
                            final day = master.schedule[dayNum];
                            final isToday = DateTime.now().weekday == dayNum;
                            return ListTile(
                              dense: true,
                              title: Text(
                                title,
                                style: TextStyle(
                                  fontWeight: isToday
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                              subtitle: day?.breakLabel != null
                                  ? Text(
                                      '${AppStrings.lunchBreak}: ${day!.breakLabel}',
                                    )
                                  : null,
                              trailing: Text(
                                day?.hoursLabel ?? AppStrings.dayOff,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: day == null
                                      ? context.colors.error
                                      : context.colors.onSurface,
                                ),
                              ),
                            );
                          }(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.scheduleNote,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                const SectionHeader(AppStrings.reviews),
                if (reviews.isEmpty)
                  Text(
                    AppStrings.noReviewsYet,
                    style: TextStyle(color: context.colors.onSurfaceVariant),
                  )
                else
                  for (final r in reviews)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  r.clientName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                Row(
                                  children: [
                                    const Icon(Icons.star,
                                        color: Colors.amber, size: 16),
                                    Text(' ${r.rating}'),
                                  ],
                                ),
                              ],
                            ),
                            if (r.reviewTags.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                children: [
                                  for (final t in r.reviewTags)
                                    Chip(
                                      label: Text(t,
                                          style: const TextStyle(fontSize: 11)),
                                    ),
                                ],
                              ),
                            ],
                            if (r.reviewText.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(r.reviewText),
                            ],
                          ],
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}
