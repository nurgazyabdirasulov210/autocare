import '../core/base/pagination.dart';
import '../core/base/result.dart';
import '../core/enums/car_enums.dart';
import '../core/enums/service_category.dart';
import '../core/enums/user_role.dart';
import '../core/services/local_store.dart';
import '../features/auth/domain/app_user.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/garage/domain/car.dart';
import '../features/garage/domain/car_repository.dart';
import '../features/jobs/jobs.dart';
import '../features/services/domain/services.dart';

class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository(this.store);
  final LocalStore store;
  AppUser? _user;

  AppUser _fromMap(Map<String, dynamic> u) => AppUser(
        id: u['id'] as String? ?? 'demo',
        name: u['name'] as String? ?? 'Клиент',
        role: UserRole.fromString(u['role'] as String?),
        phone: u['phone'] as String? ?? '+996700123456',
        photoBase64: u['photoBase64'] as String?,
        notifyStatus: u['notifyStatus'] as bool? ?? true,
        notifyChat: u['notifyChat'] as bool? ?? true,
        notifyService: u['notifyService'] as bool? ?? true,
      );

  Future<void> _persist(AppUser user) => store.write('user', [
        {
          'id': user.id,
          'name': user.name,
          'role': user.role.name,
          'phone': user.phone,
          'photoBase64': user.photoBase64,
          'notifyStatus': user.notifyStatus,
          'notifyChat': user.notifyChat,
          'notifyService': user.notifyService,
        }
      ]);

  Future<Result<AppUser?>> _enter(String rawName, {String? phone}) async {
    final lower = rawName.trim().toLowerCase();
    final role = lower.startsWith('admin') || lower == 'админ'
        ? UserRole.admin
        : lower.startsWith('master') || lower == 'мастер' || lower == 'азамат'
            ? UserRole.master
            : UserRole.client;
    final displayName = switch (role) {
      UserRole.master => 'Азамат',
      UserRole.admin => 'Администратор',
      UserRole.client =>
        rawName.trim().isEmpty || rawName.toLowerCase() == 'client'
            ? 'Нургазы'
            : rawName.trim(),
    };
    _user = AppUser(
      id: role == UserRole.master ? 'm1' : 'demo',
      name: displayName,
      role: role,
      phone: phone ?? '+996700123456',
    );
    await _persist(_user!);
    return Ok(_user);
  }

  @override
  Future<Result<AppUser?>> currentUser() async {
    final list = store.read('user');
    if (list.isNotEmpty) {
      _user = _fromMap(list.first);
    }
    return Ok(_user);
  }

  @override
  Future<Result<AppUser?>> signIn(String email, String password) =>
      _enter(email);

  @override
  Future<Result<AppUser?>> register(String email, String password) =>
      _enter(email);

  @override
  Future<Result<AppUser?>> signInWithGoogle() => _enter('Нургазы');

  @override
  Future<Result<String>> sendCode(String phone) async => const Ok('demo');

  @override
  Future<Result<AppUser?>> verifyCode(String id, String code) =>
      _enter('Нургазы');

  @override
  Future<Result<AppUser>> updateProfile(AppUser user) async {
    _user = user;
    await _persist(user);
    return Ok(user);
  }

  @override
  Future<Result<void>> signOut() async {
    _user = null;
    await store.write('user', []);
    return const Ok(null);
  }
}

class DemoCarRepository implements CarRepository {
  DemoCarRepository(this.store);
  final LocalStore store;

  late final List<Car> _cars = _loadInitial();

  List<Car> _loadInitial() {
    final existing = store.read('cars');
    if (existing.isNotEmpty || store.prefs.containsKey('cars_seeded')) {
      return [for (final j in existing) _fromJson(j)];
    }
    store.prefs.setBool('cars_seeded', true);
    final seeded = [
      Car(
        id: 'car_demo_1',
        ownerId: 'demo',
        brand: 'Toyota',
        model: 'Camry',
        year: 2021,
        plate: '01 KG 777 ABC',
        vin: 'JTNB11HK103456789',
        fuel: FuelType.petrol,
        gearbox: Gearbox.automatic,
        mileage: 64200,
        nextServiceKm: 66500,
        nextServiceDate: DateTime.now().add(const Duration(days: 45)),
        mileageHistory: [
          MileageEntry(
            value: 56500,
            at: DateTime.now().subtract(const Duration(days: 220)),
          ),
          MileageEntry(
            value: 61800,
            at: DateTime.now().subtract(const Duration(days: 70)),
          ),
          MileageEntry(
            value: 64200,
            at: DateTime.now().subtract(const Duration(days: 3)),
          ),
        ],
      ),
    ];
    _persistList(seeded);
    return seeded;
  }

  Car _fromJson(Map<String, dynamic> j) => Car(
        id: j['id'] as String? ?? '',
        ownerId: j['ownerId'] as String? ?? 'demo',
        brand: j['brand'] as String? ?? '',
        model: j['model'] as String? ?? '',
        year: j['year'] as int? ?? 2020,
        plate: j['plate'] as String? ?? '',
        vin: j['vin'] as String? ?? '',
        fuel: FuelType.fromString(j['fuel'] as String?),
        gearbox: Gearbox.fromString(j['gearbox'] as String?),
        mileage: j['mileage'] as int? ?? 0,
        photoBase64: j['photoBase64'] as String?,
        nextServiceKm: j['nextServiceKm'] as int?,
        nextServiceDate: DateTime.tryParse(j['nextServiceDate'] as String? ?? ''),
        mileageHistory: [
          for (final e in (j['mileageHistory'] as List? ?? const []))
            MileageEntry.fromJson(Map<String, dynamic>.from(e as Map)),
        ],
      );

  Future<void> _persist() => _persistList(_cars);

  Future<void> _persistList(List<Car> list) => store.write('cars', [
        for (final c in list)
          {
            'id': c.id,
            'ownerId': c.ownerId,
            'brand': c.brand,
            'model': c.model,
            'year': c.year,
            'plate': c.plate,
            'vin': c.vin,
            'fuel': c.fuel.name,
            'gearbox': c.gearbox.name,
            'mileage': c.mileage,
            'photoBase64': c.photoBase64,
            'nextServiceKm': c.nextServiceKm,
            'nextServiceDate': c.nextServiceDate?.toIso8601String(),
            'mileageHistory': [for (final e in c.mileageHistory) e.toJson()],
          }
      ]);

  @override
  Future<Result<PageData<Car>>> getPage(String ownerId, Object? cursor) async =>
      Ok(PageData(List.of(_cars), null, false));

  @override
  Future<Result<Map<String, List<String>>>> getBrands() async => const Ok({
        'Toyota': ['Camry', 'Corolla', 'RAV4', 'Land Cruiser Prado', 'Highlander'],
        'Honda': ['Fit', 'Civic', 'CR-V', 'Accord'],
        'Lexus': ['RX', 'ES', 'GX', 'NX'],
        'Kia': ['K5', 'Sportage', 'Sorento', 'Rio'],
        'Hyundai': ['Sonata', 'Tucson', 'Santa Fe', 'Elantra'],
        'BMW': ['3 Series', '5 Series', 'X5', 'X3'],
      });

  @override
  Future<Result<void>> save(Car car) async {
    final isNew = car.id.isEmpty;
    final history = isNew
        ? [MileageEntry(value: car.mileage, at: DateTime.now())]
        : car.mileageHistory.isEmpty || car.mileageHistory.last.value != car.mileage
            ? [
                ...car.mileageHistory,
                MileageEntry(value: car.mileage, at: DateTime.now()),
              ]
            : car.mileageHistory;
    final saved = car.copyWith(
      id: isNew ? '${DateTime.now().microsecondsSinceEpoch}' : car.id,
      mileageHistory: history,
    );
    final index = _cars.indexWhere((c) => c.id == saved.id);
    if (index < 0) {
      _cars.insert(0, saved);
    } else {
      _cars[index] = saved;
    }
    await _persist();
    return const Ok(null);
  }

  @override
  Future<Result<Car>> updateMileage(String carId, int mileage) async {
    final index = _cars.indexWhere((c) => c.id == carId);
    if (index < 0) {
      return const Err(Failure('Автомобиль не найден'));
    }
    final old = _cars[index];
    final updated = old.copyWith(
      mileage: mileage,
      mileageHistory: [
        ...old.mileageHistory,
        MileageEntry(value: mileage, at: DateTime.now()),
      ],
    );
    _cars[index] = updated;
    await _persist();
    return Ok(updated);
  }

  @override
  Future<Result<void>> delete(String id) async {
    _cars.removeWhere((c) => c.id == id);
    await _persist();
    return const Ok(null);
  }
}

class DemoServiceRepository implements ServiceRepository {
  DemoServiceRepository(this.store);
  final LocalStore store;

  static const _start = <Service>[
    Service(
      'Плановое ТО (масло и фильтры)',
      ServiceCategory.maintenance,
      1200,
      60,
      description: 'Замена моторного масла, масляного, воздушного и салонного фильтров, осмотр уровней жидкостей.',
      masterIds: ['m1', 'm2'],
      remindKm: 10000,
      remindMonths: 12,
    ),
    Service(
      'Компьютерная диагностика',
      ServiceCategory.diagnostics,
      1000,
      30,
      description: 'Чтение и расшифровка ошибок ЭБУ, проверка датчиков, сброс сервисных интервалов.',
      masterIds: ['m1'],
    ),
    Service(
      'Замена свечей зажигания',
      ServiceCategory.engine,
      800,
      60,
      description: 'Снятие и замена комплекта свечей зажигания, проверка катушек.',
      masterIds: ['m1'],
    ),
    Service(
      'Диагностика и ремонт ходовой',
      ServiceCategory.suspension,
      2500,
      120,
      description: 'Осмотр рычагов, шаровых, сайлентблоков, амортизаторов и замена изношенных деталей.',
      masterIds: ['m2'],
    ),
    Service(
      'Замена тормозных колодок',
      ServiceCategory.brakes,
      1200,
      60,
      description: 'Замена передних или задних колодок, чистка и смазка направляющих суппортов.',
      masterIds: ['m1', 'm2'],
    ),
    Service(
      'Диагностика электрики и АКБ',
      ServiceCategory.electrics,
      900,
      30,
      description: 'Проверка генератора, аккумулятора, проводки и утечки тока.',
      masterIds: ['m2'],
    ),
    Service(
      'Полировка кузова',
      ServiceCategory.body,
      4500,
      180,
      description: 'Восстановительная полировка ЛКП и защитное покрытие воском.',
      masterIds: ['m2'],
    ),
    Service(
      'Сезонная смена шин',
      ServiceCategory.tires,
      1500,
      60,
      description: 'Снятие, перебортировка, балансировка и установка 4 колёс.',
      masterIds: ['m2'],
    ),
  ];

  List<Service> _read() => store.prefs.containsKey('services')
      ? [
          for (final j in store.read('services'))
            Service(
              j['title'] as String? ?? '',
              ServiceCategory.fromString(j['category'] as String?),
              j['price'] as int? ?? 0,
              j['duration'] as int? ?? 30,
              description: j['description'] as String? ?? '',
              masterIds: List<String>.from(j['masterIds'] as List? ?? const ['m1', 'm2']),
              remindKm: j['remindKm'] as int?,
              remindMonths: j['remindMonths'] as int?,
            ),
        ]
      : List.of(_start);

  Future<void> _write(List<Service> list) => store.write('services', [
        for (final s in list)
          {
            'title': s.title,
            'category': s.category.name,
            'price': s.priceFrom,
            'duration': s.durationMin,
            'description': s.description,
            'masterIds': s.masterIds,
            'remindKm': s.remindKm,
            'remindMonths': s.remindMonths,
          }
      ]);

  @override
  Future<Result<List<Service>>> getAll() async => Ok(_read());

  @override
  Future<void> save(Service service, String? oldTitle) {
    final list = _read()
      ..removeWhere((s) => s.title == oldTitle || s.title == service.title)
      ..add(service);
    return _write(list);
  }

  @override
  Future<void> delete(String title) =>
      _write(_read()..removeWhere((s) => s.title == title));
}

List<Job> buildDemoJobsSeed() {
  final now = DateTime.now();
  final todayAt11 = DateTime(now.year, now.month, now.day, 11, 0);
  final twoDaysAhead = DateTime(now.year, now.month, now.day + 2, 10, 0);
  final monthAgo = now.subtract(const Duration(days: 35));

  return [
    Job(
      id: 'job_demo_active',
      number: 'AC-1042',
      ownerId: 'demo',
      clientName: 'Нургазы',
      clientPhone: '+996700123456',
      carId: 'car_demo_1',
      car: 'Toyota Camry · 01 KG 777 ABC',
      service: 'Замена тормозных колодок, Компьютерная диагностика',
      date: todayAt11,
      duration: 90,
      master: 'Азамат',
      masterId: 'm1',
      comment: 'Слышен скрип при торможении спереди',
      status: JobStatus.waitingApproval,
      statusHistory: [
        StatusChange(
          status: JobStatus.booked,
          at: now.subtract(const Duration(hours: 6)),
          by: 'Нургазы',
        ),
        StatusChange(
          status: JobStatus.confirmed,
          at: now.subtract(const Duration(hours: 5)),
          by: 'Азамат',
        ),
        StatusChange(
          status: JobStatus.inDiagnostics,
          at: now.subtract(const Duration(hours: 2)),
          by: 'Азамат',
        ),
        StatusChange(
          status: JobStatus.waitingApproval,
          at: now.subtract(const Duration(minutes: 40)),
          by: 'Азамат',
        ),
      ],
      estimateVersion: 1,
      items: const [
        EstimateItem(
          'Компьютерная диагностика',
          1000,
          null,
          false,
          0.5,
          '',
          1,
          false,
          'e1',
        ),
        EstimateItem(
          'Замена передних колодок',
          1400,
          null,
          false,
          1.0,
          '',
          1,
          false,
          'e2',
        ),
        EstimateItem(
          'Колодки тормозные передние Brembo',
          4200,
          null,
          true,
          0,
          'P83099',
          1,
          false,
          'e3',
        ),
        EstimateItem(
          'Замена щёток стеклоочистителя',
          600,
          null,
          false,
          0.3,
          '',
          1,
          false,
          'e4',
        ),
      ],
      unreadForClient: 1,
      messages: [
        Message(
          'system',
          'Статус: Диагностика',
          id: 'ms1',
          senderName: 'Система',
          isSystem: true,
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
        Message(
          'master',
          'Здравствуйте! Передние колодки изношены до 2 мм, лучше заменить сразу. Смету отправил на согласование.',
          id: 'ms2',
          senderName: 'Азамат',
          createdAt: now.subtract(const Duration(minutes: 41)),
        ),
        Message(
          'system',
          'Мастер отправил смету v1 на 7 200 сом',
          id: 'ms3',
          senderName: 'Система',
          isSystem: true,
          createdAt: now.subtract(const Duration(minutes: 40)),
        ),
      ],
    ),
    Job(
      id: 'job_demo_upcoming',
      number: 'AC-1045',
      ownerId: 'demo',
      clientName: 'Нургазы',
      clientPhone: '+996700123456',
      carId: 'car_demo_1',
      car: 'Toyota Camry · 01 KG 777 ABC',
      service: 'Сезонная смена шин',
      date: twoDaysAhead,
      duration: 60,
      master: 'Бакыт',
      masterId: 'm2',
      status: JobStatus.confirmed,
      statusHistory: [
        StatusChange(
          status: JobStatus.booked,
          at: now.subtract(const Duration(days: 1)),
          by: 'Нургазы',
        ),
        StatusChange(
          status: JobStatus.confirmed,
          at: now.subtract(const Duration(hours: 18)),
          by: 'Бакыт',
        ),
      ],
    ),
    Job(
      id: 'job_demo_done',
      number: 'AC-0987',
      ownerId: 'demo',
      clientName: 'Нургазы',
      clientPhone: '+996700123456',
      carId: 'car_demo_1',
      car: 'Toyota Camry · 01 KG 777 ABC',
      service: 'Плановое ТО (масло и фильтры)',
      date: monthAgo,
      duration: 60,
      master: 'Азамат',
      masterId: 'm1',
      status: JobStatus.completed,
      statusHistory: [
        StatusChange(
          status: JobStatus.booked,
          at: monthAgo.subtract(const Duration(days: 2)),
          by: 'Нургазы',
        ),
        StatusChange(
          status: JobStatus.inProgress,
          at: monthAgo,
          by: 'Азамат',
        ),
        StatusChange(
          status: JobStatus.completed,
          at: monthAgo.add(const Duration(hours: 2)),
          by: 'Азамат',
        ),
      ],
      items: const [
        EstimateItem('Замена масла и фильтров', 1200, true, false, 1.0, '', 1, false, 'd1'),
        EstimateItem('Масло Toyota 5W-30 5л', 4800, true, true, 0, '08880-80845', 1, false, 'd2'),
        EstimateItem('Фильтр масляный', 650, true, true, 0, '04152-YZZA1', 1, false, 'd3'),
      ],
      estimateVersion: 1,
      approved: true,
      approvedAt: monthAgo,
      mileageAtService: 56500,
      paymentMethod: PaymentMethod.card,
      paidAt: monthAgo.add(const Duration(hours: 2)),
      rating: 5,
      reviewTags: const ['Быстро', 'Чисто', 'Объяснил'],
      reviewText: 'Всё аккуратно и точно в срок!',
    ),
  ];
}
