import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/di/injection.dart';
import '../../core/app_strings.dart';
import '../../core/enums/user_role.dart';
import '../../core/extensions/extensions.dart';
import '../../core/widgets.dart';
import '../auth/domain/app_user.dart';
import '../masters/domain/master.dart';
import 'chat_screen.dart';
import 'jobs.dart';
import 'jobs_cubit.dart';

class ChatsListScreen extends StatelessWidget {
  const ChatsListScreen({super.key, required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final isClient = user.role == UserRole.client;
    final masterRepo = getIt<MasterRepository>();

    return Scaffold(
      appBar: const BigBar('Ваши', 'чаты'),
      body: Sheet(
        child: BlocBuilder<JobsCubit, List<Job>>(
          builder: (context, jobs) {
            final cubit = context.read<JobsCubit>();
            final list = [...jobs]..sort((a, b) {
                final aTime = a.messages.isNotEmpty
                    ? (a.messages.last.createdAt ?? a.date)
                    : a.date;
                final bTime = b.messages.isNotEmpty
                    ? (b.messages.last.createdAt ?? b.date)
                    : b.date;
                return bTime.compareTo(aTime);
              });
            if (list.isEmpty) {
              return const EmptyStateView(
                icon: Icons.chat_bubble_outline,
                title: AppStrings.noChats,
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final job = list[i];
                final last = job.messages.isNotEmpty ? job.messages.last : null;
                final unread =
                    isClient ? job.unreadForClient : job.unreadForMaster;
                final master = masterRepo.getByName(job.master);
                final peerName = isClient ? job.master : job.clientName;
                return Card(
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    leading: Stack(
                      children: [
                        UserAvatar(
                          assetPath: isClient ? master?.avatarAsset : null,
                          name: peerName,
                          radius: 24,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 11,
                            height: 11,
                            decoration: BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: context.colors.surface,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$peerName · ${job.displayNumber}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (last?.createdAt != null)
                          Text(
                            last!.createdAt!.formattedTime,
                            style: TextStyle(
                              fontSize: 12,
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                    subtitle: Row(
                      children: [
                        Expanded(
                          child: Text(
                            last == null
                                ? job.car
                                : last.text.isNotEmpty
                                    ? last.text
                                    : 'Фотография',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: unread > 0
                                  ? context.colors.onSurface
                                  : context.colors.onSurfaceVariant,
                              fontWeight: unread > 0
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                        if (unread > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.primary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$unread',
                              style: TextStyle(
                                color: context.colors.onPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BlocProvider.value(
                          value: cubit,
                          child: ChatScreen(jobId: job.id, user: user),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
