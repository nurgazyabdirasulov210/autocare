import 'package:autocare/core/base/base_state.dart';
import 'package:autocare/core/base/pagination.dart';
import 'package:autocare/core/base/result.dart';
import 'package:autocare/core/enums/car_enums.dart';
import 'package:autocare/core/enums/user_role.dart';
import 'package:autocare/core/services/local_store.dart';
import 'package:autocare/features/auth/domain/app_user.dart';
import 'package:autocare/features/auth/domain/auth_repository.dart';
import 'package:autocare/features/auth/domain/auth_use_cases.dart';
import 'package:autocare/features/auth/presentation/auth_cubit.dart';
import 'package:autocare/features/garage/domain/car.dart';
import 'package:autocare/features/garage/domain/car_repository.dart';
import 'package:autocare/features/garage/domain/car_use_cases.dart';
import 'package:autocare/features/garage/presentation/cars_cubit.dart';
import 'package:autocare/features/jobs/jobs.dart';
import 'package:autocare/features/jobs/jobs_cubit.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockCarRepository extends Mock implements CarRepository {}

void main() {
  const clientUser = AppUser(id: 'u1', name: 'Нургазы', role: UserRole.client);
  const sampleCar = Car(
    id: 'c1',
    ownerId: 'u1',
    brand: 'Toyota',
    model: 'Camry',
    year: 2021,
    plate: '01 KG 777 ABC',
    vin: 'JTNB11HK103456789',
    fuel: FuelType.petrol,
    gearbox: Gearbox.automatic,
    mileage: 50000,
  );

  late MockAuthRepository authRepo;
  late MockCarRepository carRepo;

  setUp(() {
    authRepo = MockAuthRepository();
    carRepo = MockCarRepository();
  });

  AuthCubit buildAuthCubit() => AuthCubit(
        GetCurrentUserUseCase(authRepo),
        SignInUseCase(authRepo),
        RegisterUseCase(authRepo),
        GoogleSignInUseCase(authRepo),
        SendCodeUseCase(authRepo),
        VerifyCodeUseCase(authRepo),
        UpdateProfileUseCase(authRepo),
        SignOutUseCase(authRepo),
      );

  blocTest<AuthCubit, BaseState<AppUser?>>(
    'AuthCubit.check emits Loading then Success when signed in',
    build: () {
      when(() => authRepo.currentUser())
          .thenAnswer((_) async => const Ok(clientUser));
      return buildAuthCubit();
    },
    act: (cubit) => cubit.check(),
    expect: () => const [
      Loading<AppUser?>(),
      Success<AppUser?>(clientUser),
    ],
  );

  blocTest<AuthCubit, BaseState<AppUser?>>(
    'AuthCubit.signIn emits Loading then Failed on error',
    build: () {
      when(() => authRepo.signIn('a', 'b'))
          .thenAnswer((_) async => const Err(Failure('Ошибка входа')));
      return buildAuthCubit();
    },
    act: (cubit) => cubit.signIn('a', 'b'),
    expect: () => const [
      Loading<AppUser?>(),
      Failed<AppUser?>('Ошибка входа'),
    ],
  );

  blocTest<AuthCubit, BaseState<AppUser?>>(
    'AuthCubit.signOut emits Success(null)',
    build: () {
      when(() => authRepo.signOut()).thenAnswer((_) async => const Ok(null));
      return buildAuthCubit();
    },
    act: (cubit) => cubit.signOut(),
    expect: () => const [Success<AppUser?>(null)],
  );

  blocTest<CarsCubit, PaginatedState<Car>>(
    'CarsCubit.loadMore loads page of cars',
    build: () {
      when(() => carRepo.getPage('u1', null)).thenAnswer(
        (_) async => const Ok(PageData([sampleCar], null, false)),
      );
      return CarsCubit(
        'u1',
        GetCarsPageUseCase(carRepo),
        DeleteCarUseCase(carRepo),
      );
    },
    act: (cubit) => cubit.loadMore(),
    expect: () => const [
      PaginatedState<Car>(loading: true),
      PaginatedState<Car>(items: [sampleCar], hasMore: false),
    ],
  );

  test('JobsCubit.sendEstimate increments version and adds system message',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = JobRepository(LocalStore(prefs));
    const masterUser = AppUser(id: 'm1', name: 'Азамат', role: UserRole.master);
    final job = Job(
      id: 'j1',
      ownerId: 'u1',
      car: 'Toyota Camry · 01 KG 777 ABC',
      service: 'ТО',
      date: DateTime(2030, 1, 7, 10),
      master: 'Азамат',
      masterId: 'm1',
      status: JobStatus.inDiagnostics,
      items: const [EstimateItem('Замена масла', 1200, null)],
    );
    await repo.save(job);
    final cubit = JobsCubit(repo, masterUser);
    await cubit.sendEstimate(job);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.first.status, JobStatus.waitingApproval);
    expect(cubit.state.first.estimateVersion, 1);
    expect(cubit.state.first.messages.any((m) => m.isSystem), isTrue);
    await cubit.close();
  });

  test('JobsCubit.approveEstimate approves selected items and saves version',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = JobRepository(LocalStore(prefs));
    final job = Job(
      id: 'j2',
      ownerId: 'u1',
      car: 'Toyota Camry · 01 KG 777 ABC',
      service: 'Тормоза',
      date: DateTime(2030, 1, 7, 10),
      master: 'Азамат',
      masterId: 'm1',
      status: JobStatus.waitingApproval,
      estimateVersion: 1,
      items: const [
        EstimateItem('Колодки', 4000, true, true),
        EstimateItem('Дворники', 600, false, false),
      ],
    );
    await repo.save(job);
    final cubit = JobsCubit(repo, clientUser);
    await cubit.approveEstimate(job);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.first.status, JobStatus.inProgress);
    expect(cubit.state.first.approved, isTrue);
    expect(cubit.state.first.estimateVersions.length, 1);
    expect(cubit.state.first.estimateVersions.first.approvedTotal, 4000);
    await cubit.close();
  });
}
