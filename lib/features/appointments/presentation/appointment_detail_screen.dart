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

  Color _statusColor(AppointmentStatus s) {
    switch (s) {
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

  String _fmtDate(DateTime d) {
    const dias = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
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
          '¿Marcar este turno como confirmado y avisar al cliente por WhatsApp?',
      AppointmentStatus.cancelled:
          '¿Cancelar este turno y avisar al cliente por WhatsApp?',
      AppointmentStatus.done:
          '¿Marcar este turno como realizado? No se avisará al cliente.',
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

    // Abrir WhatsApp si aplica y hay teléfono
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
      message: 'Esta acción no se puede deshacer. ¿Eliminar el turno?',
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
    final a = _appointment;

    if (a == null) {
      // Deep link sin extra → no podemos mostrar nada
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.pop(),
          ),
          title: const Text('Turno'),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No se encontró el turno.',
              style: TextStyle(color: AppColors.gray),
            ),
          ),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.grayDark : AppColors.grayLight;
    final statusColor = _statusColor(a.status);

    final canConfirm = a.status == AppointmentStatus.pending;
    final canCancel = a.status == AppointmentStatus.pending ||
        a.status == AppointmentStatus.confirmed;
    final canDone = a.status == AppointmentStatus.confirmed;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Turno'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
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
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                // Header con hora + estado
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor, width: 1),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _fmtDate(a.date),
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.gray,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              a.slot.formatted,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: statusColor, width: 1),
                        ),
                        child: Text(
                          a.status.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Datos del cliente
                _InfoRow(
                  icon: Icons.person_outline,
                  label: 'Cliente',
                  value: a.clientName.isEmpty ? '—' : a.clientName,
                ),
                _InfoRow(
                  icon: Icons.phone_outlined,
                  label: 'WhatsApp',
                  value: a.clientPhone.isEmpty ? '—' : a.clientPhone,
                ),
                _InfoRow(
                  icon: Icons.design_services_outlined,
                  label: 'Servicio',
                  value: a.serviceName.isEmpty ? '—' : a.serviceName,
                ),
                _InfoRow(
                  icon: Icons.attach_money,
                  label: 'Precio',
                  value: Currency.format(a.price),
                ),
                _InfoRow(
                  icon: Icons.timer_outlined,
                  label: 'Duración',
                  value: '${a.durationMin} min',
                ),

                const SizedBox(height: 24),

                // Acciones
                if (canConfirm) ...[
                  OutlinedButton.icon(
                    onPressed:
                        _busy ? null : () => _changeStatus(AppointmentStatus.confirmed),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Confirmar turno'),
                  ),
                  const SizedBox(height: 10),
                ],
                if (canDone) ...[
                  ElevatedButton.icon(
                    onPressed:
                        _busy ? null : () => _changeStatus(AppointmentStatus.done),
                    icon: const Icon(Icons.done_all),
                    label: const Text('Marcar como realizado'),
                  ),
                  const SizedBox(height: 10),
                ],
                if (canCancel)
                  TextButton.icon(
                    onPressed:
                        _busy ? null : () => _changeStatus(AppointmentStatus.cancelled),
                    icon: const Icon(Icons.cancel_outlined,
                        color: AppColors.danger),
                    label: const Text(
                      'Cancelar turno',
                      style: TextStyle(color: AppColors.danger),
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

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.gray),
          const SizedBox(width: 12),
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.gray),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}