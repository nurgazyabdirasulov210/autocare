import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../core/enums/job_status.dart';
import '../../core/enums/payment_method.dart';
import '../../core/services/local_store.dart';
import '../auth/domain/app_user.dart';

export '../../core/enums/job_status.dart';
export '../../core/enums/payment_method.dart';

class StatusChange extends Equatable {
  const StatusChange({
    required this.status,
    required this.at,
    required this.by,
  });

  final JobStatus status;
  final DateTime at;
  final String by;

  Map<String, dynamic> toJson() => {
        'status': status.name,
        'at': at.toIso8601String(),
        'by': by,
      };

  factory StatusChange.fromJson(Map<String, dynamic> j) => StatusChange(
        status: JobStatus.fromString(j['status'] as String?),
        at: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(),
        by: j['by'] as String? ?? '',
      );

  @override
  List<Object?> get props => [status, at, by];
}

class EstimateItem extends Equatable {
  const EstimateItem(
    this.title,
    this.price, [
    this.ok,
    this.isPart = false,
    this.hours = 0,
    this.article = '',
    this.qty = 1,
    this.clientOwn = false,
    this.id = '',
  ]);

  final String id;
  final String title;
  final int price;
  final bool? ok;
  final bool isPart;
  final double hours;
  final String article;
  final int qty;
  final bool clientOwn;

  int get lineTotal => clientOwn ? 0 : (isPart ? price * qty : price);

  EstimateItem copyWith({
    bool? ok,
    bool clearOk = false,
    String? title,
    int? price,
    bool? isPart,
    double? hours,
    String? article,
    int? qty,
    bool? clientOwn,
  }) =>
      EstimateItem(
        title ?? this.title,
        price ?? this.price,
        clearOk ? null : (ok ?? this.ok),
        isPart ?? this.isPart,
        hours ?? this.hours,
        article ?? this.article,
        qty ?? this.qty,
        clientOwn ?? this.clientOwn,
        id,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'price': price,
        'ok': ok,
        'isPart': isPart,
        'hours': hours,
        'article': article,
        'qty': qty,
        'clientOwn': clientOwn,
      };

  factory EstimateItem.fromJson(Map<String, dynamic> j) => EstimateItem(
        j['title'] as String? ?? '',
        j['price'] as int? ?? 0,
        j['ok'] as bool?,
        j['isPart'] as bool? ?? false,
        (j['hours'] as num?)?.toDouble() ?? 0,
        j['article'] as String? ?? '',
        j['qty'] as int? ?? 1,
        j['clientOwn'] as bool? ?? false,
        j['id'] as String? ?? '',
      );

  @override
  List<Object?> get props =>
      [id, title, price, ok, isPart, hours, article, qty, clientOwn];
}

class EstimateVersion extends Equatable {
  const EstimateVersion({
    required this.version,
    required this.total,
    required this.approvedTotal,
    required this.at,
    required this.itemsCount,
  });

  final int version;
  final int total;
  final int approvedTotal;
  final DateTime at;
  final int itemsCount;

  Map<String, dynamic> toJson() => {
        'version': version,
        'total': total,
        'approvedTotal': approvedTotal,
        'at': at.toIso8601String(),
        'itemsCount': itemsCount,
      };

  factory EstimateVersion.fromJson(Map<String, dynamic> j) => EstimateVersion(
        version: j['version'] as int? ?? 1,
        total: j['total'] as int? ?? 0,
        approvedTotal: j['approvedTotal'] as int? ?? 0,
        at: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(),
        itemsCount: j['itemsCount'] as int? ?? 0,
      );

  @override
  List<Object?> get props => [version, total, approvedTotal, at, itemsCount];
}

class JobPhoto extends Equatable {
  const JobPhoto({
    required this.id,
    required this.base64Data,
    required this.caption,
    required this.at,
    this.isProblem = false,
  });

  final String id;
  final String base64Data;
  final String caption;
  final DateTime at;
  final bool isProblem;

  Map<String, dynamic> toJson() => {
        'id': id,
        'base64Data': base64Data,
        'caption': caption,
        'at': at.toIso8601String(),
        'isProblem': isProblem,
      };

  factory JobPhoto.fromJson(Map<String, dynamic> j) => JobPhoto(
        id: j['id'] as String? ?? '',
        base64Data: j['base64Data'] as String? ?? '',
        caption: j['caption'] as String? ?? '',
        at: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(),
        isProblem: j['isProblem'] as bool? ?? false,
      );

  @override
  List<Object?> get props => [id, base64Data, caption, at, isProblem];
}

class Message extends Equatable {
  const Message(
    this.senderRole,
    this.text, {
    this.id = '',
    this.senderName = '',
    this.imageBase64,
    this.isSystem = false,
    this.createdAt,
    this.read = true,
  });

  final String id;
  final String senderRole;
  final String senderName;
  final String text;
  final String? imageBase64;
  final bool isSystem;
  final DateTime? createdAt;
  final bool read;

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': senderRole,
        'senderName': senderName,
        'text': text,
        'imageBase64': imageBase64,
        'isSystem': isSystem,
        'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
        'read': read,
      };

  factory Message.fromJson(Map<String, dynamic> j) => Message(
        j['role'] as String? ?? 'system',
        j['text'] as String? ?? '',
        id: j['id'] as String? ?? '',
        senderName: j['senderName'] as String? ?? '',
        imageBase64: j['imageBase64'] as String?,
        isSystem: j['isSystem'] as bool? ?? false,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
        read: j['read'] as bool? ?? true,
      );

  @override
  List<Object?> get props => [
        id,
        senderRole,
        senderName,
        text,
        imageBase64,
        isSystem,
        createdAt,
        read,
      ];
}

class Job extends Equatable {
  const Job({
    required this.id,
    required this.ownerId,
    required this.car,
    required this.service,
    required this.date,
    this.number = '',
    this.clientName = 'Клиент',
    this.clientPhone = '+996 700 123 456',
    this.carId = '',
    this.status = JobStatus.booked,
    this.statusHistory = const [],
    this.cancelReason,
    this.comment = '',
    this.rating = 0,
    this.reviewTags = const [],
    this.reviewText = '',
    this.duration = 60,
    this.master = '',
    this.masterId = '',
    this.items = const [],
    this.estimateVersion = 0,
    this.estimateVersions = const [],
    this.approved,
    this.approvedAt,
    this.photos = const [],
    this.mileageAtService,
    this.paymentMethod,
    this.paidAt,
    this.messages = const [],
    this.unreadForClient = 0,
    this.unreadForMaster = 0,
  });

  final String id;
  final String number;
  final String ownerId;
  final String clientName;
  final String clientPhone;
  final String carId;
  final String car;
  final String service;
  final DateTime date;
  final JobStatus status;
  final List<StatusChange> statusHistory;
  final String? cancelReason;
  final String comment;
  final int rating;
  final List<String> reviewTags;
  final String reviewText;
  final int duration;
  final String master;
  final String masterId;
  final List<EstimateItem> items;
  final int estimateVersion;
  final List<EstimateVersion> estimateVersions;
  final bool? approved;
  final DateTime? approvedAt;
  final List<JobPhoto> photos;
  final int? mileageAtService;
  final PaymentMethod? paymentMethod;
  final DateTime? paidAt;
  final List<Message> messages;
  final int unreadForClient;
  final int unreadForMaster;

  int get total => items
      .where((i) => i.ok != false)
      .fold(0, (sum, item) => sum + item.lineTotal);

  int get fullTotal => items.fold(0, (sum, item) => sum + item.lineTotal);

  int get approvedTotal => items
      .where((i) => i.ok == true)
      .fold(0, (sum, item) => sum + item.lineTotal);

  bool get waitingApproval => items.any((i) => i.ok == null);
  bool get blocked => items.isNotEmpty && approved != true;
  bool get hasPendingItems => items.any((i) => i.ok == null);
  List<EstimateItem> get works => items.where((i) => !i.isPart).toList();
  List<EstimateItem> get parts => items.where((i) => i.isPart).toList();
  List<JobPhoto> get problemPhotos => photos.where((p) => p.isProblem).toList();
  List<JobPhoto> get reportPhotos => photos.where((p) => !p.isProblem).toList();

  String get displayNumber => number.isNotEmpty
      ? number
      : '#${id.substring(id.length > 4 ? id.length - 4 : 0)}';

  Job addItem(EstimateItem item) => copyWith(items: [...items, item]);

  Job copyWith({
    String? number,
    String? clientName,
    String? clientPhone,
    String? carId,
    String? car,
    String? service,
    DateTime? date,
    JobStatus? status,
    List<StatusChange>? statusHistory,
    String? cancelReason,
    String? comment,
    int? rating,
    List<String>? reviewTags,
    String? reviewText,
    int? duration,
    String? master,
    String? masterId,
    List<EstimateItem>? items,
    int? estimateVersion,
    List<EstimateVersion>? estimateVersions,
    bool? approved,
    bool clearApproved = false,
    DateTime? approvedAt,
    List<JobPhoto>? photos,
    int? mileageAtService,
    PaymentMethod? paymentMethod,
    DateTime? paidAt,
    List<Message>? messages,
    int? unreadForClient,
    int? unreadForMaster,
  }) =>
      Job(
        id: id,
        number: number ?? this.number,
        ownerId: ownerId,
        clientName: clientName ?? this.clientName,
        clientPhone: clientPhone ?? this.clientPhone,
        carId: carId ?? this.carId,
        car: car ?? this.car,
        service: service ?? this.service,
        date: date ?? this.date,
        status: status ?? this.status,
        statusHistory: statusHistory ?? this.statusHistory,
        cancelReason: cancelReason ?? this.cancelReason,
        comment: comment ?? this.comment,
        rating: rating ?? this.rating,
        reviewTags: reviewTags ?? this.reviewTags,
        reviewText: reviewText ?? this.reviewText,
        duration: duration ?? this.duration,
        master: master ?? this.master,
        masterId: masterId ?? this.masterId,
        items: items ?? this.items,
        estimateVersion: estimateVersion ?? this.estimateVersion,
        estimateVersions: estimateVersions ?? this.estimateVersions,
        approved: clearApproved ? null : (approved ?? this.approved),
        approvedAt: approvedAt ?? this.approvedAt,
        photos: photos ?? this.photos,
        mileageAtService: mileageAtService ?? this.mileageAtService,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        paidAt: paidAt ?? this.paidAt,
        messages: messages ?? this.messages,
        unreadForClient: unreadForClient ?? this.unreadForClient,
        unreadForMaster: unreadForMaster ?? this.unreadForMaster,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'ownerId': ownerId,
        'clientName': clientName,
        'clientPhone': clientPhone,
        'carId': carId,
        'car': car,
        'service': service,
        'date': date.toUtc().toIso8601String(),
        'duration': duration,
        'master': master,
        'masterId': masterId,
        'status': status.name,
        'statusHistory': [for (final s in statusHistory) s.toJson()],
        'cancelReason': cancelReason,
        'comment': comment,
        'rating': rating,
        'reviewTags': reviewTags,
        'reviewText': reviewText,
        'items': [for (final i in items) i.toJson()],
        'estimateVersion': estimateVersion,
        'estimateVersions': [for (final v in estimateVersions) v.toJson()],
        'approved': approved,
        'approvedAt': approvedAt?.toIso8601String(),
        'photos': [for (final p in photos) p.toJson()],
        'mileageAtService': mileageAtService,
        'paymentMethod': paymentMethod?.name,
        'paidAt': paidAt?.toIso8601String(),
        'messages': [for (final m in messages) m.toJson()],
        'unreadForClient': unreadForClient,
        'unreadForMaster': unreadForMaster,
      };

  factory Job.fromJson(Map<String, dynamic> j) => Job(
        id: j['id'] as String? ?? '',
        number: j['number'] as String? ?? '',
        ownerId: j['ownerId'] as String? ?? '',
        clientName: j['clientName'] as String? ?? 'Клиент',
        clientPhone: j['clientPhone'] as String? ?? '',
        carId: j['carId'] as String? ?? '',
        car: j['car'] as String? ?? '',
        service: j['service'] as String? ?? '',
        date: DateTime.tryParse(j['date'] as String? ?? '')?.toLocal() ??
            DateTime.now(),
        status: JobStatus.fromString(j['status'] as String?),
        statusHistory: [
          for (final s in (j['statusHistory'] as List? ?? []))
            StatusChange.fromJson(Map<String, dynamic>.from(s as Map)),
        ],
        cancelReason: j['cancelReason'] as String?,
        comment: j['comment'] as String? ?? '',
        duration: j['duration'] as int? ?? 60,
        master: j['master'] as String? ?? '',
        masterId: j['masterId'] as String? ?? '',
        rating: j['rating'] as int? ?? 0,
        reviewTags: List<String>.from(j['reviewTags'] as List? ?? const []),
        reviewText: j['reviewText'] as String? ?? '',
        items: [
          for (final i in j['items'] as List? ?? const [])
            EstimateItem.fromJson(Map<String, dynamic>.from(i as Map)),
        ],
        estimateVersion: j['estimateVersion'] as int? ?? 0,
        estimateVersions: [
          for (final v in j['estimateVersions'] as List? ?? const [])
            EstimateVersion.fromJson(Map<String, dynamic>.from(v as Map)),
        ],
        approved: j['approved'] as bool?,
        approvedAt: DateTime.tryParse(j['approvedAt'] as String? ?? ''),
        photos: [
          for (final p in j['photos'] as List? ?? const [])
            JobPhoto.fromJson(Map<String, dynamic>.from(p as Map)),
        ],
        mileageAtService: j['mileageAtService'] as int?,
        paymentMethod: j['paymentMethod'] == null
            ? null
            : PaymentMethod.fromString(j['paymentMethod'] as String?),
        paidAt: DateTime.tryParse(j['paidAt'] as String? ?? ''),
        messages: [
          for (final m in j['messages'] as List? ?? const [])
            Message.fromJson(Map<String, dynamic>.from(m as Map)),
        ],
        unreadForClient: j['unreadForClient'] as int? ?? 0,
        unreadForMaster: j['unreadForMaster'] as int? ?? 0,
      );

  @override
  List<Object?> get props => [
        id,
        number,
        ownerId,
        clientName,
        clientPhone,
        carId,
        car,
        service,
        date,
        status,
        statusHistory,
        cancelReason,
        comment,
        rating,
        reviewTags,
        reviewText,
        duration,
        master,
        masterId,
        items,
        estimateVersion,
        estimateVersions,
        approved,
        approvedAt,
        photos,
        mileageAtService,
        paymentMethod,
        paidAt,
        messages,
        unreadForClient,
        unreadForMaster,
      ];
}

class JobRepository {
  JobRepository(this.store);
  final LocalStore store;

  final _controller = StreamController<List<Job>>.broadcast();

  Stream<List<Job>> watchAll() async* {
    yield getAll();
    yield* _controller.stream;
  }

  Stream<List<Job>> watchFor(AppUser user) => watchAll();

  Future<List<Job>> busyForDay(DateTime day) async => getAll();

  List<Job> getAll() => store.read('jobs').map(Job.fromJson).toList();

  Future<void> save(Job job) async {
    final jobs = getAll();
    final i = jobs.indexWhere((j) => j.id == job.id);
    if (i < 0) {
      jobs.insert(0, job);
    } else {
      jobs[i] = job;
    }
    await store.write('jobs', [for (final j in jobs) j.toJson()]);
    _controller.add(jobs);
  }

  Future<void> seedIfEmpty(List<Job> seed) async {
    if (store.prefs.containsKey('jobs_seeded')) return;
    await store.prefs.setBool('jobs_seeded', true);
    if (getAll().isEmpty) {
      await store.write('jobs', [for (final j in seed) j.toJson()]);
      _controller.add(seed);
    }
  }
}
