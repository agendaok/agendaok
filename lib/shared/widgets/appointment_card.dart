import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/currency.dart';
import '../../data/models/appointment.dart';
import '../../data/models/appointment_status.dart';

class AppointmentCard extends StatelessWidget {
  final Appointment appointment;
  final VoidCallback onTap;

  const AppointmentCard({
    super.key,
    required this.appointment,
    required this.onTap,
  });

  ({Color color, Color bg}) _statusPalette(bool isDark) {
    switch (appointment.status) {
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
              const Icon(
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