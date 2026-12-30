import 'package:autocare/core/enums/service_category.dart';
import 'package:autocare/features/jobs/booking_rules.dart';
import 'package:autocare/features/jobs/jobs.dart';
import 'package:autocare/features/masters/domain/master.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final day = DateTime(2030, 1, 7); // Monday
  final sunday = DateTime(2030, 1, 13);
  final job = Job(
    id: '1',
    ownerId: 'u',
    car: 'Toyota Camry · 01 KG 123 ABC',
    service: 'ТО',
    date: DateTime(2030, 1, 7, 9),
    duration: 90,
    master: 'Азамат',
    masterId: 'm1',
  );

  test('нельзя перейти из booked в completed', () {
    expect(ChangeStatusUseCase()(job, JobStatus.completed), isNull);
  });

  test('из booked можно подтвердить с записью в statusHistory', () {
    final updated = ChangeStatusUseCase()(job, JobStatus.confirmed, by: 'Азамат');
    expect(updated?.status, JobStatus.confirmed);
    expect(updated?.statusHistory.length, 1);
    expect(updated?.statusHistory.first.by, 'Азамат');
  });

  test('из ready можно завершить с оплатой и пробегом', () {
    final ready = job.copyWith(status: JobStatus.ready);
    final done = ChangeStatusUseCase()(
      ready,
      JobStatus.completed,
      paymentMethod: PaymentMethod.card,
      mileageAtService: 65000,
    );
    expect(done?.status, JobStatus.completed);
    expect(done?.paymentMethod, PaymentMethod.card);
    expect(done?.mileageAtService, 65000);
    expect(done?.paidAt, isNotNull);
  });

  test('занятое время и обед не предлагаются', () {
    final slots = FreeSlotsUseCase()(day, 90, 'Азамат', [job], DateTime(2030));
    expect(slots.first, DateTime(2030, 1, 7, 10, 30));
    expect(slots.contains(DateTime(2030, 1, 7, 12)), isFalse);
  });

  test('воскресенье выходной — слотов нет', () {
    final slots = FreeSlotsUseCase()(sunday, 60, 'Азамат', [], DateTime(2030));
    expect(slots, isEmpty);
  });

  test('excludeJobId позволяет перенести на то же окно', () {
    final slots = FreeSlotsUseCase()(
      day,
      90,
      'Азамат',
      [job],
      DateTime(2030),
      excludeJobId: job.id,
    );
    expect(slots.first, DateTime(2030, 1, 7, 9));
  });

  test('любой свободный выбирает менее загруженного мастера', () {
    final picker = AnyFreeMasterUseCase(FreeSlotsUseCase());
    final picked = picker.pickMaster(
      slot: DateTime(2030, 1, 7, 10, 30),
      duration: 60,
      masters: demoMasters,
      jobs: [job],
      now: DateTime(2030),
    );
    expect(picked?.name, 'Бакыт');
  });

  test('расчёт сметы учитывает количество, отказ и запчасть клиента', () {
    const items = [
      EstimateItem('Работа', 1000, true, false, 1.0),
      EstimateItem('Колодки', 2000, true, true, 0, 'P1', 2, false),
      EstimateItem('Масло клиента', 5000, true, true, 0, 'M1', 1, true),
      EstimateItem('Дворники', 600, false, false, 0.2),
      EstimateItem('Доп. осмотр', 400, null, false, 0.2),
    ];
    final res = const CalculateEstimateUseCase()(items);
    expect(res.approvedTotal, 5000);
    expect(res.total, 5400);
    expect(res.fullTotal, 6000);
    expect(res.pendingCount, 1);
  });

  test('сериализация Job сохраняет новые поля', () {
    final withMeta = job.copyWith(
      paymentMethod: PaymentMethod.transfer,
      reviewTags: const ['Быстро'],
      reviewText: 'Отлично',
      rating: 5,
      items: const [
        EstimateItem('Фильтр', 500, true, true, 0, 'A1', 2, false, 'id1'),
      ],
    );
    final restored = Job.fromJson(withMeta.toJson());
    expect(restored.paymentMethod, PaymentMethod.transfer);
    expect(restored.reviewTags, ['Быстро']);
    expect(restored.items.first.qty, 2);
    expect(restored.items.first.article, 'A1');
    expect(ServiceCategory.fromString('brakes'), ServiceCategory.brakes);
  });
}
