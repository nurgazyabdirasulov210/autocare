import '../../../core/enums/user_role.dart';
import '../domain/app_user.dart';

class UserDto {
  const UserDto({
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
  final String role;
  final String phone;
  final String? photoBase64;
  final bool notifyStatus;
  final bool notifyChat;
  final bool notifyService;

  factory UserDto.fromJson(String id, Map<String, dynamic> json) => UserDto(
        id: id,
        name: json['name'] as String? ?? '',
        role: json['role'] as String? ?? 'client',
        phone: json['phone'] as String? ?? '',
        photoBase64: json['photoUrl'] as String?,
        notifyStatus:
            (json['notifySettings'] as Map?)?['status'] as bool? ?? true,
        notifyChat: (json['notifySettings'] as Map?)?['chat'] as bool? ?? true,
        notifyService:
            (json['notifySettings'] as Map?)?['service'] as bool? ?? true,
      );

  AppUser toEntity() => AppUser(
        id: id,
        name: name,
        role: UserRole.fromString(role),
        phone: phone,
        photoBase64: photoBase64,
        notifyStatus: notifyStatus,
        notifyChat: notifyChat,
        notifyService: notifyService,
      );
}
