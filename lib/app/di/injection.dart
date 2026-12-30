import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/local_store.dart';
import '../../core/services/backend_callable.dart';
import '../../core/services/push_service.dart';
import '../../core/services/photo_service.dart';
import '../../core/services/secure_storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../../demo/demo_repositories.dart';
import '../../features/auth/data/auth_data_source.dart';
import '../../features/admin/admin_repository.dart';
import '../../features/auth/data/auth_repository_impl.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/domain/auth_use_cases.dart';
import '../../features/auth/presentation/auth_cubit.dart';
import '../../features/garage/data/car_repository_impl.dart';
import '../../features/garage/domain/car_repository.dart';
import '../../features/garage/domain/car_use_cases.dart';
import '../../features/garage/presentation/cars_cubit.dart';
import '../../features/jobs/booking_rules.dart';
import '../../features/jobs/jobs.dart';
import '../../features/jobs/data/firestore_job_repository.dart';
import '../../features/jobs/jobs_cubit.dart';
import '../../features/masters/domain/master.dart';
import '../../features/masters/data/firestore_master_repository.dart';
import '../../features/services/data/service_repository_impl.dart';
import '../../features/services/domain/services.dart';

final getIt = GetIt.instance;

void setupDependencies(SharedPreferences prefs) {
  final store = LocalStore(prefs);
  getIt.registerSingleton(store);
  getIt
    ..registerSingleton(ThemeController(store))
    ..registerLazySingleton(PhotoService.new)
    ..registerLazySingleton(SecureStorageService.new)
    ..registerLazySingleton(
        () => AuthDataSource(FirebaseAuth.instance, FirebaseFirestore.instance))
    ..registerLazySingleton<AuthRepository>(
        () => AuthRepositoryImpl(getIt(), getIt(),
            onLoaded: () async {
              await getIt<MasterRepository>().refresh();
              await getIt<PushService>().register();
            },
            onSigningOut: () => getIt<PushService>().unregister()))
    ..registerLazySingleton<CarRepository>(
        () => CarRepositoryImpl(FirebaseFirestore.instance))
    ..registerLazySingleton<ServiceRepository>(
        () => ServiceRepositoryImpl(FirebaseFirestore.instance))
    ..registerLazySingleton(BackendCallable.new)
    ..registerLazySingleton(() => PushService(FirebaseFirestore.instance))
    ..registerLazySingleton(
        () => AdminRepository(FirebaseFirestore.instance, getIt()))
    ..registerLazySingleton<MasterRepository>(
        () => FirestoreMasterRepository(FirebaseFirestore.instance))
    ..registerLazySingleton<JobRepository>(() =>
        FirestoreJobRepository(FirebaseFirestore.instance, getIt(), store));
  _registerCommon();
}

Future<void> setupDemoDependencies(SharedPreferences prefs) async {
  final store = LocalStore(prefs);
  getIt.registerSingleton(store);
  getIt
    ..registerSingleton(ThemeController(store))
    ..registerLazySingleton(PhotoService.new)
    ..registerLazySingleton(SecureStorageService.new)
    ..registerLazySingleton<AuthRepository>(() => DemoAuthRepository(getIt()))
    ..registerLazySingleton<CarRepository>(() => DemoCarRepository(getIt()))
    ..registerLazySingleton<ServiceRepository>(
        () => DemoServiceRepository(getIt()))
    ..registerLazySingleton<MasterRepository>(DemoMasterRepository.new)
    ..registerLazySingleton(() => JobRepository(store));
  _registerCommon();
  await getIt<JobRepository>().seedIfEmpty(buildDemoJobsSeed());
}

void _registerCommon() {
  getIt
    ..registerLazySingleton(ChangeStatusUseCase.new)
    ..registerLazySingleton(FreeSlotsUseCase.new)
    ..registerLazySingleton(() => AnyFreeMasterUseCase(getIt()))
    ..registerLazySingleton(CalculateEstimateUseCase.new)
    ..registerLazySingleton(CalculateNextServiceUseCase.new)
    ..registerFactoryParam<JobsCubit, AppUser, void>(
      (user, _) => JobsCubit(
        getIt(),
        user,
        carRepository: getIt(),
        changeStatus: getIt(),
      ),
    )
    ..registerLazySingleton(() => GetServicesUseCase(getIt()))
    ..registerLazySingleton(() => GetCarsPageUseCase(getIt()))
    ..registerLazySingleton(() => GetBrandsUseCase(getIt()))
    ..registerLazySingleton(() => SaveCarUseCase(getIt()))
    ..registerLazySingleton(() => UpdateMileageUseCase(getIt()))
    ..registerLazySingleton(() => DeleteCarUseCase(getIt()))
    ..registerFactoryParam<CarsCubit, String, void>(
        (id, _) => CarsCubit(id, getIt(), getIt()))
    ..registerLazySingleton(() => GetCurrentUserUseCase(getIt()))
    ..registerLazySingleton(() => SignInUseCase(getIt()))
    ..registerLazySingleton(() => RegisterUseCase(getIt()))
    ..registerLazySingleton(() => GoogleSignInUseCase(getIt()))
    ..registerLazySingleton(() => SendCodeUseCase(getIt()))
    ..registerLazySingleton(() => VerifyCodeUseCase(getIt()))
    ..registerLazySingleton(() => UpdateProfileUseCase(getIt()))
    ..registerLazySingleton(() => SignOutUseCase(getIt()))
    ..registerFactory(() => AuthCubit(
          getIt(),
          getIt(),
          getIt(),
          getIt(),
          getIt(),
          getIt(),
          getIt(),
          getIt(),
        ));
}
