import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/di/injection.dart';
import '../../core/app_strings.dart';
import '../../core/enums/user_role.dart';
import '../../core/extensions/extensions.dart';
import '../../core/services/photo_service.dart';
import '../../core/widgets.dart';
import '../auth/domain/app_user.dart';
import '../masters/domain/master.dart';
import 'booking_screen.dart';
import 'chat_screen.dart';
import 'jobs.dart';
import 'jobs_cubit.dart';
import 'receipt_screen.dart';

class JobScreen extends StatefulWidget {
  const JobScreen({super.key, required this.jobId, required this.user});
  final String jobId;
  final AppUser user;

  @override
  State<JobScreen> createState() => _JobScreenState();
}

class _JobScreenState extends State<JobScreen> {
  final _reviewText = TextEditingController();
  final _reviewTags = <String>{};
  int _reviewRating = 5;
  double? _uploadProgress;

  @override
  void dispose() {
    _reviewText.dispose();
    super.dispose();
  }

  Future<void> _openEstimateEditor(JobsCubit cubit, Job job,
      {required bool isPart}) async {
    final titleCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final hoursCtrl = TextEditingController(text: '1.0');
    final articleCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    var clientOwn = false;

    final item = await showModalBottomSheet<EstimateItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            20 + MediaQuery.of(sheetCtx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isPart ? AppStrings.addPart : AppStrings.addWork,
                  style: context.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: isPart ? AppStrings.partName : AppStrings.work,
                  ),
                ),
                const SizedBox(height: 10),
                if (isPart) ...[
                  TextField(
                    controller: articleCtrl,
                    decoration: const InputDecoration(
                      labelText: AppStrings.article,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: AppStrings.qty,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          enabled: !clientOwn,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: AppStrings.cost,
                          ),
                        ),
                      ),
                    ],
                  ),
                  CheckboxListTile(
                    value: clientOwn,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(AppStrings.clientOwnPart),
                    onChanged: (v) => setSheet(() => clientOwn = v ?? false),
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: hoursCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: AppStrings.hours,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: AppStrings.cost,
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () {
                    final name = titleCtrl.text.trim();
                    final price = clientOwn
                        ? 0
                        : (int.tryParse(priceCtrl.text.trim()) ?? 0);
                    final qty = int.tryParse(qtyCtrl.text.trim()) ?? 1;
                    final hours =
                        double.tryParse(hoursCtrl.text.replaceAll(',', '.')) ??
                            0;
                    if (name.isEmpty || (!clientOwn && price <= 0)) return;
                    Navigator.pop(
                      sheetCtx,
                      EstimateItem(
                        name,
                        price,
                        null,
                        isPart,
                        hours,
                        articleCtrl.text.trim(),
                        qty <= 0 ? 1 : qty,
                        clientOwn,
                        '${DateTime.now().microsecondsSinceEpoch}',
                      ),
                    );
                  },
                  child: const Text(AppStrings.addItem),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    priceCtrl.dispose();
    hoursCtrl.dispose();
    articleCtrl.dispose();
    qtyCtrl.dispose();

    if (item != null) {
      await cubit.save(job.addItem(item));
    }
  }

  Future<void> _addPhotoReport(JobsCubit cubit, Job job) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text(AppStrings.fromGallery),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text(AppStrings.fromCamera),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final base64 =
        await getIt<PhotoService>().pickBase64(source: source, maxWidth: 900);
    if (base64 == null || !mounted) return;

    final captionCtrl = TextEditingController();
    final caption = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text(AppStrings.photoCaption),
        content: TextField(
          controller: captionCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: AppStrings.photoCaptionHint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, captionCtrl.text.trim()),
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    );
    captionCtrl.dispose();
    if (caption == null || !mounted) return;

    // Show simulated upload progress bar for local storage flow.
    setState(() => _uploadProgress = 0.25);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    setState(() => _uploadProgress = 0.65);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    setState(() => _uploadProgress = 1.0);
    await cubit.addPhotoReport(
      job,
      JobPhoto(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        base64Data: base64,
        caption: caption,
        at: DateTime.now(),
      ),
    );
    if (mounted) setState(() => _uploadProgress = null);
  }

  Future<void> _completeWithPayment(JobsCubit cubit, Job job) async {
    var method = PaymentMethod.cash;
    final mileageCtrl = TextEditingController(
      text: job.mileageAtService?.toString() ?? '',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, setDialog) => AlertDialog(
          title: const Text(AppStrings.completeJob),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppStrings.paymentMethod,
                style: context.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in PaymentMethod.values)
                    ChoiceChip(
                      avatar: Icon(m.icon, size: 16),
                      label: Text(m.title),
                      selected: method == m,
                      onSelected: (_) => setDialog(() => method = m),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: mileageCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: AppStrings.mileageAtService,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text(AppStrings.done),
            ),
          ],
        ),
      ),
    );
    final mileage = int.tryParse(mileageCtrl.text.trim());
    mileageCtrl.dispose();
    if (ok == true) {
      await cubit.transitionStatus(
        job,
        JobStatus.completed,
        paymentMethod: method,
        mileageAtService: mileage,
      );
    }
  }

  Future<void> _cancelJob(JobsCubit cubit, Job job,
      {required bool isClient}) async {
    if (isClient && job.date.difference(DateTime.now()).inHours < 3) {
      context.showSnack(AppStrings.tooLateToCancel);
      return;
    }
    final reasonCtrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Отменить запись?'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(labelText: AppStrings.cancelReason),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text(AppStrings.back),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, reasonCtrl.text.trim()),
            child: const Text(AppStrings.cancel),
          ),
        ],
      ),
    );
    reasonCtrl.dispose();
    if (reason != null) {
      await cubit.transitionStatus(
        job,
        JobStatus.cancelled,
        cancelReason: reason,
      );
    }
  }

  Future<void> _reschedule(JobsCubit cubit, Job job) async {
    final updated = await Navigator.push<Job>(
      context,
      MaterialPageRoute(
        builder: (_) => BookingScreen(
          ownerId: job.ownerId,
          clientName: job.clientName,
          clientPhone: job.clientPhone,
          rescheduleJob: job,
        ),
      ),
    );
    if (updated != null && mounted) {
      await cubit.reschedule(
        job,
        newDate: updated.date,
        master: updated.master,
        masterId: updated.masterId,
      );
      if (mounted) context.showSnack(AppStrings.bookingRescheduled);
    }
  }

  Widget _buildTimeline(Job job) {
    final steps = JobStatus.timelineSteps;
    final currentIndex = job.status.stepIndex;
    final historyByStatus = {
      for (final h in job.statusHistory) h.status: h,
    };

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppStrings.statusTimeline,
                  style: context.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: StatusBadge(
                    job.status,
                    key: ValueKey(job.status),
                    compact: true,
                  ),
                ),
              ],
            ),
            if (job.status == JobStatus.cancelled) ...[
              const SizedBox(height: 12),
              Text(
                job.cancelReason?.isNotEmpty == true
                    ? 'Причина: ${job.cancelReason}'
                    : 'Заказ-наряд отменён',
                style: const TextStyle(color: Colors.red),
              ),
            ] else ...[
              const SizedBox(height: 14),
              for (var i = 0; i < steps.length; i++) ...[
                () {
                  final step = steps[i];
                  final reached = currentIndex >= step.stepIndex;
                  final isCurrent = job.status == step ||
                      (job.status == JobStatus.waitingParts &&
                          step == JobStatus.inProgress);
                  final change = historyByStatus[step];
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: reached
                                  ? step.color
                                  : context.colors.outlineVariant,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              reached ? Icons.check : step.icon,
                              size: 13,
                              color: Colors.white,
                            ),
                          ),
                          if (i < steps.length - 1)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: 2,
                              height: 22,
                              color: currentIndex > step.stepIndex
                                  ? steps[i + 1].color
                                  : context.colors.outlineVariant,
                            ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isCurrent &&
                                          job.status == JobStatus.waitingParts
                                      ? JobStatus.waitingParts.title
                                      : step.title,
                                  style: TextStyle(
                                    fontWeight: isCurrent
                                        ? FontWeight.w700
                                        : reached
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                    color: reached
                                        ? context.colors.onSurface
                                        : context.colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              if (change != null)
                                Text(
                                  change.at.formattedTime,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: context.colors.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }(),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEstimateItemRow(
    JobsCubit cubit,
    Job job,
    int index,
    EstimateItem item,
    bool isClient,
  ) {
    final subtitleParts = <String>[
      item.isPart ? AppStrings.parts : AppStrings.works,
      if (item.isPart && item.article.isNotEmpty) item.article,
      if (item.isPart && item.qty > 1) '${item.qty} шт.',
      if (!item.isPart && item.hours > 0) '${item.hours} ${AppStrings.hours}',
      if (item.clientOwn) AppStrings.clientOwnPart,
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration:
                          item.ok == false ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitleParts.join(' · '),
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.clientOwn ? '0 сом' : item.lineTotal.money,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                if (isClient &&
                    (job.status == JobStatus.waitingApproval ||
                        item.ok == null))
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _decisionChip(
                        label: AppStrings.yes,
                        selected: item.ok == true,
                        color: Colors.green,
                        onTap: () => cubit.decideEstimateItem(job, index, true),
                      ),
                      const SizedBox(width: 6),
                      _decisionChip(
                        label: AppStrings.no,
                        selected: item.ok == false,
                        color: Colors.red,
                        onTap: () =>
                            cubit.decideEstimateItem(job, index, false),
                      ),
                    ],
                  )
                else
                  Text(
                    switch (item.ok) {
                      true => AppStrings.yes,
                      false => AppStrings.no,
                      null => AppStrings.pendingApproval,
                    },
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: switch (item.ok) {
                        true => Colors.green,
                        false => Colors.red,
                        null => Colors.orange,
                      },
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _decisionChip({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : color,
          ),
        ),
      ),
    );
  }

  Widget _buildReviewCard(JobsCubit cubit, Job job, bool isClient) {
    if (job.rating > 0) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.yourReview,
                style: context.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    Icon(
                      i <= job.rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 24,
                    ),
                ],
              ),
              if (job.reviewTags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final t in job.reviewTags) Chip(label: Text(t)),
                  ],
                ),
              ],
              if (job.reviewText.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(job.reviewText),
              ],
            ],
          ),
        ),
      );
    }
    if (!isClient) return const SizedBox.shrink();
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.leaveReview,
              style: context.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    onPressed: () => setState(() => _reviewRating = i),
                    icon: Icon(
                      i <= _reviewRating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 30,
                    ),
                  ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final tag in AppStrings.reviewTags)
                  FilterChip(
                    label: Text(tag),
                    selected: _reviewTags.contains(tag),
                    onSelected: (on) => setState(() =>
                        on ? _reviewTags.add(tag) : _reviewTags.remove(tag)),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _reviewText,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: AppStrings.reviewComment,
              ),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () async {
                await cubit.leaveReview(
                  job,
                  rating: _reviewRating,
                  tags: _reviewTags.toList(),
                  text: _reviewText.text,
                );
                if (mounted) context.showSnack(AppStrings.reviewSent);
              },
              child: const Text(AppStrings.send),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<JobsCubit>();
    final matches = cubit.state.where((j) => j.id == widget.jobId);
    if (matches.isEmpty) {
      return const Scaffold(
        body: EmptyStateView(
          icon: Icons.assignment_outlined,
          title: AppStrings.noJobs,
        ),
      );
    }
    final job = matches.first;
    final isClient = widget.user.role == UserRole.client;
    final canEditEstimate = !isClient &&
        (job.status == JobStatus.inDiagnostics ||
            job.status == JobStatus.waitingApproval ||
            job.status == JobStatus.inProgress);
    final unread = isClient ? job.unreadForClient : job.unreadForMaster;
    final master = getIt<MasterRepository>().getByName(job.master);

    return Scaffold(
      appBar: BigBar(
        'Заявка ${job.displayNumber}',
        job.status.title,
      ),
      body: Sheet(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _buildTimeline(job),
            const SizedBox(height: 12),
            // Car & Master / Client info card
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.car,
                      style: context.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(job.service),
                    const SizedBox(height: 6),
                    Text(
                      '${job.date.formatted} · ${job.duration} ${AppStrings.minutes}',
                      style: TextStyle(color: context.colors.onSurfaceVariant),
                    ),
                    if (job.comment.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Комментарий: ${job.comment}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                    const Divider(height: 22),
                    Row(
                      children: [
                        UserAvatar(
                          assetPath: isClient ? master?.avatarAsset : null,
                          name: isClient ? job.master : job.clientName,
                          radius: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isClient
                                    ? 'Мастер: ${job.master}'
                                    : '${AppStrings.clientLabel}: ${job.clientName}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                              Text(
                                isClient
                                    ? master != null
                                        ? '★ ${master.ratingAvg} (${master.ratingCount} отз.)'
                                        : ''
                                    : job.clientPhone,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: context.colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          icon: Badge(
                            isLabelVisible: unread > 0,
                            label: Text('$unread'),
                            child: const Icon(Icons.chat_outlined, size: 18),
                          ),
                          label: const Text(AppStrings.chat),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BlocProvider.value(
                                value: cubit,
                                child: ChatScreen(
                                  jobId: job.id,
                                  user: widget.user,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Master status controls
            if (!isClient && job.status.allowed.isNotEmpty) ...[
              const SectionHeader('Смена статуса'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final next in job.status.allowed)
                    if (next != JobStatus.waitingApproval)
                      FilledButton.tonalIcon(
                        icon: Icon(next.icon, size: 18, color: next.color),
                        label: Text(next.title),
                        onPressed: () {
                          if (next == JobStatus.completed) {
                            _completeWithPayment(cubit, job);
                          } else if (next == JobStatus.cancelled) {
                            _cancelJob(cubit, job, isClient: false);
                          } else {
                            cubit.transitionStatus(job, next);
                          }
                        },
                      ),
                ],
              ),
            ],

            if (widget.user.role == UserRole.admin &&
                (job.status == JobStatus.booked ||
                    job.status == JobStatus.confirmed))
              OutlinedButton.icon(
                onPressed: () => _reschedule(cubit, job),
                icon: const Icon(Icons.edit_calendar),
                label: const Text('Перенести или назначить мастера'),
              ),
            // Client cancel / reschedule
            if (isClient && job.status.canCancel) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.schedule, size: 18),
                      label: const Text(AppStrings.reschedule),
                      onPressed: () => _reschedule(cubit, job),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon:
                          const Icon(Icons.close, size: 18, color: Colors.red),
                      label: const Text(AppStrings.cancel,
                          style: TextStyle(color: Colors.red)),
                      onPressed: () => _cancelJob(cubit, job, isClient: true),
                    ),
                  ),
                ],
              ),
            ],

            // Photos
            SectionHeader(
              AppStrings.photoReports,
              trailing: !isClient && job.status.isActive
                  ? TextButton.icon(
                      icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                      label: const Text(AppStrings.addPhoto),
                      onPressed: () => _addPhotoReport(cubit, job),
                    )
                  : null,
            ),
            if (_uploadProgress != null) ...[
              Text(AppStrings.uploading,
                  style: TextStyle(
                      fontSize: 12, color: context.colors.onSurfaceVariant)),
              const SizedBox(height: 4),
              LinearProgressIndicator(value: _uploadProgress),
              const SizedBox(height: 10),
            ],
            if (job.photos.isEmpty)
              Text(
                AppStrings.noPhotosYet,
                style: TextStyle(color: context.colors.onSurfaceVariant),
              )
            else
              SizedBox(
                height: 126,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final p in job.photos)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: GestureDetector(
                          onTap: () => showFullScreenPhoto(
                            context,
                            base64Data: p.base64Data,
                            caption: p.caption,
                          ),
                          child: SizedBox(
                            width: 118,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                LocalOrAssetImage(
                                  base64Data: p.base64Data,
                                  width: 118,
                                  height: 92,
                                  fit: BoxFit.cover,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  p.caption.isEmpty
                                      ? (p.isProblem ? 'Проблема' : 'Фотоотчёт')
                                      : p.caption,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

            // Estimate section
            SectionHeader(
              job.estimateVersion > 0
                  ? '${AppStrings.estimate} (v${job.estimateVersion})'
                  : AppStrings.estimate,
              trailing: job.approved == true
                  ? const Chip(
                      label: Text(AppStrings.approved,
                          style: TextStyle(fontSize: 11)),
                    )
                  : null,
            ),
            if (job.items.isEmpty)
              Text(
                AppStrings.noEstimateYet,
                style: TextStyle(color: context.colors.onSurfaceVariant),
              )
            else ...[
              for (var i = 0; i < job.items.length; i++)
                _buildEstimateItemRow(cubit, job, i, job.items[i], isClient),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.total,
                    style: context.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    job.total.money,
                    style: context.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ],
            if (isClient &&
                job.items.isNotEmpty &&
                (job.status == JobStatus.waitingApproval ||
                    job.hasPendingItems)) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.check_circle_outline),
                label: Text('${AppStrings.approve} (${job.total.money})'),
                onPressed: () async {
                  await cubit.approveEstimate(job);
                  if (context.mounted) context.showSnack(AppStrings.approved);
                },
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => cubit.rejectEstimate(job),
                child: const Text(
                  AppStrings.rejectAll,
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
            if (canEditEstimate) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.build_outlined, size: 18),
                      label: const Text(AppStrings.works),
                      onPressed: () =>
                          _openEstimateEditor(cubit, job, isPart: false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.inventory_2_outlined, size: 18),
                      label: const Text(AppStrings.parts),
                      onPressed: () =>
                          _openEstimateEditor(cubit, job, isPart: true),
                    ),
                  ),
                ],
              ),
              if (job.items.isNotEmpty) ...[
                const SizedBox(height: 8),
                FilledButton.icon(
                  icon: const Icon(Icons.send_outlined, size: 18),
                  label: const Text(AppStrings.sendEstimate),
                  onPressed: () async {
                    await cubit.sendEstimate(job);
                    if (context.mounted) {
                      context.showSnack(AppStrings.estimateSent);
                    }
                  },
                ),
              ],
            ],

            if (job.estimateVersions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'История согласований: ${job.estimateVersions.map((v) => 'v${v.version}: ${v.approvedTotal.money} (${v.at.formattedShort})').join(' · ')}',
                style: TextStyle(
                  fontSize: 12,
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ],

            // Receipt button
            if (job.status == JobStatus.ready ||
                job.status == JobStatus.completed) ...[
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text(AppStrings.receipt),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ReceiptScreen(job: job)),
                ),
              ),
            ],

            // Review
            if (job.status == JobStatus.completed) ...[
              const SizedBox(height: 16),
              _buildReviewCard(cubit, job, isClient),
            ],
          ],
        ),
      ),
    );
  }
}
