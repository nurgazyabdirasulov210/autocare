import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';
import '../core/services/firebase_bootstrap.dart';
import '../core/services/push_service.dart';
import '../features/auth/presentation/auth_cubit.dart';
import 'di/injection.dart';
import 'router.dart';

Future<void> bootstrap(String title) async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeBackend();
  setupDependencies(await SharedPreferences.getInstance());
  await getIt<PushService>().initialize();
  runApp(AutoCareApp(title: title));
}

Future<void> bootstrapDemo(String title) async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupDemoDependencies(await SharedPreferences.getInstance());
  runApp(AutoCareApp(title: title));
}

class AutoCareApp extends StatelessWidget {
  const AutoCareApp({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final themeController = getIt<ThemeController>();
    return BlocProvider(
      create: (_) => getIt<AuthCubit>()..check(),
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: themeController,
        builder: (_, mode, __) => ScreenUtilInit(
          designSize: const Size(390, 844),
          minTextAdapt: true,
          builder: (_, __) => MaterialApp(
            scaffoldMessengerKey: getIt.isRegistered<PushService>()
                ? getIt<PushService>().messenger
                : null,
            title: title,
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            themeMode: mode,
            onGenerateRoute: onGenerateRoute,
          ),
        ),
      ),
    );
  }
}
