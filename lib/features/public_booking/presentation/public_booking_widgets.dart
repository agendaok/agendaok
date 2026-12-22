
import 'package:flutter/material.dart';

import '../../../core/scheduling/time_slot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_user.dart';

const Color _bookingAccent = Color(0xFF526B85);

class BusinessHeader extends StatelessWidget {
  final AppUser business;
  final VoidCallback? onWhatsapp;

  const BusinessHeader({
    super.key,
    required this.business,
    this.onWhatsapp,
  });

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

    final surface = isDark
        ? const Color(0xFF191D22)
        : Colors.white;

    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE8EBEF);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: _bookingAccent.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(18),
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: const TextStyle(
                color: _bookingAccent,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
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
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: isDark
                        ? const Color(0xFFF1F3F5)
                        : const Color(0xFF20252B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Text(
                  business.rubro.label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: isDark
                        ? const Color(0xFF9BA4AE)
                        : const Color(0xFF7D8792),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (onWhatsapp != null) ...[
            const SizedBox(width: 8),
            Material(
              color: const Color(0xFF6D9B83).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: onWhatsapp,
                child: const SizedBox(
                  width: 43,
                  height: 43,
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: Color(0xFF6D9B83),
                    size: 21,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;

  const SectionLabel(
    this.text, {
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Text(
      text,
      style: TextStyle(
        color: isDark
            ? const Color(0xFFF1F3F5)
            : const Color(0xFF20252B),
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.15,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final background = selected
        ? _bookingAccent.withValues(alpha: isDark ? 0.24 : 0.11)
        : isDark
            ? const Color(0xFF222830)
            : const Color(0xFFF9FAFB);

    final border = selected
        ? _bookingAccent
        : isDark
            ? Colors.white.withValues(alpha: 0.09)
            : const Color(0xFFE8EBEF);

    final foreground = selected
        ? _bookingAccent
        : isDark
            ? const Color(0xFFE2E6EA)
            : const Color(0xFF4C5661);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: border,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(
                  Icons.check_circle_rounded,
                  color: _bookingAccent,
                  size: 15,
                ),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 12.5,
                  fontWeight:
                      selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final background = selected && !disabled
        ? _bookingAccent
        : isDark
            ? const Color(0xFF191D22)
            : Colors.white;

    final border = selected && !disabled
        ? _bookingAccent
        : isDark
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFFE8EBEF);

    final foreground = disabled
        ? (isDark
            ? const Color(0xFF555E68)
            : const Color(0xFFB8C0C8))
        : selected
            ? Colors.white
            : isDark
                ? const Color(0xFFE2E6EA)
                : const Color(0xFF4C5661);

    return Opacity(
      opacity: disabled ? 0.55 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: disabled ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 62,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: border,
                width: selected && !disabled ? 1.3 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  day.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: foreground,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (available.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF222830)
              : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.07)
                : const Color(0xFFE8EBEF),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFB58A56).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.event_busy_outlined,
                color: Color(0xFFB58A56),
                size: 19,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                'Sin horarios disponibles para este día. Probá con otra fecha.',
                style: TextStyle(
                  color: isDark
                      ? const Color(0xFFB0B8C1)
                      : const Color(0xFF737E89),
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 9,
      children: available.map((s) {
        final isSelected = s == selected;

        final background = isSelected
            ? _bookingAccent
            : isDark
                ? const Color(0xFF222830)
                : const Color(0xFFF9FAFB);

        final border = isSelected
            ? _bookingAccent
            : isDark
                ? Colors.white.withValues(alpha: 0.08)
                : const Color(0xFFE8EBEF);

        final foreground = isSelected
            ? Colors.white
            : isDark
                ? const Color(0xFFE2E6EA)
                : const Color(0xFF4C5661);

        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onSelect(s),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: border,
                  width: isSelected ? 1.2 : 1,
                ),
              ),
              child: Text(
                s.formatted,
                style: TextStyle(
                  color: foreground,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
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

  const NoScheduleCard({
    super.key,
    this.onWhatsapp,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final surface = isDark
        ? const Color(0xFF191D22)
        : Colors.white;

    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE8EBEF);

    final primary = isDark
        ? const Color(0xFFF1F3F5)
        : const Color(0xFF20252B);

    final secondary = isDark
        ? const Color(0xFF9BA4AE)
        : const Color(0xFF7D8792);

    return Container(
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: _bookingAccent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(21),
            ),
            child: const Icon(
              Icons.calendar_month_outlined,
              color: _bookingAccent,
              size: 29,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Agendamiento online no disponible',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: primary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Este negocio todavía no tiene horarios configurados para reservas online.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: secondary,
              fontSize: 12.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Podés contactarlo directamente para coordinar.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: secondary,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          if (onWhatsapp != null) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: onWhatsapp,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6D9B83),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                icon: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 18,
                ),
                label: const Text(
                  'Escribir por WhatsApp',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class BookingErrorState extends StatelessWidget {
  final String message;

  const BookingErrorState({
    super.key,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final primary = isDark
        ? const Color(0xFFF1F3F5)
        : const Color(0xFF20252B);

    final secondary = isDark
        ? const Color(0xFF9BA4AE)
        : const Color(0xFF7D8792);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: const Color(0xFFB58A56).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 34,
                color: Color(0xFFB58A56),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No pudimos abrir esta página',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: primary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: secondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
