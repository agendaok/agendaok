import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/scheduling/time_slot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_user.dart';
import '../../../data/repositories/repositories.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  AppUser? _user;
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
    if (!mounted) return;
    setState(() {
      _user = u;
      _loading = false;
    });
  }

  Future<void> _openDay(int dayOfWeek) async {
    await context.push('/schedule/day', extra: dayOfWeek);
    if (mounted) _load();
  }

  String _summary(List<TimeSlot> slots) {
    if (slots.isEmpty) return 'Sin horarios';
    if (slots.length == 1) return '1 horario · ${slots.first.formatted}';
    final sorted = [...slots]
      ..sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay));
    int? interval;
    for (var i = 1; i < sorted.length; i++) {
      final diff = sorted[i].minutesOfDay - sorted[i - 1].minutesOfDay;
      if (interval == null) {
        interval = diff;
      } else if (interval != diff) {
        return '${slots.length} horarios';
      }
    }
    return '${slots.length} horarios · ${sorted.first.formatted} a ${sorted.last.formatted}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = _user;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Horarios'),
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
                        'Elegí qué horarios ofrecés cada día. Si un día queda vacío, no estará disponible para agendar.',
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                      ),
                      const SizedBox(height: 20),
                      for (var day = 1; day <= 7; day++) ...[
                        _DayRow(
                          dayName: _dayNames[day - 1],
                          summary: _summary(user?.slotsForDay(day) ?? const []),
                          hasSlots: (user?.slotsForDay(day) ?? const []).isNotEmpty,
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
  final VoidCallback onTap;

  const _DayRow({
    required this.dayName,
    required this.summary,
    required this.hasSlots,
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
                      summary,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: hasSlots ? AppColors.gray : AppColors.gray,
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