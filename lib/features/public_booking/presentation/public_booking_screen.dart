import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/scheduling/slot_resolver.dart';
import '../../../core/scheduling/time_slot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/appointment.dart';
import '../../../data/models/professional.dart';
import '../../../data/repositories/public_repository.dart';
import 'public_booking_widgets.dart';

class PublicBookingScreen extends StatefulWidget {
  final String ownerUid;
  const PublicBookingScreen({super.key, required this.ownerUid});

  @override
  State<PublicBookingScreen> createState() => _PublicBookingScreenState();
}

class _PublicBookingScreenState extends State<PublicBookingScreen> {
  final _repo = PublicRepository();
  final _slotResolver = const SlotResolver();

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _serviceCtrl = TextEditingController();
  final _petNameCtrl = TextEditingController();
  final _partySizeCtrl = TextEditingController();

  String? _visitType;

  AppUser? _business;
  List<Professional> _professionals = [];
  List<Appointment> _allAppointments = [];
  Professional? _selectedProfessional;
  bool _sinPreferencia = false;
  late DateTime _selectedDate;
  TimeSlot? _selectedSlot;
  bool _loading = true;
  bool _submitting = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _loadAll();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _serviceCtrl.dispose();
    _petNameCtrl.dispose();
    _partySizeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final business = await _repo.getBusiness(widget.ownerUid);
      if (business == null) {
        setState(() {
          _loadError = 'Este link ya no está disponible.';
          _loading = false;
        });
        return;
      }
      final pros = await _repo.getActiveProfessionals(widget.ownerUid);
      final appts = await _repo.getAllAppointments(widget.ownerUid);
      setState(() {
        _business = business;
        _professionals = pros;
        _allAppointments = appts;
        if (pros.isEmpty) {
          _selectedProfessional = null;
          _sinPreferencia = true;
        } else if (pros.length == 1) {
          _selectedProfessional = pros.first;
          _sinPreferencia = false;
        } else {
          _selectedProfessional = null;
          _sinPreferencia = true;
        }
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loadError = 'No se pudo cargar el negocio. Revisá tu conexión.';
        _loading = false;
      });
    }
  }

  List<Appointment> _appointmentsOn(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return _allAppointments.where((a) => a.dateOnly == d).toList();
  }

  bool _dayHasAnySlots(DateTime d) {
    final business = _business;
    if (business == null) return false;
    if (_professionals.isEmpty) {
      return business.slotsForDay(d.weekday).isNotEmpty;
    }
    for (final pro in _professionals) {
      final eff = _slotResolver.effectiveSlotsForProfessional(
        business: business,
        professional: pro,
        dayOfWeek: d.weekday,
      );
      if (eff.isNotEmpty) return true;
    }
    return false;
  }

  bool get _anyScheduleConfigured {
    final business = _business;
    if (business == null) return false;
    if (business.weeklySchedule.values.any((s) => s.isNotEmpty)) return true;
    for (final pro in _professionals) {
      final map = pro.weeklySchedule;
      if (map == null) continue;
      if (map.values.any((s) => s.isNotEmpty)) return true;
    }
    return false;
  }

  List<TimeSlot> _availableSlotsFor(DateTime date) {
    final business = _business;
    if (business == null) return const [];
    final onDate = _appointmentsOn(date);
    final day = date.weekday;

    if (_professionals.isEmpty) {
      final configured = business.slotsForDay(day);
      if (configured.isEmpty) return const [];
      return _slotResolver.availableSlots(
        configuredSlots: configured,
        professionalId: null,
        appointmentsOnDate: onDate,
      );
    }

    if (_sinPreferencia || _selectedProfessional == null) {
      return _slotResolver.availableSlotsForAnyProfessional(
        business: business,
        professionals: _professionals,
        dayOfWeek: day,
        appointmentsOnDate: onDate,
      );
    }

    final pro = _selectedProfessional!;
    final effective = _slotResolver.effectiveSlotsForProfessional(
      business: business,
      professional: pro,
      dayOfWeek: day,
    );
    if (effective.isEmpty) return const [];
    return _slotResolver.availableSlots(
      configuredSlots: effective,
      professionalId: pro.id,
      appointmentsOnDate: onDate,
    );
  }

  Future<String?> _pickProfessionalForSlot(
      DateTime date, TimeSlot slot) async {
    final business = _business;
    if (business == null) return null;
    final onDate = _appointmentsOn(date);
    for (final pro in _professionals) {
      final eff = _slotResolver.effectiveSlotsForProfessional(
        business: business,
        professional: pro,
        dayOfWeek: date.weekday,
      );
      if (!eff.contains(slot)) continue;
      final busy = onDate.any((a) =>
          a.status.blocksSlot &&
          a.professionalId == pro.id &&
          a.slot == slot);
      if (!busy) return pro.id;
    }
    return null;
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final business = _business;
    if (business == null) return;
    final vocab = business.rubro.vocab;

    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final service = _serviceCtrl.text.trim();

    if (name.length < 2) {
      _snack('Poné tu nombre');
      return;
    }
    if (phone.replaceAll(RegExp(r'[^\d]'), '').length < 8) {
      _snack('Poné un WhatsApp válido');
      return;
    }
    if (vocab.serviceRequired && service.isEmpty) {
      _snack('Completá ${vocab.serviceLabel.toLowerCase()}');
      return;
    }
    if (vocab.showVisitType && (_visitType == null || _visitType!.isEmpty)) {
      _snack('Elegí el tipo de agendamiento');
      return;
    }
    if (_selectedSlot == null) {
      _snack('Elegí un horario');
      return;
    }

    String? professionalId;
    if (_professionals.length == 1) {
      professionalId = _professionals.first.id;
    } else if (_professionals.length > 1 && !_sinPreferencia) {
      professionalId = _selectedProfessional?.id;
    } else if (_professionals.length > 1 && _sinPreferencia) {
      final picked =
          await _pickProfessionalForSlot(_selectedDate, _selectedSlot!);
      if (picked == null) {
        _snack('No hay disponibilidad para ese horario. Probá otro.');
        return;
      }
      professionalId = picked;
    }

    final partySizeText = _partySizeCtrl.text.trim();
    final partySize =
        partySizeText.isEmpty ? null : int.tryParse(partySizeText);
    final petNameText = _petNameCtrl.text.trim();

    setState(() => _submitting = true);
    try {
      final created = await _repo.createPendingAppointment(
        ownerUid: widget.ownerUid,
        professionalId: professionalId,
        clientName: name,
        clientPhone: phone,
        date: _selectedDate,
        slot: _selectedSlot,
        serviceName: service,
        petName: petNameText.isEmpty ? null : petNameText,
        visitType: _visitType,
        partySize: partySize,
      );
      if (!mounted) return;
      context.pushReplacement(
        '/b/${widget.ownerUid}/success',
        extra: created,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _snack('No se pudo reservar. Intentá de nuevo.');
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openWhatsapp(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (clean.isEmpty) return;
    final uri = Uri.parse('https://wa.me/$clean');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  String _dayShort(DateTime d) {
    const dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    return dias[d.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final business = _business;
    final vocab = business?.rubro.vocab;

    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(
                child: SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : _loadError != null
                ? BookingErrorState(message: _loadError!)
                : business == null
                    ? const BookingErrorState(message: 'Link no disponible.')
                    : Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: RefreshIndicator(
                            onRefresh: _loadAll,
                            color: AppColors.blue,
                            child: ListView(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 20, 20, 32),
                              children: [
                                BusinessHeader(
                                  business: business,
                                  onWhatsapp: business.whatsapp.isEmpty
                                      ? null
                                      : () => _openWhatsapp(business.whatsapp),
                                ),
                                const SizedBox(height: 24),
                                if (!_anyScheduleConfigured)
                                  NoScheduleCard(
                                    onWhatsapp: business.whatsapp.isEmpty
                                        ? null
                                        : () => _openWhatsapp(
                                            business.whatsapp),
                                  )
                                else ...[
                                  // Profesional
                                  if (_professionals.length > 1) ...[
                                    SectionLabel(
                                      '¿Con quién querés atenderte?',
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        for (final p in _professionals)
                                          SelectionChip(
                                            label: p.name,
                                            selected: !_sinPreferencia &&
                                                _selectedProfessional?.id ==
                                                    p.id,
                                            onTap: () => setState(() {
                                              _selectedProfessional = p;
                                              _sinPreferencia = false;
                                              _selectedSlot = null;
                                            }),
                                          ),
                                        SelectionChip(
                                          label: 'Sin preferencia',
                                          selected: _sinPreferencia,
                                          onTap: () => setState(() {
                                            _selectedProfessional = null;
                                            _sinPreferencia = true;
                                            _selectedSlot = null;
                                          }),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 24),
                                  ] else if (_professionals.length == 1) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color:
                                              Theme.of(context).dividerColor,
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.person_outline_rounded,
                                            color: AppColors.gray,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Te atiende ${_professionals.first.name}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                  ],

                                  // Tipo de visita (Comercio)
                                  if (vocab?.showVisitType == true) ...[
                                    const SectionLabel(
                                        'Tipo de agendamiento'),
                                    const SizedBox(height: 10),
                                    DropdownButtonFormField<String>(
                                      initialValue: _visitType,
                                      decoration: const InputDecoration(
                                        hintText: 'Elegir',
                                        prefixIcon:
                                            Icon(Icons.category_outlined),
                                      ),
                                      items: (vocab?.visitTypeOptions ??
                                              const [])
                                          .map((v) => DropdownMenuItem(
                                                value: v,
                                                child: Text(v),
                                              ))
                                          .toList(),
                                      onChanged: (v) =>
                                          setState(() => _visitType = v),
                                    ),
                                    const SizedBox(height: 24),
                                  ],

                                  // Servicio / Motivo / Ocasión
                                  SectionLabel(
                                    vocab?.serviceLabel ?? 'Servicio',
                                  ),
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    controller: _serviceCtrl,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    decoration: InputDecoration(
                                      hintText:
                                          vocab?.serviceHint ?? 'Ej: Detalle',
                                      prefixIcon: const Icon(
                                          Icons.design_services_outlined),
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // Mascota (Veterinaria)
                                  if (vocab?.showPetInfo == true) ...[
                                    const SectionLabel('Mascota'),
                                    const SizedBox(height: 10),
                                    TextFormField(
                                      controller: _petNameCtrl,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      decoration: const InputDecoration(
                                        hintText: 'Nombre de la mascota',
                                        prefixIcon: Icon(Icons.pets_outlined),
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                  ],

                                  // Comensales (Gastronomía)
                                  if (vocab?.showPartySize == true) ...[
                                    const SectionLabel('Comensales'),
                                    const SizedBox(height: 10),
                                    TextFormField(
                                      controller: _partySizeCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        hintText: 'Cantidad de personas',
                                        prefixIcon:
                                            Icon(Icons.group_outlined),
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                  ],

                                  // Fecha
                                  const SectionLabel('¿Qué día?'),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    height: 76,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: 14,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(width: 8),
                                      itemBuilder: (_, i) {
                                        final d = DateTime.now()
                                            .add(Duration(days: i));
                                        final dOnly = DateTime(
                                          d.year,
                                          d.month,
                                          d.day,
                                        );
                                        final selected =
                                            dOnly == _selectedDate;
                                        final hasSlots = _dayHasAnySlots(dOnly);
                                        return DayChip(
                                          day: _dayShort(dOnly),
                                          number: dOnly.day,
                                          selected: selected,
                                          disabled: !hasSlots,
                                          onTap: () => setState(() {
                                            _selectedDate = dOnly;
                                            _selectedSlot = null;
                                          }),
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // Horario
                                  const SectionLabel('¿A qué hora?'),
                                  const SizedBox(height: 10),
                                  SlotsGrid(
                                    available:
                                        _availableSlotsFor(_selectedDate),
                                    selected: _selectedSlot,
                                    onSelect: (s) =>
                                        setState(() => _selectedSlot = s),
                                  ),
                                  const SizedBox(height: 24),

                                  // Datos del cliente
                                  const SectionLabel('Tus datos'),
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    controller: _nameCtrl,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    decoration: const InputDecoration(
                                      hintText: 'Nombre y apellido',
                                      prefixIcon:
                                          Icon(Icons.person_outline_rounded),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    controller: _phoneCtrl,
                                    keyboardType: TextInputType.phone,
                                    decoration: const InputDecoration(
                                      hintText: 'Tu WhatsApp',
                                      prefixIcon: Icon(Icons.phone_outlined),
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  ElevatedButton(
                                    onPressed: _submitting ? null : _submit,
                                    child: _submitting
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.white,
                                            ),
                                          )
                                        : const Text('Confirmar reserva'),
                                  ),
                                ],
                                const SizedBox(height: 32),
                                Center(
                                  child: Text(
                                    'DESARROLLADO POR JPLABS',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          fontSize: 9.5,
                                          letterSpacing: 1.0,
                                          fontWeight: FontWeight.w600,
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