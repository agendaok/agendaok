
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/scheduling/time_slot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/professional.dart';
import '../../../data/repositories/repositories.dart';
import 'day_slots_screen.dart';

class ScheduleScreen extends StatefulWidget {
  final Professional? professional;

  const ScheduleScreen({super.key, this.professional});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  AppUser? _user;
  Professional? _professional;
  bool _loading = true;

  static const _dayNames = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await Repositories.user().get();

    Professional? pro = widget.professional;

    if (pro != null) {
      final all = await Repositories.professional().getAll();

      for (final p in all) {
        if (p.id == pro?.id) {
          pro = p;
          break;
        }
      }
    }

    if (!mounted) return;

    setState(() {
      _user = u;
      _professional = pro;
      _loading = false;
    });
  }

  bool _hasOverride(int day) {
    final pro = _professional;
    if (pro == null) return false;
    return pro.weeklySchedule?[day] != null;
  }

  List<TimeSlot> _effective(int day) {
    final u = _user;
    if (u == null) return const [];

    final pro = _professional;

    if (pro != null) {
      final override = pro.weeklySchedule?[day];
      if (override != null) return override;
    }

    return u.slotsForDay(day);
  }

  Future<void> _openDay(int day) async {
    await context.push(
      '/schedule/day',
      extra: DayScheduleArgs(
        dayOfWeek: day,
        professional: _professional,
      ),
    );

    if (mounted) _load();
  }

  Future<void> _resetToGeneral() async {
    final pro = _professional;
    if (pro == null) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Usar horario general'),
        content: const Text(
          'Se va a borrar el horario propio de este profesional y va a usar el horario general del negocio. ¿Continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Sí, usar general',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (ok != true) return;

    await Repositories.professional()
        .upsert(pro.copyWith(clearSchedule: true));

    if (mounted) _load();
  }

  String _summary(List<TimeSlot> slots) {
    if (slots.isEmpty) return 'Sin horarios';
    if (slots.length == 1) return '1 horario · ${slots.first.formatted}';

    final sorted = [...slots]
      ..sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay));

    int? interval;
    bool same = true;

    for (var i = 1; i < sorted.length; i++) {
      final diff =
          sorted[i].minutesOfDay - sorted[i - 1].minutesOfDay;

      if (interval == null) {
        interval = diff;
      } else if (interval != diff) {
        same = false;
        break;
      }
    }

    if (same) {
      return '${slots.length} horarios · ${sorted.first.formatted} a ${sorted.last.formatted}';
    }

    return '${slots.length} horarios';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final pro = _professional;

    final title = pro == null ? 'Horarios' : 'Horario de ${pro.name}';
    final isCustom = pro != null && pro.weeklySchedule != null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(title),
        actions: [
          if (isCustom)
            TextButton(
              onPressed: _resetToGeneral,
              child: const Text(
                'Usar general',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
                    children: [
                      _ScheduleIntro(
                        title: pro == null
                            ? 'Tu disponibilidad'
                            : 'Disponibilidad de ${pro.name}',
                        description: pro == null
                            ? 'Configurá los horarios en los que tu negocio recibe agendamientos.'
                            : isCustom
                                ? 'Este profesional tiene horarios propios. Los días sin personalización utilizan el horario general.'
                                : 'Este profesional utiliza los horarios generales del negocio. Podés personalizar cada día.',
                      ),

                      const SizedBox(height: 24),

                      Row(
                        children: [
                          Text(
                            'DÍAS DE LA SEMANA',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '7 días',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      for (var day = 1; day <= 7; day++) ...[
                        _DayRow(
                          dayName: _dayNames[day - 1],
                          summary: _summary(_effective(day)),
                          hasSlots: _effective(day).isNotEmpty,
                          inherited: pro != null &&
                              pro.weeklySchedule != null &&
                              !_hasOverride(day),
                          onTap: () => _openDay(day),
                        ),
                        if (day < 7) const SizedBox(height: 10),
                      ],

                      const SizedBox(height: 18),

                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: theme.dividerColor,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: AppColors.accent,
                              size: 19,
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                'Los días sin horarios configurados no estarán disponibles para nuevos agendamientos.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  height: 1.5,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (pro != null && isCustom) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(
                              Icons.layers_outlined,
                              size: 16,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Los días marcados como General heredan el horario del negocio.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11,
                                  height: 1.4,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _ScheduleIntro extends StatelessWidget {
  final String title;
  final String description;

  const _ScheduleIntro({
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.13),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.calendar_month_outlined,
              color: AppColors.accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  final String dayName;
  final String summary;
  final bool hasSlots;
  final bool inherited;
  final VoidCallback onTap;

  const _DayRow({
    required this.dayName,
    required this.summary,
    required this.hasSlots,
    required this.inherited,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final surface = theme.colorScheme.surface;
    final muted = theme.colorScheme.onSurfaceVariant;

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 15,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.dividerColor,
              width: 0.8,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: hasSlots
                      ? AppColors.accent.withValues(alpha: 0.10)
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.04)
                          : Colors.black.withValues(alpha: 0.035)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: hasSlots ? AppColors.accent : muted,
                ),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dayName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      inherited ? 'General · $summary' : summary,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        color: muted,
                        fontWeight:
                            hasSlots ? FontWeight.w500 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),

              if (hasSlots)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.success,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Activo',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Text(
                  'Inactivo',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: muted,
                  ),
                ),

              const SizedBox(width: 7),

              Icon(
                Icons.chevron_right_rounded,
                color: muted,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
