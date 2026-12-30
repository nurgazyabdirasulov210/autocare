import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/di/injection.dart';
import '../../core/app_strings.dart';
import '../../core/enums/user_role.dart';
import '../../core/extensions/extensions.dart';
import '../../core/services/photo_service.dart';
import '../../core/widgets.dart';
import '../auth/domain/app_user.dart';
import '../masters/domain/master.dart';
import 'jobs.dart';
import 'jobs_cubit.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.jobId, required this.user});
  final String jobId;
  final AppUser user;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<JobsCubit>();
      final matches = cubit.state.where((j) => j.id == widget.jobId);
      if (matches.isNotEmpty) cubit.markChatRead(matches.first);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(Job job) async {
    final value = _text.text.trim();
    if (value.isEmpty) return;
    _text.clear();
    await context.read<JobsCubit>().sendMessage(job, text: value);
    _scrollToBottom();
  }

  Future<void> _sendPhoto(Job job) async {
    final base64 = await getIt<PhotoService>().pickBase64(maxWidth: 900);
    if (base64 == null || !mounted) return;
    await context.read<JobsCubit>().sendMessage(
          job,
          text: _text.text.trim(),
          imageBase64: base64,
        );
    _text.clear();
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<JobsCubit>();
    final matches = cubit.state.where((j) => j.id == widget.jobId);
    if (matches.isEmpty) {
      return const Scaffold(
        body: EmptyStateView(icon: Icons.chat_outlined, title: AppStrings.noChats),
      );
    }
    final job = matches.first;
    final isClient = widget.user.role == UserRole.client;
    final master = getIt<MasterRepository>().getByName(job.master);
    final peerName = isClient
        ? (job.master.isNotEmpty ? job.master : AppStrings.master)
        : job.clientName;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Row(
          children: [
            UserAvatar(
              assetPath: isClient ? master?.avatarAsset : null,
              name: peerName,
              radius: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    peerName,
                    style: context.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '${AppStrings.online} · ${job.displayNumber}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Sheet(
        child: Column(
          children: [
            Expanded(
              child: job.messages.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.forum_outlined,
                      title: AppStrings.noMessagesYet,
                    )
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                      itemCount: job.messages.length,
                      itemBuilder: (_, i) {
                        final m = job.messages[i];
                        if (m.isSystem) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: context.colors.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  m.text,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }
                        final mine = m.senderRole == widget.user.role.name;
                        return Align(
                          alignment: mine
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.78,
                            ),
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: mine
                                  ? context.colors.primary
                                  : context.colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (m.imageBase64 != null) ...[
                                  GestureDetector(
                                    onTap: () => showFullScreenPhoto(
                                      context,
                                      base64Data: m.imageBase64!,
                                    ),
                                    child: LocalOrAssetImage(
                                      base64Data: m.imageBase64,
                                      width: 210,
                                      height: 150,
                                      fit: BoxFit.cover,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  if (m.text.isNotEmpty)
                                    const SizedBox(height: 6),
                                ],
                                if (m.text.isNotEmpty)
                                  Text(
                                    m.text,
                                    style: TextStyle(
                                      color: mine
                                          ? context.colors.onPrimary
                                          : context.colors.onSurface,
                                    ),
                                  ),
                                const SizedBox(height: 3),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      m.createdAt?.formattedTime ?? '',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: mine
                                            ? context.colors.onPrimary
                                                .withValues(alpha: 0.7)
                                            : context.colors.onSurfaceVariant,
                                      ),
                                    ),
                                    if (mine) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.done_all,
                                        size: 13,
                                        color: context.colors.onPrimary
                                            .withValues(alpha: 0.75),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: () => _sendPhoto(job),
                      icon: const Icon(Icons.photo_outlined),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _text,
                        minLines: 1,
                        maxLines: 3,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(job),
                        decoration: const InputDecoration(
                          hintText: AppStrings.message,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: () => _send(job),
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
