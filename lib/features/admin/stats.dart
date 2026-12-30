import '../jobs/jobs.dart';

class Stats {
  const Stats(this.revenue, this.count, this.average, this.refusals,
      this.services, this.masterMinutes);
  final int revenue;
  final int count;
  final int average;
  final int refusals;
  final Map<String, int> services;
  final Map<String, int> masterMinutes;
}

class GetStatsUseCase {
  Stats call(List<Job> jobs, DateTime from) {
    final period = jobs.where((j) => j.date.isAfter(from)).toList();
    final done = period.where((j) => j.status == JobStatus.completed).toList();
    final revenue = done.fold(0, (sum, j) => sum + j.total);
    final estimates = period.where((j) => j.items.isNotEmpty).length;
    final refused = period.where((j) => j.approved == false).length;
    final services = <String, int>{};
    final masters = <String, int>{};
    for (final j in period.where((j) => j.status != JobStatus.cancelled)) {
      for (final s in j.service.split(', ')) {
        services[s] = (services[s] ?? 0) + 1;
      }
      masters[j.master] = (masters[j.master] ?? 0) + j.duration;
    }
    return Stats(
        revenue,
        done.length,
        done.isEmpty ? 0 : revenue ~/ done.length,
        estimates == 0 ? 0 : refused * 100 ~/ estimates,
        services,
        masters);
  }
}
