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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = _user;
    final vocab = user?.rubro.vocab;

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Text(
          (user?.businessName.isNotEmpty ?? false)
              ? user!.businessName
              : 'AGENDA OK',
          overflow: TextOverflow.ellipsis,
        ),
      ),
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
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: FutureBuilder<List<Appointment>>(
                  future: _todayFuture,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    }
                    final list = snap.data ?? const <Appointment>[];
                    final visible = list.length > 10
                        ? list.sublist(list.length - 10)
                        : list;
                    if (visible.isEmpty) return const _EmptyToday();
                    return ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                      itemCount: visible.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _AppointmentCard(
                        appointment: visible[i],
                        onTap: () => _openDetail(visible[i]),
                      ),
                    );
                  },
                ),
              ),
            ),
            _Footer(
              onSupport: () => _comingSoon('Soporte técnico'),
              borderColor: isDark ? AppColors.grayDark : AppColors.grayLight,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.blue,
        foregroundColor: AppColors.white,
        onPressed: _openNewAppointment,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _EmptyToday extends StatelessWidget {
  const _EmptyToday();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: const [
        SizedBox(height: 80),
        Icon(Icons.event_available_outlined,
            size: 48, color: AppColors.gray),
        SizedBox(height: 12),
        Text(
          'Sin agendamientos para hoy',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
        SizedBox(height: 4),
        Text(
          'Tocá el botón + para crear uno',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.gray),
        ),
      ],
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final Appointment appointment;
  final VoidCallback onTap;

  const _AppointmentCard({
    required this.appointment,
    required this.onTap,
  });

  Color _statusColor() {
    switch (appointment.status) {
      case AppointmentStatus.pending:
        return AppColors.warning;
      case AppointmentStatus.confirmed:
        return AppColors.green;
      case AppointmentStatus.cancelled:
        return AppColors.danger;
      case AppointmentStatus.done:
        return AppColors.gray;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                child: Text(
                  appointment.slot.formatted,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 44,
                color: theme.dividerColor,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.clientName.isEmpty
                          ? 'Sin nombre'
                          : appointment.clientName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (appointment.serviceName.isNotEmpty)
                          appointment.serviceName,
                        Currency.format(appointment.price),
                      ].join(' · '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.gray,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _statusColor(), width: 1),
                ),
                child: Text(
                  appointment.status.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _statusColor(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  final VoidCallback onSupport;
  final Color borderColor;
  const _Footer({required this.onSupport, required this.borderColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: borderColor, width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onSupport,
            borderRadius: BorderRadius.circular(6),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                'Soporte Técnico',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.blue,
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'DESARROLLADO POR JPLABS',
            style: TextStyle(
              fontSize: 10,
              color: AppColors.gray,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}