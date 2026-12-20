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

        // Auto-selección inicial de profesional
        if (pros.isEmpty) {
          _selectedProfessional = null;
          _sinPreferencia = true;
        } else if (pros.length == 1) {
          _selectedProfessional = pros.first;
          _sinPreferencia = false;
        } else {
          _selectedProfessional = null;
          _sinPreferencia = true; // arranca en "sin preferencia"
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
    return _allAppointments
        .where((a) => a.dateOnly == d)
        .toList();
  }

  List<TimeSlot> _availableSlotsFor(DateTime date) {
    final business = _business;
    if (business == null) return const [];

    final configured = business.slotsForDay(date.weekday);
    if (configured.isEmpty) return const [];

    final onDate = _appointmentsOn(date);

    if (_professionals.isEmpty) {
      return _slotResolver.availableSlots(
        configuredSlots: configured,
        professionalId: null,
        appointmentsOnDate: onDate,
      );
    }

    if (_sinPreferencia || _selectedProfessional == null) {
      return _slotResolver.availableSlotsForAnyProfessional(
        configuredSlots: configured,
        professionals: _professionals,
        appointmentsOnDate: onDate,
      );
    }

    return _slotResolver.availableSlots(
      configuredSlots: configured,
      professionalId: _selectedProfessional!.id,
      appointmentsOnDate: onDate,
    );
  }

  Future<void> _submit() async {
    if (_submitting) return;

    final business = _business;
    if (business == null) return;

    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();

    if (name.length < 2) {
      _snack('Poné tu nombre');
      return;
    }
    if (phone.replaceAll(RegExp(r'[^\d]'), '').length < 8) {
      _snack('Poné un WhatsApp válido');
      return;
    }
    if (_selectedSlot == null) {
      _snack('Elegí un horario');
      return;
    }

    // Determinar profesional
    String? professionalId;
    if (_professionals.length == 1) {
      professionalId = _professionals.first.id;
    } else if (_professionals.length > 1 && !_sinPreferencia) {
      professionalId = _selectedProfessional?.id;
    } else if (_professionals.length > 1 && _sinPreferencia) {
      // Asignar el primer profesional disponible en ese slot
      final onDate = _appointmentsOn(_selectedDate);
      for (final pro in _professionals) {
        final busy = onDate.any((a) =>
            a.status.blocksSlot &&
            a.professionalId == pro.id &&
            a.slot == _selectedSlot);
        if (!busy) {
          professionalId = pro.id;
          break;
        }
      }
    }

    setState(() => _submitting = true);

    try {
      final created = await _repo.createPendingAppointment(
        ownerUid: widget.ownerUid,
        professionalId: professionalId,
        clientName: name,
        clientPhone: phone,
        date: _selectedDate,
        slot: _selectedSlot,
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
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  String _dayShort(DateTime d) {
    const dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    return dias[d.weekday - 1];
  }

  String _fmtFullDate(DateTime d) {
    const dias = [
      'Lunes', 'Martes', 'Miércoles', 'Jueves',
      'Viernes', 'Sábado', 'Domingo'
    ];
    const meses = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
    ];
    return '${dias[d.weekday - 1]} ${d.day} ${meses[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final business = _business;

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
                ? _ErrorState(message: _loadError!)
                : business == null
                    ? const _ErrorState(message: 'Link no disponible.')
                    : Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: RefreshIndicator(
                            onRefresh: _loadAll,
                            color: AppColors.blue,
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                              children: [
                                // Header del negocio
                                _BusinessHeader(
                                  business: business,
                                  onWhatsapp: business.whatsapp.isEmpty
                                      ? null
                                      : () => _openWhatsapp(business.whatsapp),
                                ),
                                const SizedBox(height: 24),

                                // Si el negocio no configuró horarios → mensaje
                                if (!business.weeklySchedule.values
                                    .any((s) => s.isNotEmpty)) ...[
                                  _NoScheduleCard(
                                    whatsapp: business.whatsapp,
                                    onWhatsapp: business.whatsapp.isEmpty
                                        ? null
                                        : () => _openWhatsapp(
                                            business.whatsapp),
                                  ),
                                ] else ...[
                                  // Profesional
                                  if (_professionals.length > 1) ...[
                                    _SectionLabel('¿Con quién querés atenderte?'),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        for (final p in _professionals)
                                          _Chip(
                                            label: p.name,
                                            selected:
                                                !_sinPreferencia &&
                                                    _selectedProfessional
                                                            ?.id ==
                                                        p.id,
                                            onTap: () => setState(() {
                                              _selectedProfessional = p;
                                              _sinPreferencia = false;
                                              _selectedSlot = null;
                                            }),
                                          ),
                                        _Chip(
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
                                          color: theme.dividerColor,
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
                                            style:
                                                theme.textTheme.bodyMedium,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                  ],

                                  // Fecha
                                  _SectionLabel('¿Qué día?'),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    height: 76,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: 14,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(width: 8),
                                      itemBuilder: (_, i) {
                                        final d = DateTime.now().add(
                                          Duration(days: i),
                                        );
                                        final dOnly = DateTime(
                                          d.year,
                                          d.month,
                                          d.day,
                                        );
                                        final selected =
                                            dOnly == _selectedDate;
                                        final hasSlots = business
                                            .slotsForDay(dOnly.weekday)
                                            .isNotEmpty;
                                        return _DayChip(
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
                                  _SectionLabel('¿A qué hora?'),
                                  const SizedBox(height: 10),
                                  _SlotsGrid(
                                    date: _selectedDate,
                                    available: _availableSlotsFor(
                                      _selectedDate,
                                    ),
                                    selected: _selectedSlot,
                                    onSelect: (s) =>
                                        setState(() => _selectedSlot = s),
                                    isDark: isDark,
                                  ),
                                  const SizedBox(height: 24),

                                  // Datos personales
                                  _SectionLabel('Tus datos'),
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

                                  // Botón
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
                                    style: theme.textTheme.labelSmall?.copyWith(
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

class _ErrorState extends StatelessWidget {
  final String message;
  const _ErrorState({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.gray),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _BusinessHeader extends StatelessWidget {
  final AppUser business;
  final VoidCallback? onWhatsapp;
  const _BusinessHeader({required this.business, this.onWhatsapp});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final name = business.businessName.isEmpty
        ? 'Negocio'
        : business.businessName;
    final initials = name.trim().isEmpty
        ? '·'
        : name.trim().split(RegExp(r'\s+')).take(2).map((s) => s.isEmpty ? '' : s[0].toUpperCase()).join();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.al