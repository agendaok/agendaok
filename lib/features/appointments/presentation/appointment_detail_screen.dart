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

class _AppointmentDetailScreenState extends State<AppointmentDetailScreen> {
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
    final u = await Repositories.user().get();
    if (!mounted) return;
    setState(() => _user = u);
  }

  ({Color color, Color bg}) _palette(AppointmentStatus s, bool isDark) {
    switch (s) {
      case AppointmentStatus.pending:
        return (color: AppColors.warning, bg: AppColors.warningSoft(isDark));
      case AppointmentStatus.confirmed:
        return (color: AppColors.green, bg: AppColors.greenSoft(isDark));
      case AppointmentStatus.cancelled:
        return (color: AppColors.danger, bg: AppColors.dangerSoft(isDark));
      case AppointmentStatus.done:
        return (color: AppColors.gray, bg: AppColors.graySoft(isDark));
    }
  }

  String _fmtDate(DateTime d) {
    const dias = [
      'Lunes', 'Martes', 'Miércoles', 'Jueves',
      'Viernes', 'Sábado', 'Domingo'
    ];
    const meses = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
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
                color: confirmColor ?? AppColors.blue,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  Future<void> _changeStatus(AppointmentStatus newStatus) async {
    final a = _appointment;
    if (a == null || _busy) return;

    final labels = {
      AppointmentStatus.confirmed: 'Confirmar turno',
      AppointmentStatus.cancelled: 'Cancelar turno',
      AppointmentStatus.done: 'Marcar como realizado',
    };
    final messages = {
      AppointmentStatus.confirmed:
          '¿Confirmar el turno y avisar al cliente por WhatsApp?',
      AppointmentStatus.cancelled:
          '¿Cancelar el turno y avisar al cliente por WhatsApp?',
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
              ? AppColors.green
              : AppColors.blue),
    );
    if (!ok) return;

    setState(() => _busy = true);
    await Repositories.appointment().updateStatus(a.id, newStatus);
    final updated = a.copyWith(status: newStatus);
    if (!mounted) return;
    setState(() {
      _appointment = updated;
      _busy = false;
    });

    if (newStatus != AppointmentStatus.done &&
        updated.clientPhone.trim().isNotEmpty) {
      final businessName = _user?.businessName.isNotEmpty == true
          ? _user!.businessName
          : 'AGENDA OK';
      final message = MessageTemplates.forStatus(
        status: newStatus,
        clientName: updated.clientName,
        businessName: businessName,
        dateFormatted: _fmtDate(updated.date),
        timeFormatted: updated.slot.formatted,
        serviceName: updated.serviceName,
      );
      final opened = await WhatsAppLauncher.open(
        phone: updated.clientPhone,
        message: message,
      );
      if (!mounted) return;
      if (!opened) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo abrir WhatsApp. Revisá el número.'),
          ),
        );
      }
    } else if (newStatus == AppointmentStatus.done) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Turno marcado como realizado')),
      );
    }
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
    await Repositories.appointment().delete(a.id);
    if (!mounted) return;
    context.pop();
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
    final canCancel = a.status == AppointmentStatus.pending ||
        a.status == AppointmentStatus.confirmed;
    final canDone = a.status == AppointmentStatus.confirmed;

    final hasServiceSection = a.serviceName.isNotEmpty || a.price > 0;
    final hasExtras = (a.visitType?.isNotEmpty == true) ||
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
        title: const Text('Turno'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            color: AppColors.danger,
            onPressed: _busy ? null : _delete,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.dividerColor, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _fmtDate(a.date),
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: p.bg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              a.status.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: p.color,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        a.slot.formatted,
                        style: theme.textTheme.displaySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Cliente
                const _SectionTitle('Cliente'),
                const SizedBox(height: 8),
                _InfoRow(
                  icon: Icons.person_outline_rounded,
                  label: 'Nombre',
                  value: a.clientName.isEmpty ? '—' : a.clientName,
                ),
                _InfoRow(
                  icon: Icons.phone_outlined,
                  label: 'WhatsApp',
                  value: a.clientPhone.isEmpty ? '—' : a.clientPhone,
                ),

                // Servicio (dinámico)
                if (hasServiceSection) ...[
                  const SizedBox(height: 20),
                  _SectionTitle(
                    (vocab?.serviceLabel ?? 'Servicio').toUpperCase(),
                  ),
                  const SizedBox(height: 8),
                  if (a.serviceName.isNotEmpty)
                    _InfoRow(
                      icon: Icons.design_services_outlined,
                      label: 'Detalle',
                      value: a.serviceName,
                    ),
                  if (a.price > 0)
                    _InfoRow(
                      icon: Icons.attach_money_rounded,
                      label: 'Precio',
                      value: Currency.format(a.price),
                    ),
                ],

                // Extras (dinámicos)
                if (hasExtras) ...[
                  const SizedBox(height: 20),
                  const _SectionTitle('Detalles'),
                  const SizedBox(height: 8),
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
                      icon: Icons.notes_rounded,
                      label: vocab?.notesLabel ?? 'Notas',
                      value: a.notes!,
                      multiline: true,
                    ),
                ],

                const SizedBox(height: 28),

                // Acciones
                if (canConfirm) ...[
                  ElevatedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _changeStatus(AppointmentStatus.confirmed),
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: const Text('Confirmar turno'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.blue,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (canDone) ...[
                  ElevatedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _changeStatus(AppointmentStatus.done),
                    icon: const Icon(Icons.done_all_rounded, size: 20),
                    label: const Text('Marcar como realizado'),
                  ),
                  const SizedBox(height: 10),
                ],
                if (canCancel)
                  TextButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _changeStatus(AppointmentStatus.cancelled),
                    icon: const Icon(Icons.cancel_outlined,
                        color: AppColors.danger, size: 20),
                    label: const Text(
                      'Cancelar turno',
                      style: TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600),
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

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool multiline;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.multiline = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: multiline
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: multiline
                ? const EdgeInsets.only(top: 2)
                : EdgeInsets.zero,
            child: Icon(icon, size: 18, color: AppColors.gray),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: theme.textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w500),
              overflow: multiline ? null : TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}