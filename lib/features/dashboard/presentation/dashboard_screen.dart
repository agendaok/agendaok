import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  bool _hasAppointments = false;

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
    final list = await Repositories.appointment().getByDate(DateTime.now());
    if (mounted) {
      setState(() => _hasAppointments = list.isNotEmpty);
    }
    return list;
  }

  Future<void> _refresh() async {
    final f = _loadToday();
    setState(() => _todayFuture = f);
    await f;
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

  Future<void> _showTrialDialog() async {
    final left = _trialLeft;
    final mm = left.inMinutes.clamp(0, 99).toString().padLeft(2, '0');
    final ss = (left.inSeconds % 60).clamp(0, 59).toString().padLeft(2, '0');

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Modo prueba'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Te quedan $mm:$ss de prueba.\n¿Te gusta AGENDA OK? Compralo y desbloqueá todo.',
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop('login'),
              child: const Text('Ya compré, ingresar'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('buy'),
            child: const Text(
              'Comprar',
              style: TextStyle(
                color: AppColors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (result == 'buy') {
      await _openBuyWhatsapp();
    } else if (result == 'login') {
      context.go('/login');
    }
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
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
        body: Column(
          children: [
            _DashboardHeader(
              isTrial: _isTrial,
              trialLeft: _trialLeft,
              onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
              onTimerTap: _showTrialDialog,
            ),
            _DatePill(text: _fmtToday()),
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
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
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
          ],
        ),
        floatingActionButton: _hasAppointments
            ? FloatingActionButton(
                onPressed: _openNewAppointment,
                backgroundColor: AppColors.blue,
                foregroundColor: AppColors.white,
                shape: const CircleBorder(),
                child: const Icon(Icons.add_rounded, size: 26),
              )
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        bottomNavigationBar: _BottomBar(
          onSupport: _openSupportWhatsapp,
          borderColor: isDark ? AppColors.grayDark : AppColors.grayLight,
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  final bool isTrial;
  final Duration trialLeft;
  final VoidCallback onMenuTap;
  final VoidCallback onTimerTap;

  const _DashboardHeader({
    required this.isTrial,
    required this.trialLeft,
    required this.onMenuTap,
    required this.onTimerTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? Colors.black : Colors.white;
    final iconColor = isDark ? Colors.white : Colors.black;

    // logodark.webp = letras oscuras → se usa en MODO CLARO (header blanco)
    // logo.webp     = letras claras/grises → se usa en MODO OSCURO (header negro)
    final logoPath = isDark
        ? 'assets/logo.webp'
        : 'assets/logodark.webp';

    return Container(
      color: bg,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              SizedBox(
                width: 48,
                child: IconButton(
                  icon: Icon(
                    Icons.menu_rounded,
                    color: iconColor,
                    size: 24,
                  ),
                  onPressed: onMenuTap,
                  splashRadius: 22,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Center(
                    child: Image.asset(
                      logoPath,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 48,
                child: isTrial
                    ? Center(
                        child: _TrialTimerButton(
                          remaining: trialLeft,
                          onTap: onTimerTap,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrialTimerButton extends StatelessWidget {
  final Duration remaining;
  final VoidCallback onTap;

  const _TrialTimerButton({
    required this.remaining,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    const totalSeconds = 30 * 60;
    final fraction = (remaining.inSeconds / totalSeconds).clamp(0.0, 1.0);

    Color color;
    if (remaining.inMinutes < 1) {
      color = AppColors.danger;
    } else if (remaining.inMinutes < 5) {
      color = AppColors.warning;
    } else {
      color = AppColors.green;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                  value: fraction,
                  strokeWidth: 2.5,
                  backgroundColor: isDark
                      ? Colors.white.withValues(alpha: 0.15)
                      : Colors.black.withValues(alpha: 0.08),
                  color: color,
                ),
              ),
              Icon(
                Icons.timer_outlined,
                size: 15,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DatePill extends StatelessWidget {
  final String text;

  const _DatePill({required this.text});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDark ? AppColors.grayDark : AppColors.grayLight,
              width: 0.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: AppColors.gray,
              ),
              const SizedBox(width: 6),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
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

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark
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
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Cuando crees el primero, va a aparecer acá.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: onCreate,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Crear agendamiento'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.blue,
                        side: const BorderSide(
                          color: AppColors.blue,
                          width: 1,
                        ),
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BottomBar extends StatelessWidget {
  final VoidCallback onSupport;
  final Color borderColor;

  const _BottomBar({
    required this.onSupport,
    required this.borderColor,
  });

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