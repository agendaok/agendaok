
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

  Color _statusColor() {
    switch (appointment.status) {
      case AppointmentStatus.pending:
        return AppColors.warning;
      case AppointmentStatus.confirmed:
        return AppColors.success;
      case AppointmentStatus.cancelled:
        return AppColors.danger;
      case AppointmentStatus.done:
        return AppColors.gray;
    }
  }

  Color _statusBackground(bool isDark) {
    switch (appointment.status) {
      case AppointmentStatus.pending:
        return AppColors.warningSoft(isDark);
      case AppointmentStatus.confirmed:
        return AppColors.greenSoft(isDark);
      case AppointmentStatus.cancelled:
        return AppColors.dangerSoft(isDark);
      case AppointmentStatus.done:
        return AppColors.graySoft(isDark);
    }
  }

  IconData _statusIcon() {
    switch (appointment.status) {
      case AppointmentStatus.pending:
        return Icons.schedule_rounded;
      case AppointmentStatus.confirmed:
        return Icons.check_circle_outline_rounded;
      case AppointmentStatus.cancelled:
        return Icons.close_rounded;
      case AppointmentStatus.done:
        return Icons.done_all_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final statusColor = _statusColor();
    final statusBackground = _statusBackground(isDark);

    final primaryText = isDark
        ? Colors.white
        : const Color(0xFF20252B);

    final secondaryText = isDark
        ? Colors.white.withValues(alpha: 0.58)
        : const Color(0xFF858C95);

    final borderColor = isDark
        ? AppColors.darkBorder
        : AppColors.lightBorder;

    final subtitleParts = <String>[];

    if (appointment.serviceName.isNotEmpty) {
      subtitleParts.add(appointment.serviceName);
    }

    if (appointment.price > 0) {
      subtitleParts.add(Currency.format(appointment.price));
    }

    final subtitle = subtitleParts.join(' · ');

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: isDark
          ? AppColors.darkSurface
          : AppColors.lightSurface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(
          color: borderColor,
          width: 0.8,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 16,
          ),
          child: Row(
            children: [
              // HORA
              SizedBox(
                width: 67,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      appointment.slot.formatted,
                      maxLines: 1,
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      width: 23,
                      height: 3,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ],
                ),
              ),

              // SEPARADOR
              Container(
                width: 1,
                height: 43,
                color: borderColor,
              ),

              const SizedBox(width: 13),

              // INFORMACIÓN
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      appointment.clientName.isEmpty
                          ? 'Sin nombre'
                          : appointment.clientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: primaryText,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.25,
                      ),
                    ),

                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: secondaryText,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // ESTADO
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: statusBackground,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _statusIcon(),
                      size: 12,
                      color: statusColor,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      appointment.status.label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 3),

              // INDICADOR
              Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: secondaryText.withValues(alpha: 0.8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
