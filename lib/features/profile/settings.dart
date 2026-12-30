import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/di/injection.dart';
import '../../core/app_strings.dart';
import '../../core/extensions/extensions.dart';
import '../../core/services/photo_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../auth/domain/app_user.dart';
import '../auth/presentation/auth_cubit.dart';

class ProfileSettings extends StatefulWidget {
  const ProfileSettings({super.key, required this.user});
  final AppUser user;

  @override
  State<ProfileSettings> createState() => _ProfileSettingsState();
}

class _ProfileSettingsState extends State<ProfileSettings> {
  late final _name = TextEditingController(text: widget.user.name);
  late final _phone = TextEditingController(text: widget.user.phone);
  bool _saving = false;

  @override
  void didUpdateWidget(covariant ProfileSettings oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id) {
      _name.text = widget.user.name;
      _phone.text = widget.user.phone;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save(AppUser updated, {bool showSnack = false}) async {
    setState(() => _saving = true);
    final ok = await context.read<AuthCubit>().updateProfile(updated);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok && showSnack) context.showSnack(AppStrings.profileSaved);
  }

  Future<void> _pickPhoto() async {
    final base64 = await getIt<PhotoService>().pickBase64(maxWidth: 512);
    if (base64 == null || !mounted) return;
    await _save(widget.user.copyWith(photoBase64: base64));
  }

  @override
  Widget build(BuildContext context) {
    final themeController = getIt<ThemeController>();
    final user = widget.user;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _pickPhoto,
                  child: Stack(
                    children: [
                      UserAvatar(
                        base64Data: user.photoBase64,
                        name: user.name,
                        radius: 34,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: context.colors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.camera_alt_outlined,
                            size: 14,
                            color: context.colors.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name.isEmpty ? user.role.title : user.name,
                        style: context.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(user.role.icon,
                              size: 15, color: user.role.color),
                          const SizedBox(width: 6),
                          Text(
                            user.role.title,
                            style: TextStyle(color: user.role.color),
                          ),
                        ],
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 28),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: _pickPhoto,
                        child: const Text(AppStrings.changePhoto),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: AppStrings.name,
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: AppStrings.phone,
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: FilledButton.tonal(
            onPressed: _saving
                ? null
                : () => _save(
                      user.copyWith(
                        name: _name.text.trim(),
                        phone: _phone.text.trim(),
                      ),
                      showSnack: true,
                    ),
            child: const Text(AppStrings.save),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: SectionHeader(AppStrings.notifications),
        ),
        SwitchListTile(
          title: const Text(AppStrings.notifyStatus),
          value: user.notifyStatus,
          onChanged: (v) => _save(user.copyWith(notifyStatus: v)),
        ),
        SwitchListTile(
          title: const Text(AppStrings.notifyChat),
          value: user.notifyChat,
          onChanged: (v) => _save(user.copyWith(notifyChat: v)),
        ),
        SwitchListTile(
          title: const Text(AppStrings.notifyService),
          value: user.notifyService,
          onChanged: (v) => _save(user.copyWith(notifyService: v)),
        ),
        const Divider(height: 24, indent: 16, endIndent: 16),
        ValueListenableBuilder<ThemeMode>(
          valueListenable: themeController,
          builder: (_, mode, __) => SwitchListTile(
            secondary: Icon(
              mode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode,
            ),
            title: const Text(AppStrings.darkTheme),
            value: mode == ThemeMode.dark,
            onChanged: themeController.setDark,
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 6, 16, 0),
          child: Text(
            AppStrings.demoModeNote,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ),
      ],
    );
  }
}
