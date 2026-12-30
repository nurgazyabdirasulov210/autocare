import 'package:equatable/equatable.dart';

import '../../../core/enums/user_role.dart';

class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.name,
    required this.role,
    this.phone = '',
    this.photoBase64,
    this.notifyStatus = true,
    this.notifyChat = true,
    this.notifyService = true,
  });

  final String id;
  final String name;
  final UserRole role;
  final String phone;
  final String? photoBase64;
  final bool notifyStatus;
  final bool notifyChat;
  final bool notifyService;

  AppUser copyWith({
    String? name,
    String? phone,
    String? photoBase64,
    bool clearPhoto = false,
    bool? notifyStatus,
    bool? notifyChat,
    bool? notifyService,
  }) =>
      AppUser(
        id: id,
        name: name ?? this.name,
        role: role,
        phone: phone ?? this.phone,
        photoBase64: clearPhoto ? null : (photoBase64 ?? this.photoBase64),
        notifyStatus: notifyStatus ?? this.notifyStatus,
        notifyChat: notifyChat ?? this.notifyChat,
        notifyService: notifyService ?? this.notifyService,
      );

  @override
  List<Object?> get props => [
        id,
        name,
        role,
        phone,
        photoBase64,
        notifyStatus,
        notifyChat,
        notifyService,
      ];
}
