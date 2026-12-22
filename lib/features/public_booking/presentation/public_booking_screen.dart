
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

  const PublicBookingScreen({
    super.key,
    required this.ownerUid,
  });

  @override
  State<PublicBookingScreen> createState() => _PublicBookingScreenState();
}

class _PublicBookingScreenState extends State<PublicBookingScreen> {
  static const Color _accent = Color(0xFF526B85);
  static const Color _pageLight = Color(0xFFF5F6F8);
  static const Color _pageDark = Color(0xFF101215);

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

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _background => _isDark ? _pageDark : _pageLight;

  Color get _surface => _isDark
      ? const Color(0xFF191D22)
      : Colors.white;

  Color get _surfaceElevated => _isDark
      ? const Color(0xFF222830)
      : const Color(0xFFF9FAFB);

  Color get _border => _isDark
      ? Colors.white.withValues(alpha: 0.08)
      : const Color(0xFFE8EBEF);

  Color get _primaryText => _isDark
      ? const Color(0xFFF1F3F5)
      : const Color(0xFF20252B);

  Color get _secondaryText => _isDark
      ? const Color(0xFF9BA4AE)
      : const Color(0xFF7D8792);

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

    if (business.weeklySchedule.values.any((s) => s.isNotEmpty)) {
      return true;
    }

    for (final pro in _professionals) {
      final map = pro.weeklySchedule;
      if (map == null) continue;

      if (map.values.any((s) => s.isNotEmpty)) {
        return true;
      }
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
    DateTime date,
    TimeSlot slot,
  ) async {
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

      final busy = onDate.any(
        (a) =>
            a.status.blocksSlot &&
            a.professionalId == pro.id &&
            a.slot == slot,
      );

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

    if (vocab.showVisitType &&
        (_visitType == null || _visitType!.isEmpty)) {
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
      final picked = await _pickProfessionalForSlot(
        _selectedDate,
        _selectedSlot!,
      );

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  Future<void> _openWhatsapp(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (clean.isEmpty) return;

    final uri = Uri.parse('https://wa.me/$clean');

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (_) {}
  }

  String _dayShort(DateTime d) {
    const dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    return dias[d.weekday - 1];
  }

  Widget _sectionTitle(
    String title, {
    String? subtitle,
    IconData? icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                color: _accent,
                size: 18,
              ),
            ),
            const SizedBox(width: 11),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: _primaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: _secondaryText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: _border),
      ),
      child: child,
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 19),
      filled: true,
      fillColor: _surfaceElevated,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 16,
      ),
      hintStyle: TextStyle(
        color: _secondaryText,
        fontSize: 13,
      ),
      prefixIconColor: _secondaryText,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: _accent,
          width: 1.4,
        ),
      ),
    );
  }

  Widget _buildProfessionalSection() {
    if (_professionals.length > 1) {
      return _sectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(
              '¿Con quién querés atenderte?',
              subtitle: 'Elegí un profesional o dejá que asignemos uno.',
              icon: Icons.people_outline_rounded,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 9,
              children: [
                for (final p in _professionals)
                  SelectionChip(
                    label: p.name,
                    selected: !_sinPreferencia &&
                        _selectedProfessional?.id == p.id,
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
          ],
        ),
      );
    }

    if (_professionals.length == 1) {
      return _sectionCard(
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                color: _accent,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tu profesional',
                    style: TextStyle(
                      color: _secondaryText,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _professionals.first.name,
                    style: TextStyle(
                      color: _primaryText,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF6D9B83),
              size: 21,
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildVisitType(dynamic vocab) {
    if (vocab?.showVisitType != true) {
      return const SizedBox.shrink();
    }

    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Tipo de agendamiento',
            icon: Icons.category_outlined,
          ),
          DropdownButtonFormField<String>(
            initialValue: _visitType,
            isExpanded: true,
            decoration: _inputDecoration(
              hint: 'Elegir una opción',
              icon: Icons.event_available_outlined,
            ),
            items: (vocab?.visitTypeOptions ?? const [])
                .map<DropdownMenuItem<String>>(
                  (v) => DropdownMenuItem<String>(
                    value: v,
                    child: Text(v),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _visitType = v),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceSection(dynamic vocab) {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            vocab?.serviceLabel ?? 'Servicio',
            subtitle: 'Contanos qué necesitás.',
            icon: Icons.design_services_outlined,
          ),
          TextFormField(
            controller: _serviceCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: _inputDecoration(
              hint: vocab?.serviceHint ?? 'Ej: Detalle',
              icon: Icons.edit_note_rounded,
            ),
          ),
          if (vocab?.showPetInfo == true) ...[
            const SizedBox(height: 17),
            _sectionTitle(
              'Datos de tu mascota',
              icon: Icons.pets_outlined,
            ),
            TextFormField(
              controller: _petNameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: _inputDecoration(
                hint: 'Nombre de la mascota',
                icon: Icons.pets_outlined,
              ),
            ),
          ],
          if (vocab?.showPartySize == true) ...[
            const SizedBox(height: 17),
            _sectionTitle(
              'Cantidad de comensales',
              icon: Icons.groups_outlined,
            ),
            TextFormField(
              controller: _partySizeCtrl,
              keyboardType: TextInputType.number,
              decoration: _inputDecoration(
                hint: 'Cantidad de personas',
                icon: Icons.group_outlined,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDateSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            '¿Qué día?',
            subtitle: 'Seleccioná la fecha que te quede mejor.',
            icon: Icons.calendar_month_outlined,
          ),
          SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 14,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final d = DateTime.now().add(Duration(days: i));

                final dOnly = DateTime(
                  d.year,
                  d.month,
                  d.day,
                );

                final selected = dOnly == _selectedDate;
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
        ],
      ),
    );
  }

  Widget _buildSlotsSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            '¿A qué hora?',
            subtitle: 'Los horarios disponibles se actualizan según tu elección.',
            icon: Icons.schedule_rounded,
          ),
          SlotsGrid(
            available: _availableSlotsFor(_selectedDate),
            selected: _selectedSlot,
            onSelect: (s) => setState(() => _selectedSlot = s),
          ),
        ],
      ),
    );
  }

  Widget _buildClientSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Tus datos',
            subtitle: 'Necesitamos estos datos para gestionar tu reserva.',
            icon: Icons.person_outline_rounded,
          ),
          TextFormField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: _inputDecoration(
              hint: 'Nombre y apellido',
              icon: Icons.person_outline_rounded,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: _inputDecoration(
              hint: 'Tu WhatsApp',
              icon: Icons.phone_outlined,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 14,
                color: _secondaryText,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Usaremos tus datos únicamente para gestionar tu agendamiento.',
                  style: TextStyle(
                    color: _secondaryText,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _submitting ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: _accent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _accent.withValues(alpha: 0.5),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: _submitting
            ? const SizedBox(
                height: 21,
                width: 21,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    size: 19,
                  ),
                  SizedBox(width: 9),
                  Text(
                    'Confirmar reserva',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.only(top: 32, bottom: 8),
      child: Column(
        children: [
          Container(
            width: 32,
            height: 1,
            color: _border,
          ),
          const SizedBox(height: 15),
          Text(
            'DESARROLLADO POR JPLABS',
            style: TextStyle(
              color: _secondaryText,
              fontSize: 9,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final business = _business;
    final vocab = business?.rubro.vocab;

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: SizedBox(
                  height: 23,
                  width: 23,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _accent,
                  ),
                ),
              )
            : _loadError != null
                ? BookingErrorState(message: _loadError!)
                : business == null
                    ? const BookingErrorState(
                        message: 'Link no disponible.',
                      )
                    : Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 560,
                          ),
                          child: RefreshIndicator(
                            onRefresh: _loadAll,
                            color: _accent,
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                18,
                                18,
                                30,
                              ),
                              children: [
                                BusinessHeader(
                                  business: business,
                                  onWhatsapp: business.whatsapp.isEmpty
                                      ? null
                                      : () => _openWhatsapp(
                                            business.whatsapp,
                                          ),
                                ),

                                const SizedBox(height: 22),

                                if (!_anyScheduleConfigured)
                                  NoScheduleCard(
                                    onWhatsapp: business.whatsapp.isEmpty
                                        ? null
                                        : () => _openWhatsapp(
                                              business.whatsapp,
                                            ),
                                  )
                                else ...[
                                  if (_professionals.isNotEmpty) ...[
                                    _buildProfessionalSection(),
                                    const SizedBox(height: 14),
                                  ],

                                  if (vocab?.showVisitType == true) ...[
                                    _buildVisitType(vocab),
                                    const SizedBox(height: 14),
                                  ],

                                  _buildServiceSection(vocab),
                                  const SizedBox(height: 14),

                                  _buildDateSection(),
                                  const SizedBox(height: 14),

                                  _buildSlotsSection(),
                                  const SizedBox(height: 14),

                                  _buildClientSection(),
                                  const SizedBox(height: 20),

                                  _buildSubmitButton(),
                                ],

                                _buildFooter(),
                              ],
                            ),
                          ),
                        ),
                      ),
      ),
    );
  }
}
