import 'package:flutter/material.dart';
import '../../../core/scheduling/time_slot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_user.dart';

class BusinessHeader extends StatelessWidget {
  final AppUser business;
  final VoidCallback? onWhatsapp;
  const BusinessHeader({super.key, required this.business, this.onWhatsapp});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final name = business.businessName.isEmpty
        ? 'Negocio'
        : business.businessName;
    final initials = name.trim().isEmpty
        ? '·'
        : name
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((s) => s.isEmpty ? '' : s[0].toUpperCase())
            .join();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.blueSoft(isDark),
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: const TextStyle(
                color: AppColors.blue,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  business.rubro.label,
                  style: theme.textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (onWhatsapp != null)
            IconButton(
              onPressed: onWhatsapp,
              icon: const Icon(
                Icons.chat_bubble_outline_rounded,
                color: AppColors.green,
                size: 22,
              ),
            ),
        ],
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text.toUpperCase(),
      style: theme.textTheme.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }
}

class SelectionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const SelectionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? (isDark
                  ? AppColors.blue.withValues(alpha: 0.22)
                  : AppColors.blue.withValues(alpha: 0.12))
              : (isDark ? AppColors.darkSurface : AppColors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.blue : theme.dividerColor,
            width: selected ? 1.2 : 1,
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.blue : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class DayChip extends StatelessWidget {
  final String day;
  final int number;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  const DayChip({
    super.key,
    required this.day,
    required this.number,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bg = disabled
        ? (isDark ? AppColors.darkSurface : AppColors.white)
        : selected
            ? (isDark
                ? AppColors.blue.withValues(alpha: 0.22)
                : AppColors.blue.withValues(alpha: 0.12))
            : (isDark ? AppColors.darkSurface : AppColors.white);
    final border =
        selected && !disabled ? AppColors.blue : theme.dividerColor;
    final fg = disabled
        ? AppColors.gray
        : selected
            ? AppColors.blue
            : theme.colorScheme.onSurface;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: disabled ? null : onTap,
      child: Container(
        width: 60,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: border,
            width: selected && !disabled ? 1.4 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              day.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: fg,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$number',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: fg,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SlotsGrid extends StatelessWidget {
  final List<TimeSlot> available;
  final TimeSlot? selected;
  final ValueChanged<TimeSlot> onSelect;

  const SlotsGrid({
    super.key,
    required this.available,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (available.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.dividerColor, width: 1),
        ),
        child: Row(
          children: [
            const Icon(Icons.event_busy_outlined,
                color: AppColors.gray, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Sin horarios disponibles para este día. Probá con otra fecha.',
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 12.5),
              ),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: available.map((s) {
        final isSelected = s == selected;
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => onSelect(s),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.blue
                  : (isDark ? AppColors.darkSurface : AppColors.white),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? AppColors.blue : theme.dividerColor,
                width: 1,
              ),
            ),
            child: Text(
              s.formatted,
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isSelected ? AppColors.white : null,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class NoScheduleCard extends StatelessWidget {
  final VoidCallback? onWhatsapp;
  const NoScheduleCard({super.key, this.onWhatsapp});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor, width: 1),
      ),
      child: Column(
        children: [
          const Icon(Icons.event_busy_outlined,
              size: 36, color: AppColors.gray),
          const SizedBox(height: 12),
          Text(
            'Este negocio no tiene horarios disponibles online',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Contactalo por WhatsApp para coordinar.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          if (onWhatsapp != null) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onWhatsapp,
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
              label: const Text('Escribir por WhatsApp'),
            ),
          ],
        ],
      ),
    );
  }
}

class BookingErrorState extends StatelessWidget {
  final String message;
  const BookingErrorState({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.gray),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}