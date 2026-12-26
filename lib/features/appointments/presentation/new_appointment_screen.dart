
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/scheduling/slot_resolver.dart';
import '../../../core/scheduling/time_slot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency.dart';
import '../../../core/scheduling/message_templates.dart';
import '../../../core/utils/whatsapp_launcher.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/appointment.dart';
import '../../../data/models/appointment_status.dart';
import '../../../data/models/professional.dart';
import '../../../data/repositories/repositories.dart';

class NewAppointmentScreen extends StatefulWidget {
  final Appointment? appointment;

  const NewAppointmentScreen({
    super.key,
    this.appointment,
  });

  bool get isEditing => appointment != null;

  @override
  State<NewAppointmentScreen> createState() =>
      _NewAppointmentScreenState();
}

class _NewAppointmentScreenState extends State<NewAppointmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _slotResolver = const SlotResolver();

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _serviceCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _petNameCtrl = TextEditingController();
  final _partySizeCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  List<String> _petAlerts = [];
  String? _visitType;

  DateTime _date = DateTime.now();
  TimeSlot? _slot;
  Professional? _professional;

  AppUser? _user;
  List<Professional> _professionals = const [];
  List<TimeSlot> _configuredSlots = const [];
  List<Appointment> _appointmentsOnDate = const [];

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _serviceCtrl.dispose();
    _priceCtrl.dispose();
    _petNameCtrl.dispose();
    _partySizeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final existing = widget.appointment;

      final user = await Repositories.user().get();
      final pros = await Repositories.professional().getAll();

      if (existing != null) {
        _nameCtrl.text = existing.clientName;
        _phoneCtrl.text = existing.clientPhone;
        _serviceCtrl.text = existing.serviceName;
        _priceCtrl.text = existing.price > 0
            ? existing.price.toStringAsFixed(0)
            : '';
        _petNameCtrl.text = existing.petName ?? '';
        _partySizeCtrl.text = existing.partySize?.toString() ?? '';
        _notesCtrl.text = existing.notes ?? '';

        _petAlerts = List<String>.from(existing.petAlerts ?? []);
        _visitType = existing.visitType;
        _date = existing.date;
        _slot = existing.slot;
      }

      final appts =
          await Repositories.appointment().getByDate(_date);

      if (!mounted) return;

      setState(() {
        _user = user;
        _professionals = pros.where((p) => p.active).toList();

        _appointmentsOnDate = existing == null
            ? appts
            : appts.where((a) => a.id != existing.id).toList();

        if (existing?.professionalId != null) {
          for (final pro in _professionals) {
            if (pro.id == existing!.professionalId) {
              _professional = pro;
              break;
            }
          }
        }

        _recomputeConfigured();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar: $e')),
      );
    }
  }

  void _recomputeConfigured() {
    final user = _user;

    if (user == null) {
      _configuredSlots = const [];
      return;
    }

    if (_professional == null) {
      _configuredSlots = user.slotsForDay(_date.weekday);
    } else {
      _configuredSlots =
          _slotResolver.effectiveSlotsForProfessional(
        business: user,
        professional: _professional,
        dayOfWeek: _date.weekday,
      );
    }
  }

  List<TimeSlot> _availableSlots() {
    if (_configuredSlots.isEmpty) return [];

    return _slotResolver.availableSlots(
      configuredSlots: _configuredSlots,
      professionalId:
          _professional?.id ?? widget.appointment?.professionalId,
      appointmentsOnDate: _appointmentsOnDate,
    );
  }

  Future<void> _pickDate() async {
    final existing = widget.appointment;

    final todayLimit =
        DateTime.now().subtract(const Duration(days: 1));

    final firstDate = existing != null &&
            existing.date.isBefore(todayLimit)
        ? existing.date
        : todayLimit;

    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: firstDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked == null) return;

    final appts =
        await Repositories.appointment().getByDate(picked);

    if (!mounted) return;

    setState(() {
      _date = picked;
      _slot = null;

      _appointmentsOnDate = existing == null
          ? appts
          : appts.where((a) => a.id != existing.id).toList();

      _recomputeConfigured();
    });
  }

  Future<void> _pickTime() async {
    int selectedHour = _slot?.hour ?? 10;
    int selectedMinute = _slot?.minute ?? 0;

    final picked = await showModalBottomSheet<TimeSlot>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);

        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: SizedBox(
                height: 300,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        20, 18, 20, 8,
                      ),
                      child: Row(
                        children: [
                          Text(
                            'Seleccionar horario',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(sheetContext),
                            child: const Text('Cancelar'),
                          ),
                          const SizedBox(width: 4),
                          TextButton(
                            onPressed: () {
                              Navigator.pop(
                                sheetContext,
                                TimeSlot(
                                  selectedHour,
                                  selectedMinute,
                                ),
                              );
                            },
                            child: const Text(
                              'Aceptar',
                              style: TextStyle(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: CupertinoPicker(
                              scrollController:
                                  FixedExtentScrollController(
                                initialItem: selectedHour,
                              ),
                              itemExtent: 48,
                              magnification: 1.12,
                              useMagnifier: true,
                              selectionOverlay:
                                  CupertinoPickerDefaultSelectionOverlay(
                                background:
                                    AppColors.accent.withValues(
                                  alpha: 0.10,
                                ),
                              ),
                              onSelectedItemChanged: (value) {
                                setModalState(() {
                                  selectedHour = value;
                                });
                              },
                              children: List.generate(
                                24,
                                (index) => Center(
                                  child: Text(
                                    index.toString().padLeft(2, '0'),
                                    style:
                                        theme.textTheme.headlineSmall,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Text(
                            ':',
                            style: theme.textTheme.headlineMedium,
                          ),
                          Expanded(
                            child: CupertinoPicker(
                              scrollController:
                                  FixedExtentScrollController(
                                initialItem: selectedMinute,
                              ),
                              itemExtent: 48,
                              magnification: 1.12,
                              useMagnifier: true,
                              selectionOverlay:
                                  CupertinoPickerDefaultSelectionOverlay(
                                background:
                                    AppColors.accent.withValues(
                                  alpha: 0.10,
                                ),
                              ),
                              onSelectedItemChanged: (value) {
                                setModalState(() {
                                  selectedMinute = value;
                                });
                              },
                              children: List.generate(
                                60,
                                (index) => Center(
                                  child: Text(
                                    index.toString().padLeft(2, '0'),
                                    style:
                                        theme.textTheme.headlineSmall,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'HORA                 MINUTOS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (picked == null) return;

    final free = _slotResolver.isFree(
      slot: picked,
      professionalId:
          _professional?.id ?? widget.appointment?.professionalId,
      appointmentsOnDate: _appointmentsOnDate,
    );

    if (!free) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ese horario ya está ocupado'),
        ),
      );
      return;
    }

    setState(() => _slot = picked);
  }

  Future<void> _save() async {
    if (_saving) return;

    final existing = widget.appointment;

    // Las mismas validaciones se aplican al crear y al editar.
    if (!_formKey.currentState!.validate()) return;

    if (_slot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Elegí un horario')),
      );
      return;
    }

    final dateOnly = DateTime(_date.year, _date.month, _date.day);

    final originalDate = existing == null
        ? null
        : DateTime(
            existing.date.year,
            existing.date.month,
            existing.date.day,
          );

    final dateChanged =
        existing == null || originalDate != dateOnly;

    final slotChanged =
        existing == null || existing.slot != _slot;

    final professionalChanged = existing != null &&
        (_professional?.id ?? existing.professionalId) !=
            existing.professionalId;

    if ((dateChanged || slotChanged || professionalChanged) &&
        _configuredSlots.isNotEmpty &&
        !_configuredSlots.contains(_slot)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ese horario no está en la agenda del profesional',
          ),
        ),
      );
      return;
    }

    final free = _slotResolver.isFree(
      slot: _slot!,
      professionalId:
          _professional?.id ?? existing?.professionalId,
      appointmentsOnDate: _appointmentsOnDate,
    );

    if (!free) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ese horario ya está ocupado'),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final now = DateTime.now();
      final vocab = _user?.rubro.vocab;

      final notesText = _notesCtrl.text.trim();
      final petNameText = _petNameCtrl.text.trim();
      final partySizeText = _partySizeCtrl.text.trim();

      final appointment = Appointment(
        id: existing?.id ?? '',
        ownerUid: existing?.ownerUid ?? _user?.uid ?? 'local',
        professionalId:
            _professional?.id ?? existing?.professionalId,
        clientName: _nameCtrl.text.trim(),
        clientPhone: _phoneCtrl.text.trim(),
        serviceName: _serviceCtrl.text.trim(),
        price: Currency.parse(_priceCtrl.text) ?? 0,
        date: dateOnly,
        slot: _slot!,
        status: existing?.status ?? AppointmentStatus.confirmed,
        createdAt: existing?.createdAt ?? now,
        expireAt: dateOnly.add(const Duration(days: 1)),
        notes: vocab?.showNotes == true
            ? (notesText.isEmpty ? null : notesText)
            : existing?.notes,
        petName: vocab?.showPetInfo == true
            ? (petNameText.isEmpty ? null : petNameText)
            : existing?.petName,
        petAlerts: vocab?.showPetInfo == true
            ? (_petAlerts.isEmpty
                ? null
                : List<String>.from(_petAlerts))
            : existing?.petAlerts,
        visitType: vocab?.showVisitType == true
            ? _visitType
            : existing?.visitType,
        partySize: vocab?.showPartySize == true
            ? (partySizeText.isEmpty
                ? null
                : int.tryParse(partySizeText))
            : existing?.partySize,
      );

      await Repositories.appointment().upsert(appointment);

      if (!mounted) return;

      final shouldNotify = existing != null &&
          existing.status == AppointmentStatus.confirmed &&
          (dateChanged || slotChanged) &&
          appointment.clientPhone.trim().isNotEmpty;

      if (shouldNotify) {
        final dateFormatted = _fmtDate(dateOnly);

        final message = MessageTemplates.forRescheduled(
          clientName: appointment.clientName,
          businessName: _user?.businessName ?? 'nuestro negocio',
          dateFormatted: dateFormatted,
          timeFormatted: appointment.slot.formatted,
          serviceName: appointment.serviceName,
        );

        final send = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Reserva reprogramada'),
            content: const Text(
              '¿Querés avisarle al cliente por WhatsApp '
              'sobre la nueva fecha y horario?',
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, false),
                child: const Text('Ahora no'),
              ),
              ElevatedButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, true),
                child: const Text('Enviar WhatsApp'),
              ),
            ],
          ),
        );

        if (!mounted) return;

        if (send == true) {
          final opened = await WhatsAppLauncher.open(
            phone: appointment.clientPhone,
            message: message,
          );

          if (!mounted) return;

          if (!opened) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'No se pudo abrir WhatsApp. '
                  'Verificá el número del cliente.',
                ),
              ),
            );
          }
        }
      }

      if (!mounted) return;

      context.pop();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/'
      '${d.year}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor =
        isDark ? AppColors.grayDark : AppColors.grayLight;

    final vocab = _user?.rubro.vocab;

    final title = widget.isEditing
        ? 'Editar agendamiento'
        : (vocab?.agendamientoAction ?? 'Nuevo agendamiento');

    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          title: Text(title),
        ),
        body: const Center(
          child: SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final hasProfessionals = _professionals.isNotEmpty;
    final hasConfiguredSlots = _configuredSlots.isNotEmpty;
    final available = _availableSlots();

    final slotDropdownKey = ValueKey(
      '${_professional?.id ?? "none"}|'
      '${_date.toIso8601String()}|'
      '${_configuredSlots.length}|${available.length}',
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(title),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                children: [
                  _IntroCard(
                    title: title,
                    subtitle: widget.isEditing
                        ? 'Modificá los datos del agendamiento.'
                        : 'Completá los datos para registrar el turno.',
                  ),

                  const SizedBox(height: 26),

                  _SectionLabel(
                    vocab?.cliente.toUpperCase() ?? 'CLIENTE',
                    icon: Icons.person_outline_rounded,
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'Nombre y apellido',
                      prefixIcon:
                          Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) {
                      return (v == null || v.trim().isEmpty)
                          ? 'Requerido'
                          : null;
                    },
                  ),

                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: 'WhatsApp',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),

                  const SizedBox(height: 26),

                  if (vocab?.showVisitType == true) ...[
                    const _SectionLabel(
                      'TIPO DE AGENDAMIENTO',
                      icon: Icons.category_outlined,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _visitType,
                      decoration: const InputDecoration(
                        hintText: 'Elegir',
                        prefixIcon:
                            Icon(Icons.category_outlined),
                      ),
                      items: (vocab?.visitTypeOptions ?? const [])
                          .map(
                            (v) => DropdownMenuItem(
                              value: v,
                              child: Text(v),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        setState(() => _visitType = v);
                      },
                      validator: (v) {
                        return v == null ? 'Requerido' : null;
                      },
                    ),
                    const SizedBox(height: 26),
                  ],

                  _SectionLabel(
                    vocab?.serviceLabel.toUpperCase() ?? 'SERVICIO',
                    icon: Icons.work_outline_rounded,
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _serviceCtrl,
                    textCapitalization:
                        TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: vocab?.serviceHint ?? 'Ej: Detalle',
                      prefixIcon: const Icon(
                        Icons.design_services_outlined,
                      ),
                    ),
                    validator: (v) {
                      if (vocab?.serviceRequired == true &&
                          (v == null || v.trim().isEmpty)) {
                        return 'Requerido';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 26),

                  const _SectionLabel(
                    'PRECIO',
                    icon: Icons.payments_outlined,
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Precio (Gs.)',
                      prefixIcon:
                          Icon(Icons.attach_money_rounded),
                    ),
                  ),

                  const SizedBox(height: 26),

                  if (vocab?.showPetInfo == true) ...[
                    const _SectionLabel(
                      'MASCOTA',
                      icon: Icons.pets_outlined,
                    ),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _petNameCtrl,
                      textCapitalization:
                          TextCapitalization.words,
                      decoration: const InputDecoration(
                        hintText:
                            'Nombre de la mascota (opcional)',
                        prefixIcon: Icon(Icons.pets_outlined),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'Alertas rápidas (opcional)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          (vocab?.petAlertOptions ?? const [])
                              .map(
                                (alert) => _AlertChip(
                                  label: alert,
                                  selected:
                                      _petAlerts.contains(alert),
                                  onTap: () {
                                    setState(() {
                                      if (_petAlerts
                                          .contains(alert)) {
                                        _petAlerts.remove(alert);
                                      } else {
                                        _petAlerts.add(alert);
                                      }
                                    });
                                  },
                                ),
                              )
                              .toList(),
                    ),

                    const SizedBox(height: 26),
                  ],

                  if (vocab?.showPartySize == true) ...[
                    const _SectionLabel(
                      'COMENSALES',
                      icon: Icons.groups_outlined,
                    ),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _partySizeCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText:
                            'Cantidad de personas (opcional)',
                        prefixIcon: Icon(Icons.group_outlined),
                      ),
                    ),

                    const SizedBox(height: 26),
                  ],

                  if (vocab?.showNotes == true) ...[
                    _SectionLabel(
                      vocab?.notesLabel.toUpperCase() ?? 'NOTAS',
                      icon: Icons.notes_rounded,
                    ),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _notesCtrl,
                      maxLines: 3,
                      minLines: 2,
                      textCapitalization:
                          TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: vocab?.notesHint ??
                            'Información adicional',
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(bottom: 40),
                          child: Icon(
                            Icons.warning_amber_outlined,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 26),
                  ],

                  if (hasProfessionals) ...[
                    _SectionLabel(
                      vocab?.profesional.toUpperCase() ??
                          'PROFESIONAL',
                      icon: Icons.badge_outlined,
                    ),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<Professional>(
                      initialValue: _professional,
                      decoration: const InputDecoration(
                        hintText: 'Elegir',
                        prefixIcon:
                            Icon(Icons.badge_outlined),
                      ),
                      items: _professionals
                          .map(
                            (p) => DropdownMenuItem(
                              value: p,
                              child: Text(p.name),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        setState(() {
                          _professional = v;
                          _recomputeConfigured();

                          if (_slot != null &&
                              _configuredSlots.isNotEmpty) {
                            final avail = _availableSlots();

                            if (!avail.contains(_slot)) {
                              _slot = null;
                            }
                          }
                        });
                      },
                      validator: (v) {
                        return v == null ? 'Requerido' : null;
                      },
                    ),

                    const SizedBox(height: 26),
                  ],

                  const _SectionLabel(
                    'FECHA',
                    icon: Icons.calendar_today_outlined,
                  ),
                  const SizedBox(height: 12),

                  _PickerTile(
                    icon: Icons.calendar_month_outlined,
                    text: _fmtDate(_date),
                    onTap: _pickDate,
                    borderColor: borderColor,
                  ),

                  const SizedBox(height: 26),

                  const _SectionLabel(
                    'HORARIO',
                    icon: Icons.access_time_rounded,
                  ),
                  const SizedBox(height: 12),

                  if (hasConfiguredSlots)
                    if (available.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius:
                              BorderRadius.circular(16),
                          border:
                              Border.all(color: borderColor),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.event_busy_outlined,
                              color: theme.colorScheme
                                  .onSurfaceVariant,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No hay horarios disponibles para esta fecha.',
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      _SlotDropdown(
                        key: slotDropdownKey,
                        slots: available,
                        value: _slot,
                        onChanged: (s) {
                          if (s == null) return;
                          if (!available.contains(s)) return;
                          setState(() => _slot = s);
                        },
                      )
                  else
                    _PickerTile(
                      icon: Icons.access_time_rounded,
                      text: _slot?.formatted ?? 'Elegir horario',
                      onTap: _pickTime,
                      borderColor: borderColor,
                    ),

                  const SizedBox(height: 36),

                  SizedBox(
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.white,
                        disabledBackgroundColor:
                            AppColors.accent.withValues(alpha: 0.45),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(16),
                        ),
                      ),
                      child: _saving
                          ? const SizedBox(
                              height: 21,
                              width: 21,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.check_rounded,
                                  size: 20,
                                ),
                                const SizedBox(width: 9),
                                Text(
                                  widget.isEditing
                                      ? 'Guardar cambios'
                                      : 'Guardar agendamiento',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  Center(
                    child: Text(
                      'Los campos se guardarán en tu agenda.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color:
                            theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// COMPONENTES VISUALES
// ─────────────────────────────────────────────

class _IntroCard extends StatelessWidget {
  final String title;
  final String subtitle;

  const _IntroCard({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.accentSoft(
          Theme.of(context).brightness == Brightness.dark,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.event_available_rounded,
              color: AppColors.accent,
              size: 23,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.4,
                    color:
                        theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final IconData icon;

  const _SectionLabel(
    this.text, {
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 17,
          color: AppColors.accent,
        ),
        const SizedBox(width: 9),
        Text(
          text,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color:
                    Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final Color borderColor;

  const _PickerTile({
    required this.icon,
    required this.text,
    required this.onTap,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 16,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: AppColors.accent,
                size: 20,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlotDropdown extends StatelessWidget {
  final List<TimeSlot> slots;
  final TimeSlot? value;
  final ValueChanged<TimeSlot?> onChanged;

  const _SlotDropdown({
    super.key,
    required this.slots,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final safeValue =
        (value != null && slots.contains(value)) ? value : null;

    return DropdownButtonFormField<TimeSlot>(
      initialValue: safeValue,
      decoration: const InputDecoration(
        hintText: 'Elegir horario',
        prefixIcon: Icon(Icons.access_time_rounded),
      ),
      items: slots
          .map(
            (s) => DropdownMenuItem(
              value: s,
              child: Text(s.formatted),
            ),
          )
          .toList(),
      onChanged: onChanged,
      validator: (v) => v == null ? 'Requerido' : null,
    );
  }
}

class _AlertChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _AlertChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: selected
          ? AppColors.accent.withValues(alpha: 0.12)
          : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? AppColors.accent.withValues(alpha: 0.55)
                  : theme.dividerColor,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontSize: 12,
                  fontWeight:
                      selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.accent
                      : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
