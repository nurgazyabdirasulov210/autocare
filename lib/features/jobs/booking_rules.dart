import '../masters/domain/master.dart';
import 'jobs.dart';

class ChangeStatusUseCase {
  Job? call(
    Job job,
    JobStatus next, {
    String by = '',
    String? cancelReason,
    PaymentMethod? paymentMethod,
    int? mileageAtService,
    DateTime? now,
  }) {
    if (!job.status.allowed.contains(next)) return null;
    final at = now ?? DateTime.now();
    return job.copyWith(
      status: next,
      cancelReason: cancelReason ?? job.cancelReason,
      paymentMethod: paymentMethod ?? job.paymentMethod,
      paidAt: next == JobStatus.completed ? at : job.paidAt,
      mileageAtService: mileageAtService ?? job.mileageAtService,
      statusHistory: [
        ...job.statusHistory,
        StatusChange(status: next, at: at, by: by),
      ],
    );
  }
}

class FreeSlotsUseCase {
  List<DateTime> call(
    DateTime day,
    int duration,
    String master,
    List<Job> jobs,
    DateTime now, {
    DaySchedule? schedule,
    String? excludeJobId,
  }) {
    if (duration <= 0) return [];
    final effectiveSchedule = schedule ??
        (day.weekday == DateTime.sunday ? null : defaultWeekdaySchedule);
    if (effectiveSchedule == null) return [];

    DateTime at(int minutes) =>
        DateTime(day.year, day.month, day.day).add(Duration(minutes: minutes));

    final busy = <(DateTime, DateTime)>[
      if (effectiveSchedule.breakFromMin != null &&
          effectiveSchedule.breakToMin != null)
        (
          at(effectiveSchedule.breakFromMin!),
          at(effectiveSchedule.breakToMin!)
        ),
      for (final j in jobs)
        if (j.id != excludeJobId &&
            j.master == master &&
            j.status != JobStatus.cancelled &&
            j.date.year == day.year &&
            j.date.month == day.month &&
            j.date.day == day.day)
          (j.date, j.date.add(Duration(minutes: j.duration))),
    ];

    return [
      for (var m = effectiveSchedule.fromMin;
          m + duration <= effectiveSchedule.toMin;
          m += 30)
        if (at(m).isAfter(now) &&
            !busy.any(
                (b) => at(m).isBefore(b.$2) && at(m + duration).isAfter(b.$1)))
          at(m),
    ];
  }
}

class AnyFreeMasterUseCase {
  const AnyFreeMasterUseCase(this._freeSlots);
  final FreeSlotsUseCase _freeSlots;

  /// Returns sorted unique free slots across all provided masters.
  List<DateTime> slots(
    DateTime day,
    int duration,
    List<Master> masters,
    List<Job> jobs,
    DateTime now, {
    String? excludeJobId,
  }) {
    final set = <DateTime>{};
    for (final m in masters) {
      if (m.scheduleForDay(day) == null) continue;
      set.addAll(
        _freeSlots(
          day,
          duration,
          m.name,
          jobs,
          now,
          schedule: m.scheduleForDay(day),
          excludeJobId: excludeJobId,
        ),
      );
    }
    final list = set.toList()..sort();
    return list;
  }

  /// Picks the least busy eligible master who is free at [slot].
  Master? pickMaster({
    required DateTime slot,
    required int duration,
    required List<Master> masters,
    required List<Job> jobs,
    required DateTime now,
    String? excludeJobId,
  }) {
    final candidates = <({Master master, int loadMin})>[];
    for (final m in masters) {
      if (m.scheduleForDay(slot) == null) continue;
      final free = _freeSlots(
        slot,
        duration,
        m.name,
        jobs,
        now,
        schedule: m.scheduleForDay(slot),
        excludeJobId: excludeJobId,
      );
      if (free.contains(slot)) {
        final load = jobs
            .where((j) =>
                j.master == m.name &&
                j.status != JobStatus.cancelled &&
                j.date.year == slot.year &&
                j.date.month == slot.month &&
                j.date.day == slot.day)
            .fold(0, (s, j) => s + j.duration);
        candidates.add((master: m, loadMin: load));
      }
    }
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => a.loadMin.compareTo(b.loadMin));
    return candidates.first.master;
  }
}

class CalculateEstimateUseCase {
  const CalculateEstimateUseCase();

  ({int total, int approvedTotal, int fullTotal, int pendingCount}) call(
    List<EstimateItem> items,
  ) {
    var total = 0;
    var approvedTotal = 0;
    var fullTotal = 0;
    var pendingCount = 0;
    for (final item in items) {
      final line = item.lineTotal;
      fullTotal += line;
      if (item.ok != false) total += line;
      if (item.ok == true) approvedTotal += line;
      if (item.ok == null) pendingCount++;
    }
    return (
      total: total,
      approvedTotal: approvedTotal,
      fullTotal: fullTotal,
      pendingCount: pendingCount,
    );
  }
}
