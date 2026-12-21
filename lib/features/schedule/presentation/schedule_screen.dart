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
    'Lunes', 'Martes', 'Miércoles', 'Jueves',
    'Viernes', 'Sábado', 'Domingo'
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
        if (p.id == pro!.id) {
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
      extra: DayScheduleArgs(dayOfWeek: day, professional: _professional),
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
      final diff = sorted[i].minutesOfDay - sorted[i - 1].minutesOfDay;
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
                style: TextStyle(fontSize: 13),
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
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      Text(
                        pro == null
                            ? 'Elegí qué horarios ofrecés cada día. Si un día queda vacío, no estará disponible para agendar.'
                            : (isCustom
                                ? 'Horario propio de ${pro.name}. Los días sin override usan el horario general del negocio.'
                                : '${pro.name} todavía usa el horario general del negocio. Tocá un día para personalizarlo.'),
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                      ),
                      const SizedBox(height: 20),
                      for (var day = 1; day <= 7; day++) ...[
                        _DayRow(
                          dayName: _dayNames[day - 1],
                          summary: _summary(_effective(day)),
                          hasSlots: _effective(day).isNotEmpty,
                          inherited:
                              pro != null && pro.weeklySchedule != null && !_hasOverride(day),
                          onTap: () => _openDay(day),
                        ),
                        if (day < 7) const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
              ),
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
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dayName,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      inherited ? 'General · $summary' : summary,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.gray,
                        fontWeight:
                            hasSlots ? FontWeight.w500 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasSlots)
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.green,
                  ),
                ),
              const SizedBox(width: 8),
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