import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/enums/user_role.dart';
import '../../core/extensions/extensions.dart';
import '../auth/domain/app_user.dart';
import '../garage/domain/car_repository.dart';
import 'booking_rules.dart';
import 'jobs.dart';

class JobsCubit extends Cubit<List<Job>> {
  JobsCubit(
    this.repository,
    this.user, {
    CarRepository? carRepository,
    ChangeStatusUseCase? changeStatus,
  })  : _carRepository = carRepository,
        _changeStatus = changeStatus ?? ChangeStatusUseCase(),
        super(const []) {
    load();
    _subscribe();
  }

  final JobRepository repository;
  final AppUser user;
  final CarRepository? _carRepository;
  final ChangeStatusUseCase _changeStatus;
  StreamSubscription<List<Job>>? _sub;
  String? error;

  void _subscribe() {
    _sub = repository.watchFor(user).listen((all) {
      error = null;
      if (!isClosed) emit(_filterForUser(all));
    }, onError: (Object e) {
      error = 'Не удалось загрузить записи. Проверьте подключение к Firebase.';
      if (!isClosed) emit(List.of(state));
    });
  }

  Future<void> retry() async {
    await _sub?.cancel();
    if (!isClosed) _subscribe();
  }

  List<Job> _filterForUser(List<Job> all) {
    final filtered = all.where((j) {
      if (user.role == UserRole.client) return j.ownerId == user.id;
      if (user.role == UserRole.master) {
        return j.masterId == user.id;
      }
      return true;
    }).toList();
    filtered.sort((a, b) => b.date.compareTo(a.date));
    return filtered;
  }

  void load() => emit(_filterForUser(repository.getAll()));

  Future<void> save(Job job) => repository.save(job);

  Future<bool> transitionStatus(
    Job job,
    JobStatus next, {
    String? cancelReason,
    PaymentMethod? paymentMethod,
    int? mileageAtService,
  }) async {
    final updated = _changeStatus(
      job,
      next,
      by: user.name.isNotEmpty ? user.name : user.role.title,
      cancelReason: cancelReason,
      paymentMethod: paymentMethod,
      mileageAtService: mileageAtService,
    );
    if (updated == null) return false;

    final systemText = next == JobStatus.cancelled &&
            cancelReason != null &&
            cancelReason.trim().isNotEmpty
        ? 'Статус: ${next.title} ($cancelReason)'
        : 'Статус: ${next.title}';

    final withMsg = _appendSystemMessage(updated, systemText);
    await repository.save(withMsg);

    // Update car mileage if completing a service with mileage recorded.
    if (next == JobStatus.completed &&
        mileageAtService != null &&
        mileageAtService > 0 &&
        job.carId.isNotEmpty &&
        _carRepository != null) {
      await _carRepository.updateMileage(job.carId, mileageAtService);
    }
    return true;
  }

  Future<void> sendEstimate(Job job) async {
    final version = job.estimateVersion + 1;
    final total = job.fullTotal;
    final nextStatus = job.status == JobStatus.inDiagnostics ||
            job.status == JobStatus.inProgress
        ? JobStatus.waitingApproval
        : job.status;
    final history = nextStatus != job.status
        ? [
            ...job.statusHistory,
            StatusChange(
              status: nextStatus,
              at: DateTime.now(),
              by: user.name.isNotEmpty ? user.name : user.role.title,
            ),
          ]
        : job.statusHistory;

    final updated = job.copyWith(
      status: nextStatus,
      statusHistory: history,
      estimateVersion: version,
      clearApproved: true,
    );
    final withMsg = _appendSystemMessage(
      updated,
      'Мастер отправил смету v$version на ${total.money}',
    );
    await repository.save(withMsg);
  }

  Future<void> decideEstimateItem(Job job, int index, bool yes) async {
    if (index < 0 || index >= job.items.length) return;
    final items = [...job.items];
    items[index] = items[index].copyWith(ok: yes);
    await repository.save(job.copyWith(items: items));
  }

  Future<void> approveEstimate(Job job) async {
    // If user didn't toggle some pending items, mark pending ones as approved
    final items = [
      for (final i in job.items) i.ok == null ? i.copyWith(ok: true) : i,
    ];
    final anyYes = items.any((i) => i.ok == true);
    final now = DateTime.now();
    final calc = const CalculateEstimateUseCase()(items);
    final versionEntry = EstimateVersion(
      version: job.estimateVersion == 0 ? 1 : job.estimateVersion,
      total: calc.fullTotal,
      approvedTotal: calc.approvedTotal,
      at: now,
      itemsCount: items.length,
    );
    final nextStatus = anyYes ? JobStatus.inProgress : JobStatus.cancelled;
    final history = nextStatus != job.status
        ? [
            ...job.statusHistory,
            StatusChange(status: nextStatus, at: now, by: user.name),
          ]
        : job.statusHistory;
    final updated = job.copyWith(
      items: items,
      approved: anyYes,
      approvedAt: now,
      estimateVersion: versionEntry.version,
      estimateVersions: [...job.estimateVersions, versionEntry],
      status: nextStatus,
      statusHistory: history,
    );
    final msg = anyYes
        ? 'Клиент согласовал ${calc.approvedTotal.money} из ${calc.fullTotal.money}'
        : 'Клиент отказался от ремонта';
    await repository.save(_appendSystemMessage(updated, msg));
  }

  Future<void> rejectEstimate(Job job) async {
    final items = [
      for (final i in job.items) i.ok == null ? i.copyWith(ok: false) : i,
    ];
    final now = DateTime.now();
    final updated = job.copyWith(
      items: items,
      approved: false,
      approvedAt: now,
      status: JobStatus.cancelled,
      cancelReason: 'Отказ от сметы',
      statusHistory: [
        ...job.statusHistory,
        StatusChange(status: JobStatus.cancelled, at: now, by: user.name),
      ],
    );
    await repository.save(
      _appendSystemMessage(updated, 'Клиент отказался от ремонта'),
    );
  }

  Future<void> addPhotoReport(Job job, JobPhoto photo) async {
    final updated = job.copyWith(photos: [...job.photos, photo]);
    final msg = photo.caption.trim().isEmpty
        ? 'Мастер добавил фотоотчёт'
        : 'Мастер добавил фото: «${photo.caption.trim()}»';
    await repository.save(_appendSystemMessage(updated, msg));
  }

  Future<void> sendMessage(
    Job job, {
    required String text,
    String? imageBase64,
  }) async {
    final isClient = user.role == UserRole.client;
    final msg = Message(
      user.role.name,
      text.trim(),
      id: '${DateTime.now().microsecondsSinceEpoch}',
      senderName: user.name.isNotEmpty ? user.name : user.role.title,
      imageBase64: imageBase64,
      createdAt: DateTime.now(),
      read: true,
    );
    await repository.save(
      job.copyWith(
        messages: [...job.messages, msg],
        unreadForClient: isClient ? 0 : job.unreadForClient + 1,
        unreadForMaster: isClient ? job.unreadForMaster + 1 : 0,
      ),
    );
  }

  Future<void> markChatRead(Job job) async {
    final isClient = user.role == UserRole.client;
    if (isClient && job.unreadForClient == 0) return;
    if (!isClient && job.unreadForMaster == 0) return;
    await repository.save(
      job.copyWith(
        unreadForClient: isClient ? 0 : job.unreadForClient,
        unreadForMaster: isClient ? job.unreadForMaster : 0,
      ),
    );
  }

  Future<void> leaveReview(
    Job job, {
    required int rating,
    required List<String> tags,
    required String text,
  }) async {
    await repository.save(
      job.copyWith(
        rating: rating,
        reviewTags: tags,
        reviewText: text.trim(),
      ),
    );
  }

  Future<void> reschedule(
    Job job, {
    required DateTime newDate,
    required String master,
    required String masterId,
  }) async {
    final updated = job.copyWith(
      date: newDate,
      master: master,
      masterId: masterId,
    );
    await repository.save(
      _appendSystemMessage(
        updated,
        'Запись перенесена на ${newDate.formatted} (мастер $master)',
      ),
    );
  }

  Job _appendSystemMessage(Job job, String text) {
    final isClient = user.role == UserRole.client;
    final msg = Message(
      'system',
      text,
      id: '${DateTime.now().microsecondsSinceEpoch}',
      senderName: 'Система',
      isSystem: true,
      createdAt: DateTime.now(),
    );
    return job.copyWith(
      messages: [...job.messages, msg],
      unreadForClient: isClient ? job.unreadForClient : job.unreadForClient + 1,
      unreadForMaster: isClient ? job.unreadForMaster + 1 : job.unreadForMaster,
    );
  }

  int get totalUnread => state.fold(
        0,
        (sum, j) =>
            sum +
            (user.role == UserRole.client
                ? j.unreadForClient
                : j.unreadForMaster),
      );

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
