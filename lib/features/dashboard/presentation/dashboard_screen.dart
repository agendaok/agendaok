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
import '../../../data/models/appointment_status.dart';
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
  late Future<List<Appointment>> _recentFuture;

  Timer? _trialTimer;
  Duration _trialLeft = Duration.zero;

  bool _isTrial = true;
  bool _hasAppointments = false;

  @override
void initState() {
  super.initState();

  _isTrial = !_hasFirebaseSession();

  _loadUser();
  _recentFuture = _loadRecentAppointments();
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

@override
void didChangeDependencies() {
  super.didChangeDependencies();
  _refreshTrialState();
}

void _refreshTrialState() {
  if (!_hasFirebaseSession()) return;

  _trialTimer?.cancel();

  if (_isTrial && mounted) {
    setState(() {
      _isTrial = false;
      _trialLeft = Duration.zero;
    });
  }
}

Future<void> _setupTrialWatch() async {
  if (_hasFirebaseSession()) {
    if (mounted) {
      setState(() {
        _isTrial = false;
        _trialLeft = Duration.zero;
      });
    }
    return;
  }

  if (mounted) {
    setState(() => _isTrial = true);
  }

  await _tickTrial();

  if (!mounted || _hasFirebaseSession()) return;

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

  Future<List<Appointment>> _loadRecentAppointments() async {
  final all = await Repositories.appointment().getAll();

  final recent = all
      .where((a) =>
          a.status == AppointmentStatus.pending ||
          a.status == AppointmentStatus.confirmed)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  final visible = recent.take(10).toList();

  if (mounted) {
    setState(() => _hasAppointments = visible.isNotEmpty);
  }

  return visible;
}

  Future<void> _refresh() async {
  final f = _loadRecentAppointments();

  setState(() => _recentFuture = f);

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

  // Copia el mismo enlace público que utiliza el menú hamburguesa.
  Future<void> _copyPublicLink() async {
    final uid = _user?.uid ?? '';

    if (uid.isEmpty || uid == 'local') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo obtener el enlace público.'),
        ),
      );
      return;
    }

    final baseUrl = AppConstants.publicBaseUrl.replaceFirst(
      RegExp(r'/$'),
      '',
    );

    final url = '$baseUrl/b/$uid';

    await Clipboard.setData(ClipboardData(text: url));

    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 19,
              ),
              SizedBox(width: 10),
              Text('Enlace público copiado'),
            ],
          ),
        ),
      );
  }

  Future<void> _openSupportWhatsapp() async {
    final uri = Uri.parse(
      'https://wa.me/${AppConstants.developerWhatsapp}?text=${Uri.encodeComponent('Hola, necesito asistencia técnica con AGENDA OK.')}',
    );

    try {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {}
  }

  Future<void> _openBuyWhatsapp() async {
    final uri = Uri.parse(
      'https://wa.me/${AppConstants.developerWhatsapp}?text=${Uri.encodeComponent('Hola, estoy interesado en adquirir AGENDA OK. Quisiera conocer los planes y cómo puedo realizar la compra.')}',
    );

    try {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {}
  }

  Future<void> _showTrialDialog() async {
    final left = _trialLeft;

    final hh = left.inHours
    .toString()
    .padLeft(2, '0');

final mm = (left.inMinutes % 60)
    .toString()
    .padLeft(2, '0');

final ss = (left.inSeconds % 60)
    .toString()
    .padLeft(2, '0');

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Modo prueba'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Te quedan $hh:$mm:$ss de prueba.\n¿Te gusta AGENDA OK? Compralo y desbloqueá todo.',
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
                color: AppColors.success,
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
      context.push('/login');
    }
  }

  String _fmtToday() {
    const dias = [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ];

    const meses = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];

    final n = DateTime.now();

    return '${dias[n.weekday - 1]} ${n.day} ${meses[n.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final user = _user;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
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
              canCopyLink: !_isTrial &&
                  user != null &&
                  user.uid.isNotEmpty &&
                  user.uid != 'local',
              onMenuTap: () {
                _scaffoldKey.currentState?.openDrawer();
              },
              onTimerTap: _showTrialDialog,
              onCopyTap: _copyPublicLink,
            ),
            _DatePill(text: _fmtToday()),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                color: AppColors.accent,
                child: FutureBuilder<List<Appointment>>(
                  future: _recentFuture,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                          ),
                        ),
                      );
                    }

                    if (snap.hasError) {
                      return _ErrorToday(
                        onRetry: _refresh,
                      );
                    }

                    final visible = snap.data ?? const <Appointment>[];

                    if (visible.isEmpty) {
                      return _EmptyToday(
                        onCreate: _openNewAppointment,
                      );
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final horizontalPadding =
                            constraints.maxWidth > 800 ? 28.0 : 16.0;

                        return Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: 760,
                            ),
                            child: ListView.separated(
                              physics:
                                  const AlwaysScrollableScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(
                                horizontalPadding,
                                12,
                                horizontalPadding,
                                120,
                              ),
                              itemCount: visible.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, i) => AppointmentCard(
                                appointment: visible[i],
                                onTap: () => _openDetail(visible[i]),
                              ),
                            ),
                          ),
                        );
                      },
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
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.white,
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  size: 27,
                ),
              )
            : null,
        floatingActionButtonLocation:
            FloatingActionButtonLocation.endFloat,
        bottomNavigationBar: _BottomBar(
          onSupport: _openSupportWhatsapp,
          onFaq: () => context.push('/faq'),
          borderColor: isDark
              ? AppColors.darkBorder
              : AppColors.lightBorder,
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// ENCABEZADO
// ------------------------------------------------------------

class _DashboardHeader extends StatelessWidget {
  final bool isTrial;
  final Duration trialLeft;
  final bool canCopyLink;
  final VoidCallback onMenuTap;
  final VoidCallback onTimerTap;
  final VoidCallback onCopyTap;

  const _DashboardHeader({
    required this.isTrial,
    required this.trialLeft,
    required this.canCopyLink,
    required this.onMenuTap,
    required this.onTimerTap,
    required this.onCopyTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final headerColor = isDark
        ? AppColors.header
        : AppColors.white;

    final foregroundColor = isDark
        ? Colors.white
        : AppColors.black;

    return Container(
      color: headerColor,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 80,
          child: Row(
            children: [
              SizedBox(
                width: 54,
                child: IconButton(
                  tooltip: 'Menú',
                  onPressed: onMenuTap,
                  icon: Icon(
                    Icons.menu_rounded,
                    color: foregroundColor,
                    size: 25,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Image.asset(
                    isDark
                        ? 'assets/logodark.webp'
                        : 'assets/logo.webp',
                    height: 56,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),
              SizedBox(
                width: 86,
                child: Center(
                  child: isTrial
                      ? _TrialTimerButton(
                          remaining: trialLeft,
                          onTap: onTimerTap,
                        )
                      : canCopyLink
                          ? _CopyLinkButton(
                              onTap: onCopyTap,
                            )
                          : const SizedBox(width: 44),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// BOTÓN DEL CRONÓMETRO DE PRUEBA
// ------------------------------------------------------------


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

    final totalSeconds = 6 * 60 * 60;
    final fraction = (remaining.inSeconds / totalSeconds)
        .clamp(0.0, 1.0);

    Color accentColor;

    if (remaining.inMinutes < 1) {
      accentColor = AppColors.danger;
    } else if (remaining.inMinutes < 5) {
      accentColor = AppColors.warning;
    } else {
      accentColor = isDark
          ? const Color(0xFFA7B6CC)
          : AppColors.accent;
    }

    final hours = remaining.inHours.toString().padLeft(2, '0');
    final minutes = (remaining.inMinutes % 60)
        .toString()
        .padLeft(2, '0');
    final seconds = (remaining.inSeconds % 60)
        .toString()
        .padLeft(2, '0');

    return Tooltip(
      message: 'Tiempo de prueba restante',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF252A34)
                  : AppColors.accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.18),
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 15,
                  color: accentColor,
                ),
                const SizedBox(width: 7),
                Text(
                  '$hours:$minutes:$seconds',
                  style: TextStyle(
                    color: isDark ? Colors.white : AppColors.black,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [
                      FontFeature.tabularFigures(),
                    ],
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// BOTÓN DE COPIAR ENLACE PÚBLICO
// ------------------------------------------------------------


class _CopyLinkButton extends StatelessWidget {
  final VoidCallback onTap;

  const _CopyLinkButton({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final foregroundColor = isDark
        ? Colors.white
        : AppColors.accent;

    final backgroundColor = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : AppColors.accent.withValues(alpha: 0.08);

    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.13)
        : AppColors.accent.withValues(alpha: 0.20);

    return Tooltip(
      message: 'Copiar mi link público',
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: borderColor,
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.copy_rounded,
                  color: foregroundColor,
                  size: 15,
                ),
                const SizedBox(width: 5),
                Text(
                  'Copiar',
                  style: TextStyle(
                    color: foregroundColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// FECHA
// ------------------------------------------------------------

class _DatePill extends StatelessWidget {
  final String text;

  const _DatePill({
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(
        top: 18,
        bottom: 8,
      ),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSurface
                : AppColors.lightSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDark
                  ? AppColors.darkBorder
                  : AppColors.lightBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: AppColors.accent,
              ),
              const SizedBox(width: 8),
              Text(
                text,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// ESTADO VACÍO
// ------------------------------------------------------------

class _EmptyToday extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyToday({
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 30,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 380,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.accentSoft(isDark),
                        ),
                        child: const Icon(
                          Icons.event_note_outlined,
                          size: 33,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'Sin agendamientos recientes',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Cuando crees el primero, va a aparecer acá.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 26),
                      SizedBox(
                        height: 46,
                        child: OutlinedButton.icon(
                          onPressed: onCreate,
                          icon: const Icon(
                            Icons.add_rounded,
                            size: 19,
                          ),
                          label: const Text(
                            'Crear agendamiento',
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
      },
    );
  }
}

// ------------------------------------------------------------
// ERROR DE CARGA
// ------------------------------------------------------------

class _ErrorToday extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorToday({
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 38,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 14),
            Text(
              'No pudimos cargar tu agenda',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'Revisá tu conexión e intentá nuevamente.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// PIE DE PANTALLA
// ------------------------------------------------------------


class _BottomBar extends StatelessWidget {
  final VoidCallback onSupport;
  final VoidCallback onFaq;
  final Color borderColor;

  const _BottomBar({
    required this.onSupport,
    required this.onFaq,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final mutedColor = theme.textTheme.bodySmall?.color
        ?.withValues(alpha: 0.65);

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(
            color: borderColor,
            width: 0.8,
          ),
        ),
      ),
      padding: EdgeInsets.only(
        left: 18,
        right: 18,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 10,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _FooterAction(
            icon: Icons.support_agent_rounded,
            title: 'Soporte técnico',
            subtitle: 'Estamos para ayudarte',
            onTap: onSupport,
          ),

          const SizedBox(height: 7),

          _FooterAction(
            icon: Icons.help_outline_rounded,
            title: 'Preguntas frecuentes',
            subtitle: 'Respuestas y ayuda rápida',
            onTap: onFaq,
          ),

          const SizedBox(height: 12),

          Divider(
            height: 1,
            thickness: 0.7,
            color: borderColor,
          ),

          const SizedBox(height: 11),

          Text(
            'DESARROLLADO POR',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
              color: mutedColor,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            'JPLABS',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.2,
              color: isDark
                  ? Colors.white
                  : AppColors.black,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            'AGENDA OK · 2026',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w500,
              letterSpacing: 1,
              color: mutedColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// ELEMENTO DEL FOOTER
// ------------------------------------------------------------

class _FooterAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _FooterAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 9,
            vertical: 8,
          ),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(
                    alpha: isDark ? 0.15 : 0.08,
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: AppColors.accent,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                        color: theme.textTheme.bodySmall?.color
                            ?.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),

              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: theme.iconTheme.color?.withValues(
                  alpha: 0.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
