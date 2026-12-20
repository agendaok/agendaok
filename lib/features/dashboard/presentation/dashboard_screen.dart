import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/appointment.dart';
import '../../../data/models/appointment_status.dart';
import '../../../data/repositories/repositories.dart';
import 'widgets/drawer_menu.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  AppUser? _user;
  late Future<List<Appointment>> _todayFuture;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _todayFuture = _loadToday();
  }

  Future<void> _loadUser() async {
    final u = await Repositories.user().get();
    if (!mounted) return;
    setState(() => _user = u);
  }

  Future<List<Appointment>> _loadToday() async {
    return Repositories.appointment().getByDate(DateTime.now());
  }

  Future<void> _refresh() async {
    setState(() => _todayFuture = _loadToday());
    await _todayFuture;
  }

  Future<void> _openNewAppointment() async {
    await context.push('/new-appointment');
    if (mounted) _refresh();
  }

  Future<void> _openDetail(Appointment a) async {
    await context.push('/appointment', extra: a);
    if (mounted) _refresh();
  }

  void _comingSoon(String what) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$what — próximamente')),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Buenos días';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  String _fmtToday() {
    const dias = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];
    const meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
    final n = DateTime.now();
    return '${dias[n.weekday - 1]} ${n.day} ${meses[n.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = _user;
    final vocab = user?.rubro.vocab;
    final businessName = (user?.businessName.isNotEmpty ?? false)
        ? user!.businessName
        : 'AGENDA OK';

    return Scaffold(
      key: _scaffoldKey,
      drawer: user == null
          ? null
          : DrawerMenu(
              user: user,
              onNewAppointment: _openNewAppointment,
              onAgendaList: () => _comingSoon('Agenda completa'),
              onAddResource: () => _comingSoon(vocab!.resourceSingular),
              onEditBusiness: () => _comingSoon('Editar empresa'),
              onChangePassword: () => _comingSoon('Cambiar contraseña'),
            ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Header(
              businessName: businessName,
              greeting: _greeting(),
              today: _fmtToday(),
              onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                color: AppColors.blue,
                child: FutureBuilder<List<Appointment>>(
                  future: _todayFuture,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    }
                    final list = snap.data ?? const <Appointment>[];
                    final visible = list.length > 10
                        ? list.sublist(list.length - 10)
                        : list;
                    if (visible.isEmpty) {
                      return _EmptyToday(onCreate: _openNewAppointment);
                    }
                    return ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                      itemCount: visible.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _AppointmentCard(
                        appointment: visible[i],
                        onTap: () => _openDetail(visible[i]),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewAppointment,
        icon: const Icon(Icons.add_rounded, size: 22),
        label: const Text('Nuevo'),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: _BottomBar(
        onSupport: () => _comingSoon('Soporte técnico'),
        borderColor: isDark ? AppColors.grayDark : AppColors.grayLight,
      ),
    );
  }
}

// ─────────────────────────────────────────────
// HEADER CUSTOM
// ─────────────────────────────────────────────
class _Header extends StatelessWidget {
  final String businessName;
  final String greeting;
  final String today;
  final VoidCallback onMenuTap;

  const _Header({
    required this.businessName,
    required this.greeting,
    required this.today,
    required this.onMenuTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.menu_rounded, size: 24),
            onPressed: onMenuTap,
            splashRadius: 22,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  businessName,
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: theme.dividerColor,
                width: 1,
              ),
            ),
            child: Text(
              today,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// EMPTY STATE
// ─────────────────────────────────────────────
class _EmptyToday extends StatelessWidget {
  final VoidCallback onCreate;
  const _EmptyToday({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      children: [
        const SizedBox(height: 60),
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: theme.brightness == Brightness.dark
                ? AppColors.blueSoft(true)
                : AppColors.blueSoft(false),
          ),
          child: const Icon(
            Icons.event_note_outlined,
            size: 32,
            color: AppColors.blue,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Sin agendamientos para hoy',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          'Cuando crees el primero, va a aparecer acá.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 24),
        Center(
          child: OutlinedButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Crear agendamiento'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// CARD DE CITA
// ─────────────────────────────────────────────
class _AppointmentCard extends StatelessWidget {
  final Appointment appointment;
  final VoidCallback onTap;

  const _AppointmentCard({
    required this.appointment,
    required this.onTap,
  });

  ({Color color, Color bg}) _statusPalette(bool isDark) {
    switch (appointment.status) {
      case AppointmentStatus.pending:
        return (
          color: AppColors.warning,
          bg: AppColors.warningSoft(isDark),
        );
      case AppointmentStatus.confirmed:
        return (
          color: AppColors.green,
          bg: AppColors.greenSoft(isDark),
        );
      case AppointmentStatus.cancelled:
        return (
          color: AppColors.danger,
          bg: AppColors.dangerSoft(isDark),
        );
      case AppointmentStatus.done:
        return (
          color: AppColors.gray,
          bg: AppColors.graySoft(isDark),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final p = _statusPalette(isDark);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              // Hora
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appointment.slot.formatted,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${appointment.durationMin} min',
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Container(
                width: 1,
                height: 44,
                color: theme.dividerColor,
              ),
              const SizedBox(width: 16),
              // Cliente + servicio
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.clientName.isEmpty
                          ? 'Sin nombre'
                          : appointment.clientName,
                      style: theme.textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (appointment.serviceName.isNotEmpty)
                          appointment.serviceName,
                        Currency.format(appointment.price),
                      ].join(' · '),
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Chip de estado
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: p.bg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  appointment.status.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: p.color,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.gray,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// FOOTER
// ─────────────────────────────────────────────
class _BottomBar extends StatelessWidget {
  final VoidCallback onSupport;
  final Color borderColor;
  const _BottomBar({required this.onSupport, required this.borderColor});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: borderColor, width: 1)),
      ),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 10,
        bottom: MediaQuery.of(context).padding.bottom + 8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onSupport,
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Text(
                'Soporte Técnico',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.blue,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'DESARROLLADO POR JPLABS',
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 9.5,
              letterSpacing: 1.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}