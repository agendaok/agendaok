
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/scheduling/message_templates.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/whatsapp_launcher.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/appointment.dart';
import '../../../data/models/appointment_status.dart';
import '../../../data/repositories/repositories.dart';

class AppointmentDetailScreen extends StatefulWidget {
  final Appointment? appointment;

  const AppointmentDetailScreen({super.key, this.appointment});

  @override
  State<AppointmentDetailScreen> createState() =>
      _AppointmentDetailScreenState();
}

class _AppointmentDetailScreenState
    extends State<AppointmentDetailScreen> {
  Appointment? _appointment;
  AppUser? _user;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _appointment = widget.appointment;
    _loadUser();
  }

  Future<void> _loadUser() async {
    try {
      final u = await Repositories.user().get();
      if (!mounted) return;
      setState(() => _user = u);
    } catch (_) {}
  }

  ({Color color, Color bg}) _palette(
    AppointmentStatus s,
    bool isDark,
  ) {
    switch (s) {
      case AppointmentStatus.pending:
        return (
          color: AppColors.warning,
          bg: AppColors.warningSoft(isDark),
        );
      case AppointmentStatus.confirmed:
        return (
          color: AppColors.success,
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

  String _fmtDate(DateTime d) {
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
    return '${dias[d.weekday - 1]} ${d.day} ${meses[d.month - 1]} ${d.year}';
  }

  Future<bool> _confirmDialog({
    required String title,
    required String message,
    required String confirmLabel,
    Color? confirmColor,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              confirmLabel,
              style: TextStyle(
                color: confirmColor ?? AppColors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  Future<void> _sendWhatsApp({
    AppointmentStatus? status,
  }) async {
    final a = _appointment;
    if (a == null || a.clientPhone.trim().isEmpty || _busy) return;

    final shouldSend = await _confirmDialog(
      title: 'Enviar WhatsApp',
      message:
          '¿Querés abrir WhatsApp para enviarle un mensaje al cliente?',
      confirmLabel: 'Sí, enviar',
      confirmColor: AppColors.success,
    );

    if (!shouldSend || !mounted) return;

    final businessName = _user?.businessName.isNotEmpty == true
        ? _user!.businessName
        : 'AGENDA OK';

    final message = MessageTemplates.forStatus(
      status: status ?? a.status,
      clientName: a.clientName,
      businessName: businessName,
      dateFormatted: _fmtDate(a.date),
      timeFormatted: a.slot.formatted,
      serviceName: a.serviceName,
    );

    try {
      final opened = await WhatsAppLauncher.open(
        phone: a.clientPhone,
        message: message,
      );

      if (!mounted) return;

      if (!opened) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No se pudo abrir WhatsApp. Revisá el número.',
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ocurrió un error al abrir WhatsApp.'),
        ),
      );
    }
  }

  Future<void> _editAppointment() async {
    final a = _appointment;
    if (a == null || _busy) return;

    await context.push('/new-appointment', extra: a);
    if (!mounted) return;

    final updated =
        await Repositories.appointment().getById(a.id);
    if (!mounted) return;

    if (updated != null) {
      setState(() => _appointment = updated);
    } else {
      context.pop();
    }
  }

  Future<void> _changeStatus(
    AppointmentStatus newStatus,
  ) async {
    final a = _appointment;
    if (a == null || _busy) return;

    final labels = {
      AppointmentStatus.confirmed: 'Confirmar turno',
      AppointmentStatus.cancelled: 'Cancelar turno',
      AppointmentStatus.done: 'Marcar como realizado',
    };

    final messages = {
      AppointmentStatus.confirmed: '¿Confirmar este turno?',
      AppointmentStatus.cancelled: '¿Cancelar este turno?',
      AppointmentStatus.done:
          '¿Marcar como realizado? No se avisará al cliente.',
    };

    final ok = await _confirmDialog(
      title: labels[newStatus] ?? 'Cambiar estado',
      message: messages[newStatus] ?? '',
      confirmLabel: 'Sí, continuar',
      confirmColor: newStatus == AppointmentStatus.cancelled
          ? AppColors.danger
          : (newStatus == AppointmentStatus.confirmed
              ? AppColors.success
              : AppColors.accent),
    );

    if (!ok || !mounted) return;

    setState(() => _busy = true);

    try {
      await Repositories.appointment().updateStatus(
        a.id,
        newStatus,
      );

      final updated = a.copyWith(status: newStatus);

      if (!mounted) return;

      setState(() {
        _appointment = updated;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _busy = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo actualizar el turno: $e'),
        ),
      );
      return;
    }

    if (newStatus == AppointmentStatus.done) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Turno marcado como realizado'),
        ),
      );
      return;
    }

    if (a.clientPhone.trim().isEmpty) return;

    await _sendWhatsApp(status: newStatus);
  }

  Future<void> _delete() async {
    final a = _appointment;
    if (a == null || _busy) return;

    final ok = await _confirmDialog(
      title: 'Eliminar turno',
      message: 'Esta acción no se puede deshacer.',
      confirmLabel: 'Eliminar',
      confirmColor: AppColors.danger,
    );
    if (!ok) return;

    setState(() => _busy = true);

    try {
      await Repositories.appointment().delete(a.id);
      if (!mounted) return;
      context.pop();
    } catch (e) {
      if (!mounted) return;

      setState(() => _busy = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo eliminar el turno: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final a = _appointment;
    final vocab = _user?.rubro.vocab;

    if (a == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          title: const Text('Turno'),
        ),
        body: const Center(
          child: Text(
            'No se encontró el turno.',
            style: TextStyle(color: AppColors.gray),
          ),
        ),
      );
    }

    final p = _palette(a.status, isDark);
    final canConfirm = a.status == AppointmentStatus.pending;
    final canCancel =
        a.status == AppointmentStatus.pending ||
        a.status == AppointmentStatus.confirmed;
    final canDone = a.status == AppointmentStatus.confirmed;
    final canEdit =
        a.status == AppointmentStatus.pending ||
        a.status == AppointmentStatus.confirmed;

    final hasServiceSection =
        a.serviceName.isNotEmpty || a.price > 0;

    final hasExtras =
        (a.visitType?.isNotEmpty == true) ||
        (a.petName?.isNotEmpty == true) ||
        (a.petAlerts?.isNotEmpty == true) ||
        (a.partySize != null) ||
        (a.notes?.isNotEmpty == true);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Detalle del turno'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    32,
                  ),
                  children: [
                    _HeroCard(
                      date: _fmtDate(a.date),
                      time: a.slot.formatted,
                      status: a.status.label,
                      statusColor: p.color,
                      statusBackground: p.bg,
                    ),
                    const SizedBox(height: 28),
                    const _SectionTitle(
                      title: 'CLIENTE',
                      icon: Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 12),
                    _InfoCard(
                      children: [
                        _InfoRow(
                          icon: Icons.person_outline_rounded,
                          label: 'Nombre',
                          value: a.clientName.isEmpty
                              ? '—'
                              : a.clientName,
                        ),
                        _InfoDivider(),
                        _InfoRow(
                          icon: Icons.phone_outlined,
                          label: 'WhatsApp',
                          value: a.clientPhone.isEmpty
                              ? '—'
                              : a.clientPhone,
                        ),
                      ],
                    ),
                    if (hasServiceSection) ...[
                      const SizedBox(height: 26),
                      _SectionTitle(
                        title:
                            (vocab?.serviceLabel ?? 'Servicio')
                                .toUpperCase(),
                        icon: Icons.design_services_outlined,
                      ),
                      const SizedBox(height: 12),
                      _InfoCard(
                        children: [
                          if (a.serviceName.isNotEmpty)
                            _InfoRow(
                              icon: Icons.work_outline_rounded,
                              label: 'Detalle',
                              value: a.serviceName,
                            ),
                          if (a.serviceName.isNotEmpty &&
                              a.price > 0)
                            _InfoDivider(),
                          if (a.price > 0)
                            _InfoRow(
                              icon: Icons.payments_outlined,
                              label: 'Precio',
                              value: Currency.format(a.price),
                              emphasize: true,
                            ),
                        ],
                      ),
                    ],
                    if (hasExtras) ...[
                      const SizedBox(height: 26),
                      const _SectionTitle(
                        title: 'DETALLES ADICIONALES',
                        icon: Icons.notes_rounded,
                      ),
                      const SizedBox(height: 12),
                      _InfoCard(
                        children: [
                          if (a.visitType?.isNotEmpty == true)
                            _InfoRow(
                              icon: Icons.category_outlined,
                              label: 'Tipo',
                              value: a.visitType!,
                            ),
                          if (a.petName?.isNotEmpty == true)
                            _InfoRow(
                              icon: Icons.pets_outlined,
                              label: 'Mascota',
                              value: a.petName!,
                            ),
                          if (a.petAlerts?.isNotEmpty == true)
                            _InfoRow(
                              icon: Icons.warning_amber_outlined,
                              label: 'Alertas',
                              value: a.petAlerts!.join(', '),
                              multiline: true,
                            ),
                          if (a.partySize != null)
                            _InfoRow(
                              icon: Icons.group_outlined,
                              label: 'Comensales',
                              value: '${a.partySize}',
                            ),
                          if (a.notes?.isNotEmpty == true)
                            _InfoRow(
                              icon: Icons.sticky_note_2_outlined,
                              label: vocab?.notesLabel ?? 'Notas',
                              value: a.notes!,
                              multiline: true,
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 30),

                    // Botón permanente de WhatsApp.
                    SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed:
                            _busy || a.clientPhone.trim().isEmpty
                                ? null
                                : () => _sendWhatsApp(),
                        icon: const Icon(
                          Icons.chat_outlined,
                          size: 20,
                        ),
                        label: const Text('Enviar WhatsApp'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.success,
                          side: BorderSide(
                            color: AppColors.success.withValues(
                              alpha: 0.45,
                            ),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    if (canEdit) ...[
                      SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed:
                              _busy ? null : _editAppointment,
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 19,
                          ),
                          label: const Text('Editar turno'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.accent,
                            side: BorderSide(
                              color: AppColors.accent.withValues(
                                alpha: 0.45,
                              ),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (canConfirm) ...[
                      SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _changeStatus(
                                    AppointmentStatus.confirmed,
                                  ),
                          icon: const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 20,
                          ),
                          label: const Text('Confirmar turno'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (canDone) ...[
                      SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _changeStatus(
                                    AppointmentStatus.done,
                                  ),
                          icon: const Icon(
                            Icons.done_all_rounded,
                            size: 20,
                          ),
                          label: const Text(
                            'Marcar como realizado',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (canCancel)
                      SizedBox(
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _changeStatus(
                                    AppointmentStatus.cancelled,
                                  ),
                          icon: const Icon(
                            Icons.cancel_outlined,
                            size: 19,
                          ),
                          label: const Text('Cancelar turno'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: BorderSide(
                              color: AppColors.danger.withValues(
                                alpha: 0.45,
                              ),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (_busy)
                  Positioned.fill(
                    child: Container(
                      color: theme.colorScheme.surface.withValues(
                        alpha: 0.45,
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      ),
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

class _HeroCard extends StatelessWidget {
  final String date;
  final String time;
  final String status;
  final Color statusColor;
  final Color statusBackground;

  const _HeroCard({
    required this.date,
    required this.time,
    required this.status,
    required this.statusColor,
    required this.statusBackground,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurface
            : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 15,
                color: AppColors.accent,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  date,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: statusBackground,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            time,
            style: theme.textTheme.displaySmall?.copyWith(
              fontSize: 43,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.8,
              color: AppColors.accent,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'HORARIO DEL TURNO',
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;

  const _SectionTitle({
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.accent),
        const SizedBox(width: 9),
        Text(
          title,
          style: theme.textTheme.labelMedium?.copyWith(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;

  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurface
            : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(children: children),
    );
  }
}

class _InfoDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      color: Theme.of(context).dividerColor,
      indent: 30,
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool multiline;
  final bool emphasize;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.multiline = false,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: multiline
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: multiline
                ? const EdgeInsets.only(top: 2)
                : EdgeInsets.zero,
            child: Icon(
              icon,
              size: 19,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(width: 13),
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 13,
                fontWeight: emphasize
                    ? FontWeight.w700
                    : FontWeight.w600,
                color: emphasize
                    ? AppColors.accent
                    : theme.colorScheme.onSurface,
                height: 1.45,
              ),
              overflow:
                  multiline ? null : TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
