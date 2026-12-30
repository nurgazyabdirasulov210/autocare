import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/router.dart';
import '../../../app/di/injection.dart';
import '../../../core/app_strings.dart';
import '../../../core/base/base_state.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/ref_layout.dart';
import '../../../core/services/backend_callable.dart';
import '../../../core/widgets.dart';
import '../domain/app_user.dart';
import 'auth_cubit.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController(text: '+996');
  final _code = TextEditingController();
  String? _verificationId;
  bool _showEmail = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final number = _phone.text.trim();
    if (!number.isValidPhone) {
      context.showSnack(AppStrings.badPhone);
      return;
    }
    final id = await context.read<AuthCubit>().sendCode(number);
    if (mounted && id != null && id.isNotEmpty) {
      setState(() => _verificationId = id);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool hidden = false,
    TextInputType? type,
    IconData? icon,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: TextField(
        controller: controller,
        obscureText: hidden,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: icon == null ? null : Icon(icon),
        ),
      ),
    );
  }

  Widget _demoLogin(AuthCubit cubit) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<AuthCubit, BaseState<AppUser?>>(
          listener: (context, state) {
            if (state is Failed<AppUser?>) context.showSnack(state.message);
            if (state is Success<AppUser?> && state.data != null) {
              Navigator.pushReplacementNamed(context, Routes.home);
            }
          },
          builder: (context, state) {
            final busy = state is Loading<AppUser?>;
            final colors = Theme.of(context).colorScheme;
            final dark = Theme.of(context).brightness == Brightness.dark;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(Icons.directions_car_filled_outlined,
                              color: colors.onPrimary),
                        ),
                        const SizedBox(width: 12),
                        Text('AutoCare',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Container(
                      height: 190,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: dark
                              ? const [Color(0xFF313942), Color(0xFF20262D)]
                              : const [Color(0xFFE9EEF2), Color(0xFFD8E2E9)],
                        ),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Positioned(
                            right: -32,
                            top: -48,
                            child: Container(
                              width: 160,
                              height: 160,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                  width: 20,
                                ),
                              ),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: AssetOr('assets/car.png', 'AutoCare',
                                height: 160),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text('Добро пожаловать',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                                fontWeight: FontWeight.w800, height: 1.15)),
                    const SizedBox(height: 8),
                    Text(
                        'Записывайтесь на сервис и следите за ремонтом автомобиля.',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: colors.onSurfaceVariant,
                              height: 1.4,
                            )),
                    const SizedBox(height: 24),
                    if (busy) const LinearProgressIndicator(),
                    OutlinedButton.icon(
                      onPressed: busy ? null : cubit.signInWithGoogle,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: colors.surface,
                        side: BorderSide(color: colors.outlineVariant),
                        minimumSize: const Size.fromHeight(56),
                      ),
                      icon: const Text('G',
                          style: TextStyle(
                              color: Color(0xFF4285F4),
                              fontSize: 22,
                              fontWeight: FontWeight.w800)),
                      label: const Text('Войти через Google'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => showDialog<void>(
                                context: context,
                                builder: (dialog) => SimpleDialog(
                                  title: const Text('Выберите роль'),
                                  children: [
                                    for (final (label, login) in [
                                      ('Клиент', 'client'),
                                      ('Мастер', 'master'),
                                      ('Администратор', 'admin'),
                                    ])
                                      SimpleDialogOption(
                                        onPressed: () {
                                          Navigator.pop(dialog);
                                          cubit.signIn(login, '');
                                        },
                                        child: Text(label),
                                      ),
                                  ],
                                ),
                              ),
                      child: const Text('Выбрать роль'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AuthCubit>();
    if (!getIt.isRegistered<BackendCallable>()) return _demoLogin(cubit);
    return Scaffold(
      appBar: const BigBar(AppStrings.appName, 'вход в сервис'),
      body: Sheet(
        child: BlocConsumer<AuthCubit, BaseState<AppUser?>>(
          listener: (context, state) {
            if (state is Failed<AppUser?>) context.showSnack(state.message);
            if (state is Success<AppUser?> && state.data != null) {
              Navigator.pushReplacementNamed(context, Routes.home);
            }
          },
          builder: (context, state) {
            final busy = state is Loading<AppUser?>;
            return ListView(
              padding: EdgeInsets.all(20.r),
              children: [
                if (busy)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(),
                  ),
                const Center(
                  child: AssetOr('assets/car.png', 'AutoCare', height: 130),
                ),
                SizedBox(height: 16.h),
                Text(
                  AppStrings.slogan,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.colors.onSurfaceVariant),
                ),
                SizedBox(height: 20.h),
                _field(
                  _phone,
                  AppStrings.phone,
                  type: TextInputType.phone,
                  icon: Icons.phone_outlined,
                ),
                if (_verificationId == null)
                  FilledButton(
                    onPressed: busy ? null : _sendCode,
                    child: const Text(AppStrings.getCode),
                  )
                else ...[
                  _field(
                    _code,
                    AppStrings.code,
                    type: TextInputType.number,
                    icon: Icons.sms_outlined,
                  ),
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => cubit.verifyCode(
                              _verificationId!,
                              _code.text.trim(),
                            ),
                    child: const Text(AppStrings.confirm),
                  ),
                ],
                SizedBox(height: 10.h),
                OutlinedButton.icon(
                  icon: const Icon(Icons.g_mobiledata, size: 28),
                  onPressed: busy ? null : cubit.signInWithGoogle,
                  label: const Text(AppStrings.google),
                ),
                SizedBox(height: 16.h),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => setState(() => _showEmail = !_showEmail),
                  icon:
                      Icon(_showEmail ? Icons.expand_less : Icons.expand_more),
                  label: const Text(AppStrings.emailLogin),
                ),
                if (_showEmail) ...[
                  _field(
                    _email,
                    AppStrings.email,
                    type: TextInputType.emailAddress,
                    icon: Icons.email_outlined,
                  ),
                  _field(
                    _password,
                    AppStrings.password,
                    hidden: true,
                    icon: Icons.lock_outline,
                  ),
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () =>
                            cubit.signIn(_email.text.trim(), _password.text),
                    child: const Text(AppStrings.signIn),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
