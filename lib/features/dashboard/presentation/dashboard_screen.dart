import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/trial/trial_manager.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/appointment.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/appointment_card.dart';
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
  Timer? _trialTimer;
  Duration _trialLeft = Duration.zero;
  bool _isTrial = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _todayFuture = _loadToday();
    _setupTrialWatch();
  }

  bool _hasFirebaseSession() {
    try {
      if (Firebase.apps.isEmpty) return false;
      return FirebaseAuth.instance.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> _setupTrialWatch() async {
    if (_hasFirebaseSession()) {
      setState(() => _isTrial = false);
      return;
    }
    setState(() => _isTrial = true);
    await _tickTrial();
    _trialTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _tickTrial(),
    );
  }

  Future<void> _tickTrial() async {
    final left = await TrialManager.remaining();
    if (!mounted) return;
    setState(() => _trialLeft = left);
    if (left.inMilliseconds <= 0) {
      _trialTimer?.cancel();
      if (mounted) context.go('/locked');
    }
  }

  @override
  void dispose() {
    _trialTimer?.cancel();
    super.dispose();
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

  Future<void> _openAgenda() async {
    await context.push('/agenda');
    if (mounted) _refresh();
  }

  Future<void> _openResources() async {
    await context.push('/resources');
    if (mounted) _refresh();
  }

  Future<void> _openSchedule() async {
    await context.push('/schedule');
    if (mounted) _refresh();
  }

  Future<void> _openEditBusiness() async {
    await context.push('/business');
    if (!mounted) return;
    await _loadUser();
    _refresh();
  }

  Future<void> _openChangePassword() async {
    await context.push('/change-password');
  }

  Future<void> _openSupportWhatsapp() async {
    final uri = Uri.parse(
      'https://wa.me/${AppConstants.developerWhatsapp}?text=${Uri.encodeComponent('Hola, necesito soporte de AGENDA OK.')}',
    );
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  Future<void> _openBuyWhatsapp() async {
    final uri = Uri.parse(
      'https://wa.me/${AppConstants.developerWhatsapp}?text=${Uri.encodeComponent('Hola, quiero comprar AGENDA OK para mi negocio.')}',
    );
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Buenos días';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  String _fmtToday() {
    const dias = [
      'Lunes', 'Martes', 'Miércoles', 'Jueves',
      'Viernes', 'Sábado', 'Domingo'
    ];
    const meses = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
    ];
    final n = DateTime.now();
    return '${dias[n.weekday - 1]} ${n.day} ${meses[n.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = _user;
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
              onAgendaList: _openAgenda,
              onAddResource: _openResources,
              onEditSchedule: _openSchedule,
              onEditBusiness: _openEditBusiness,
              onChangePassword: _openChangePassword,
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
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding:
                              const EdgeInsets.fromLTRB(20, 8, 20, 120),
                          itemCount: visible.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) => AppointmentCard(
                            appointment: visible[i],
                            onTap: () => _openDetail(visible[i]),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (_isTrial)
              _TrialBanner(
                remaining: _trialLeft,
                onBuy: _openBuyWhatsapp,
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
        onSupport: _openSupportWhatsapp,
        borderColor: isDark ? AppColors.grayDark : AppColors.grayLight,
      ),
    );
  }
}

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
              border: Border.all(color: theme.dividerColor, width: 1),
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

class _TrialBanner extends StatelessWidget {
  final Duration remaining;
  final VoidCallback onBuy;

  const _TrialBanner({required this.remaining, required this.onBuy});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = remaining.inMinutes.clamp(0, 99);
    final s = (remaining.inSeconds % 60).clamp(0, 59);
    final label =
        '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.green, width: 1),
        color: theme.brightness == Brightness.dark
            ? AppColors.greenSoft(true)
            : AppColors.greenSoft(false),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.green,
            ),
            child: const Icon(
              Icons.timer_outlined,
              color: AppColors.darkBackground,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Modo prueba · $label',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: theme.brightness == Brightness.dark
                        ? AppColors.green
                        : AppColors.textLight,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '¿Te gusta? Compralo y desbloqueá todo.',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onBuy,
            style: TextButton.styleFrom(
              backgroundColor: AppColors.green,
              foregroundColor: AppColors.darkBackground,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Comprar',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyToday extends StatelessWidget {
  final VoidCallback onCreate;
  const _EmptyToday({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      children: [
        const SizedBox(height: 60),
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color:
                  isDark ? AppColors.blueSoft(true) : AppColors.blueSoft(false),
            ),
            child: const Icon(
              Icons.event_note_outlined,
              size: 32,
              color: AppColors.blue,
            ),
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
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
          ),
        ),
      ],
    );
  }
}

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
            AppConstants.developerFooter,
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