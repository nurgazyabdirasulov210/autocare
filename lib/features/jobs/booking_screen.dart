import 'package:flutter/material.dart';

import '../../app/di/injection.dart';
import '../../core/app_strings.dart';
import '../../core/base/result.dart';
import '../../core/enums/service_category.dart';
import '../../core/extensions/extensions.dart';
import '../../core/services/photo_service.dart';
import '../../core/widgets.dart';
import '../garage/domain/car.dart';
import '../garage/domain/car_use_cases.dart';
import '../garage/presentation/car_form_screen.dart';
import '../masters/domain/master.dart';
import '../services/domain/services.dart';
import 'booking_rules.dart';
import 'jobs.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({
    super.key,
    required this.ownerId,
    this.clientName = 'Клиент',
    this.clientPhone = '',
    this.initialServiceTitle,
    this.initialCarId,
    this.rescheduleJob,
  });

  final String ownerId;
  final String clientName;
  final String clientPhone;
  final String? initialServiceTitle;
  final String? initialCarId;
  final Job? rescheduleJob;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  static const _anyMasterId = '__any__';

  int _step = 0;
  bool _loading = true;
  List<Car> _cars = [];
  List<Service> _services = [];
  List<Master> _masters = [];
  ServiceCategory? _categoryFilter;

  Car? _selectedCar;
  final _selectedServices = <Service>{};
  String _selectedMasterId = _anyMasterId;
  DateTime _selectedDay = DateTime.now();
  DateTime? _selectedSlot;
  final _comment = TextEditingController();
  final _problemPhotos = <JobPhoto>[];
  List<Job> _busy = const [];
  int _availabilityRequest = 0;
  bool _checking = false;
  String? _availabilityError;

  Future<void> _refreshAvailability() async {
    final request = ++_availabilityRequest;
    setState(() {
      _checking = true;
      _availabilityError = null;
    });
    try {
      final busy = await getIt<JobRepository>().busyForDay(_selectedDay);
      if (!mounted || request != _availabilityRequest) return;
      setState(() {
        _busy = busy;
        _checking = false;
      });
    } catch (_) {
      if (!mounted || request != _availabilityRequest) return;
      setState(() {
        _checking = false;
        _availabilityError = 'Не удалось загрузить расписание';
      });
    }
  }

  bool get _isReschedule => widget.rescheduleJob != null;

  @override
  void initState() {
    super.initState();
    _selectedDay = _isReschedule ? widget.rescheduleJob!.date : DateTime.now();
    _selectedMasterId = _isReschedule
        ? (widget.rescheduleJob!.masterId.isNotEmpty
            ? widget.rescheduleJob!.masterId
            : _anyMasterId)
        : _anyMasterId;
    if (_isReschedule) _step = 3;
    _load();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final page = await getIt<GetCarsPageUseCase>()(
      (ownerId: widget.ownerId, cursor: null),
    );
    final list = await getIt<GetServicesUseCase>()('');
    final masters = getIt<MasterRepository>().getAll();
    if (!mounted) return;
    setState(() {
      if (page case Ok(:final data)) {
        _cars = data.items;
        if (widget.initialCarId != null) {
          for (final c in _cars) {
            if (c.id == widget.initialCarId) _selectedCar = c;
          }
        }
        _selectedCar ??= _cars.isNotEmpty ? _cars.first : null;
      }
      if (list case Ok(:final data)) {
        _services = data;
        if (widget.initialServiceTitle != null) {
          for (final s in _services) {
            if (s.title == widget.initialServiceTitle) {
              _selectedServices.add(s);
            }
          }
        }
      }
      _masters = masters.where((m) => m.isActive).toList();
      _loading = false;
    });
    await _refreshAvailability();
  }

  int get _duration => _isReschedule
      ? widget.rescheduleJob!.duration
      : _selectedServices.fold(0, (sum, s) => sum + s.durationMin);

  int get _price => _selectedServices.fold(0, (sum, s) => sum + s.priceFrom);

  List<Master> get _eligibleMasters {
    final services = _isReschedule
        ? _services.where(
            (s) => widget.rescheduleJob!.service.split(', ').contains(s.title))
        : _selectedServices;
    final cats = services.map((s) => s.category).toSet();
    return _masters
        .where((m) =>
            m.supportsCategories(cats) &&
            services.every(
                (s) => s.masterIds.isEmpty || s.masterIds.contains(m.id)))
        .toList();
  }

  List<DateTime> get _slots {
    if (_checking || _availabilityError != null) return [];
    final allJobs = _busy;
    final now = DateTime.now();
    final excludeId = widget.rescheduleJob?.id;
    if (_selectedMasterId == _anyMasterId) {
      return getIt<AnyFreeMasterUseCase>().slots(
        _selectedDay,
        _duration,
        _eligibleMasters,
        allJobs,
        now,
        excludeJobId: excludeId,
      );
    }
    if (_eligibleMasters.isEmpty) return [];
    final master = _eligibleMasters.firstWhere(
      (m) => m.id == _selectedMasterId,
      orElse: () => _masters.first,
    );
    if (master.scheduleForDay(_selectedDay) == null) return [];
    return getIt<FreeSlotsUseCase>()(
      _selectedDay,
      _duration,
      master.name,
      allJobs,
      now,
      schedule: master.scheduleForDay(_selectedDay),
      excludeJobId: excludeId,
    );
  }

  Future<void> _addProblemPhoto() async {
    if (_problemPhotos.length >= 3) return;
    final data = await getIt<PhotoService>().pickBase64(maxWidth: 900);
    if (data == null || !mounted) return;
    setState(() {
      _problemPhotos.add(
        JobPhoto(
          id: '${DateTime.now().microsecondsSinceEpoch}',
          base64Data: data,
          caption: 'Фото проблемы',
          at: DateTime.now(),
          isProblem: true,
        ),
      );
    });
  }

  Future<void> _confirm() async {
    final slot = _selectedSlot;
    if (slot == null) return;
    List<Job> allJobs;
    try {
      allJobs = await getIt<JobRepository>().busyForDay(_selectedDay);
    } catch (_) {
      if (mounted) context.showSnack('Не удалось проверить расписание');
      return;
    }
    if (!mounted) return;
    final now = DateTime.now();
    final excludeId = widget.rescheduleJob?.id;

    // Fresh availability check to prevent double booking.
    Master? assignedMaster;
    if (_selectedMasterId == _anyMasterId) {
      assignedMaster = getIt<AnyFreeMasterUseCase>().pickMaster(
        slot: slot,
        duration: _duration,
        masters: _eligibleMasters,
        jobs: allJobs,
        now: now,
        excludeJobId: excludeId,
      );
    } else {
      final candidate = _masters.firstWhere(
        (m) => m.id == _selectedMasterId,
        orElse: () => _masters.first,
      );
      if (candidate.scheduleForDay(slot) == null) return;
      final free = getIt<FreeSlotsUseCase>()(
        slot,
        _duration,
        candidate.name,
        allJobs,
        now,
        schedule: candidate.scheduleForDay(slot),
        excludeJobId: excludeId,
      );
      if (free.contains(slot)) assignedMaster = candidate;
    }

    if (assignedMaster == null) {
      if (!mounted) return;
      context.showSnack(AppStrings.slotTaken);
      setState(() => _selectedSlot = null);
      return;
    }

    if (_isReschedule) {
      final updated = widget.rescheduleJob!.copyWith(
        date: slot,
        master: assignedMaster.name,
        masterId: assignedMaster.id,
      );
      Navigator.pop(context, updated);
      return;
    }

    final id = '${DateTime.now().microsecondsSinceEpoch}';
    final job = Job(
      id: id,
      number: 'AC-${1000 + (DateTime.now().millisecond % 8999)}',
      ownerId: widget.ownerId,
      clientName: widget.clientName,
      clientPhone: widget.clientPhone,
      carId: _selectedCar!.id,
      car: _selectedCar!.displayLabel,
      service: _selectedServices.map((s) => s.title).join(', '),
      date: slot,
      duration: _duration,
      master: assignedMaster.name,
      masterId: assignedMaster.id,
      comment: _comment.text.trim(),
      photos: List.of(_problemPhotos),
      status: JobStatus.booked,
      statusHistory: [
        StatusChange(
          status: JobStatus.booked,
          at: now,
          by: widget.clientName,
        ),
      ],
      messages: [
        Message(
          'system',
          'Создана запись на ${slot.formatted} (мастер ${assignedMaster.name})',
          id: 'sys_$id',
          senderName: 'Система',
          isSystem: true,
          createdAt: now,
        ),
      ],
      unreadForMaster: 1,
    );
    Navigator.pop(context, job);
  }

  bool get _canContinue => switch (_step) {
        0 => _selectedCar != null,
        1 => _selectedServices.isNotEmpty,
        2 => true,
        3 => _selectedSlot != null,
        _ => false,
      };

  Widget _buildStepIndicator() {
    const labels = [
      AppStrings.stepCar,
      AppStrings.stepServices,
      AppStrings.stepMaster,
      AppStrings.stepTime,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: i <= _step
                        ? context.colors.primary
                        : context.colors.outlineVariant,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            GestureDetector(
              onTap: i < _step && !_isReschedule
                  ? () => setState(() => _step = i)
                  : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: i <= _step
                          ? context.colors.primary
                          : context.colors.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: i < _step
                        ? Icon(Icons.check,
                            size: 16, color: context.colors.onPrimary)
                        : Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: i == _step
                                  ? context.colors.onPrimary
                                  : context.colors.onSurfaceVariant,
                            ),
                          ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight:
                          i == _step ? FontWeight.w700 : FontWeight.w500,
                      color: i <= _step
                          ? context.colors.onSurface
                          : context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stepCar() {
    if (_cars.isEmpty) {
      return EmptyStateView(
        icon: Icons.directions_car_outlined,
        title: AppStrings.addCarFirst,
        actionLabel: AppStrings.addCar,
        onAction: () async {
          final added = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => CarFormScreen(ownerId: widget.ownerId),
            ),
          );
          if (added == true) await _load();
        },
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final car in _cars)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(
                color: _selectedCar?.id == car.id
                    ? context.colors.primary
                    : Colors.transparent,
                width: 2,
              ),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: LocalOrAssetImage(
                base64Data: car.photoBase64,
                width: 64,
                height: 44,
                fit: car.photoBase64 == null ? BoxFit.contain : BoxFit.cover,
                borderRadius: BorderRadius.circular(10),
              ),
              title: Text(
                car.fullName,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('${car.plate} · ${car.mileage} ${AppStrings.km}'),
              trailing: _selectedCar?.id == car.id
                  ? Icon(Icons.check_circle, color: context.colors.primary)
                  : const Icon(Icons.radio_button_unchecked),
              onTap: () => setState(() => _selectedCar = car),
            ),
          ),
      ],
    );
  }

  Widget _stepServices() {
    final visible = _categoryFilter == null
        ? _services
        : _services.where((s) => s.category == _categoryFilter).toList();
    return Column(
      children: [
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text(AppStrings.all),
                  selected: _categoryFilter == null,
                  onSelected: (_) => setState(() => _categoryFilter = null),
                ),
              ),
              for (final cat in ServiceCategory.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat.title),
                    selected: _categoryFilter == cat,
                    onSelected: (_) => setState(() => _categoryFilter = cat),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              for (final s in visible)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: _selectedServices.contains(s)
                          ? context.colors.primary
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: CheckboxListTile(
                    value: _selectedServices.contains(s),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    title: Text(
                      s.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${s.category.title} · ${s.durationMin} ${AppStrings.minutes} · ${AppStrings.from} ${s.priceFrom.money}',
                    ),
                    onChanged: (on) => setState(() {
                      if (on == true) {
                        _selectedServices.add(s);
                      } else {
                        _selectedServices.remove(s);
                      }
                      _selectedSlot = null;
                    }),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepMaster() {
    final eligible = _eligibleMasters;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: _selectedMasterId == _anyMasterId
                  ? context.colors.primary
                  : Colors.transparent,
              width: 2,
            ),
          ),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: context.colors.secondaryContainer,
              child: Icon(Icons.auto_awesome,
                  color: context.colors.onSecondaryContainer),
            ),
            title: const Text(
              AppStrings.anyFreeMaster,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(AppStrings.anyFreeDesc),
            trailing: _selectedMasterId == _anyMasterId
                ? Icon(Icons.check_circle, color: context.colors.primary)
                : const Icon(Icons.radio_button_unchecked),
            onTap: () => setState(() {
              _selectedMasterId = _anyMasterId;
              _selectedSlot = null;
            }),
          ),
        ),
        for (final m in eligible)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(
                color: _selectedMasterId == m.id
                    ? context.colors.primary
                    : Colors.transparent,
                width: 2,
              ),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: UserAvatar(
                assetPath: m.avatarAsset,
                name: m.name,
                radius: 24,
              ),
              title: Text(
                m.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  Text(
                    '★ ${m.ratingAvg} (${m.ratingCount}) · опыт ${m.experienceYears} лет',
                  ),
                  const SizedBox(height: 2),
                  Text(
                    m.specializations.map((c) => c.title).join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              trailing: _selectedMasterId == m.id
                  ? Icon(Icons.check_circle, color: context.colors.primary)
                  : const Icon(Icons.radio_button_unchecked),
              onTap: () => setState(() {
                _selectedMasterId = m.id;
                _selectedSlot = null;
              }),
            ),
          ),
      ],
    );
  }

  Widget _stepTime() {
    final slots = _slots;
    final days = [
      for (var i = 0; i < 14; i++)
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day)
            .add(Duration(days: i)),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_isReschedule)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: const Icon(Icons.schedule),
              title: Text(widget.rescheduleJob!.service),
              subtitle: Text(
                '${widget.rescheduleJob!.car}\nБыло: ${widget.rescheduleJob!.date.formatted}',
              ),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.pickDate,
                style: context.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            TextButton.icon(
              icon: const Icon(Icons.calendar_month_outlined, size: 18),
              label: Text(_selectedDay.formattedDay),
              onPressed: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDay.isBefore(now) ? now : _selectedDay,
                  firstDate: now,
                  lastDate: now.add(const Duration(days: 60)),
                );
                if (mounted && picked != null) {
                  setState(() {
                    _selectedDay = picked;
                    _selectedSlot = null;
                  });
                  await _refreshAvailability();
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 68,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final d in days)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      setState(() {
                        _selectedDay = d;
                        _selectedSlot = null;
                      });
                      _refreshAvailability();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 56,
                      decoration: BoxDecoration(
                        color: d.isSameDay(_selectedDay)
                            ? context.colors.primary
                            : context.colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            d.weekdayShort,
                            style: TextStyle(
                              fontSize: 12,
                              color: d.isSameDay(_selectedDay)
                                  ? context.colors.onPrimary
                                      .withValues(alpha: 0.75)
                                  : context.colors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            '${d.day}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: d.isSameDay(_selectedDay)
                                  ? context.colors.onPrimary
                                  : context.colors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SectionHeader(AppStrings.freeSlots),
        if (_checking)
          const Center(child: CircularProgressIndicator())
        else if (_availabilityError != null)
          TextButton(
              onPressed: _refreshAvailability,
              child: Text('$_availabilityError. Повторить'))
        else if (slots.isEmpty)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                AppStrings.noSlots,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.colors.onSurfaceVariant),
              ),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in slots)
                ChoiceChip(
                  label: Text(s.formattedTime),
                  selected: _selectedSlot == s,
                  onSelected: (_) => setState(() => _selectedSlot = s),
                ),
            ],
          ),
        if (!_isReschedule) ...[
          const SizedBox(height: 16),
          TextField(
            controller: _comment,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: AppStrings.comment,
              hintText: AppStrings.commentHint,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.problemPhotos,
                  style: context.textTheme.labelLarge,
                ),
              ),
              if (_problemPhotos.length < 3)
                TextButton.icon(
                  onPressed: _addProblemPhoto,
                  icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                  label: const Text(AppStrings.addPhoto),
                ),
            ],
          ),
          if (_problemPhotos.isNotEmpty)
            SizedBox(
              height: 88,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < _problemPhotos.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Stack(
                        children: [
                          GestureDetector(
                            onTap: () => showFullScreenPhoto(
                              context,
                              base64Data: _problemPhotos[i].base64Data,
                            ),
                            child: LocalOrAssetImage(
                              base64Data: _problemPhotos[i].base64Data,
                              width: 88,
                              height: 88,
                              fit: BoxFit.cover,
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          Positioned(
                            right: 2,
                            top: 2,
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _problemPhotos.removeAt(i)),
                              child: const CircleAvatar(
                                radius: 11,
                                backgroundColor: Colors.black54,
                                child: Icon(Icons.close,
                                    size: 14, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BigBar(
        _isReschedule ? AppStrings.rescheduleTitle : AppStrings.bookingTitle,
        AppStrings.bookingSubtitle,
      ),
      body: Sheet(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  if (!_isReschedule) _buildStepIndicator(),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: KeyedSubtree(
                        key: ValueKey(_step),
                        child: switch (_step) {
                          0 => _stepCar(),
                          1 => _stepServices(),
                          2 => _stepMaster(),
                          _ => _stepTime(),
                        },
                      ),
                    ),
                  ),
                ],
              ),
      ),
      bottomNavigationBar: Container(
        color: context.colors.surface,
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          14 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!_isReschedule && _selectedServices.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_selectedServices.length} усл. · $_duration ${AppStrings.minutes}',
                      style: TextStyle(color: context.colors.onSurfaceVariant),
                    ),
                    Text(
                      '${AppStrings.from} ${_price.money}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                if (_step > 0 && !_isReschedule) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      child: const Text(AppStrings.back),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _canContinue
                        ? () {
                            if (_step < 3) {
                              setState(() => _step++);
                            } else {
                              _confirm();
                            }
                          }
                        : null,
                    child: Text(
                      _step < 3
                          ? AppStrings.next
                          : _isReschedule
                              ? AppStrings.reschedule
                              : AppStrings.book,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
