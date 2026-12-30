import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection.dart';
import '../../../app/router.dart';
import '../../../core/app_strings.dart';
import '../../../core/base/base_state.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/services/local_store.dart';
import '../domain/app_user.dart';
import 'auth_cubit.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: BlocConsumer<AuthCubit, BaseState<AppUser?>>(
          listener: (context, state) {
            if (state is Success<AppUser?>) {
              final seen =
                  getIt<LocalStore>().prefs.getBool('onboarded') ?? false;
              Navigator.pushReplacementNamed(
                context,
                state.data != null
                    ? Routes.home
                    : seen
                        ? Routes.login
                        : Routes.onboarding,
              );
            }
          },
          builder: (context, state) {
            if (state is Failed<AppUser?>) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline,
                        size: 48, color: context.colors.error),
                    const SizedBox(height: 12),
                    Text(state.message, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.read<AuthCubit>().check(),
                      child: const Text(AppStrings.retry),
                    ),
                  ],
                ),
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.7, end: 1),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutBack,
                  builder: (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: context.colors.primary,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Icon(
                      Icons.directions_car_filled,
                      size: 44,
                      color: context.colors.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  AppStrings.appName,
                  style: context.textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 24),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
