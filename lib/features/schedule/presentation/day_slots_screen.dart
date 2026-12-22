
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/scheduling/time_slot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/professional.dart';
import '../../../data/repositories/repositories.dart';

class DayScheduleArgs {
  final int dayOfWeek;
  final Professional? professional;

  const DayScheduleArgs({
    required this.dayOfWeek,
    this.professional,
  });
}

class DaySlotsScreen extends StatefulWidget {
  final int dayOfWeek;
  final Professional? professional;

  const DaySlotsScreen({
    super.key,
    required this.dayOfWeek,
    this.professional,
  });

  @override
  State<DaySlotsScreen> createState() => _DaySlotsScreenState();
}

class _DaySlotsScreenState extends State<DaySlotsScreen> {
  AppUser? _user;
  Professional? _professional;
  List<TimeSlot> _slots = [];
  bool _loading = true;
  bool _saving = false;
  bool _hasChanges = false;

  TimeSlot _from = const TimeSlot(10, 0);
  TimeSlot _to = const TimeSlot(19, 0);
  int _intervalMin = 60;

  static const _dayNames = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  String get _dayName => _dayNames[widget.dayOfWeek - 1];

  bool get _isProfessional => widget.professional != null;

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

    List<TimeSlot> initial;

    if (pro != null) {
      // Si no existe override, comenzamos vacío.
      // Así evitamos mezclar los horarios generales
      // al generar un horario propio.
      initial = pro.weeklySchedule?[widget.dayOfWeek] ?? const [];
    } else {
      initial = u?.slotsForDay(widget.dayOfWeek) ?? const [];
    }

    initial = [...initial]
      ..sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay));

    if (!mounted) return;

    setState(() {
      _user = u;
      _professional = pro;
      _slots = initial;
      _loading = false;
    });
  }

  List<TimeSlot> _generate(
    TimeSlot from,
    TimeSlot to,
    int intervalMin,
  ) {
    final result = <TimeSlot>[];
    final start = from.minutesOfDay;
    final end = to.minutesOfDay;

    if (end < start) return result;

    var cur = start;

    while (cur <= end) {
      result.add(TimeSlot(cur ~/ 60, cur % 60));
      cur += intervalMin;
    }

    return result;
  }

  void _generateRange() {
    if (_to.minutesOfDay < _from.minutesOfDay) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La hora "Hasta" debe ser mayor o igual a "Desde"',
          ),
        ),
      );
      return;
    }

    final newSlots = _generate(_from, _to, _intervalMin);

    if (newSlots.isEmpty) return;

    final merged = {..._slots, ...newSlots}.toList()
      ..sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay));

    setState(() {
      _slots = merged;
      _hasChanges = true;
    });
  }

  void _removeSlot(TimeSlot s) {
    setState(() {
      _slots.remove(s);
      _hasChanges = true;
    });
  }

  void _copyFromGeneral() {
    final general =
        _user?.slotsForDay(widget.dayOfWeek) ?? const [];

    if (general.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'El horario general para este día está vacío',
          ),
        ),
      );
      return;
    }

    setState(() {
      _slots = [...general]
        ..sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay));
      _hasChanges = true;
    });
  }

  Future<void> _save({bool popAfter = true}) async {
    final user = _user;

    if (user == null || _saving) return;

    setState(() => _saving = true);

    try {
      final pro = _professional;

      if (pro == null) {
        final newSchedule =
            Map<int, List<TimeSlot>>.from(user.weeklySchedule);

        if (_slots.isEmpty) {
          newSchedule.remove(widget.dayOfWeek);
        } else {
          newSchedule[widget.dayOfWeek] = [..._slots];
        }

        await Repositories.user()
            .save(user.copyWith(weeklySchedule: newSchedule));
      } else {
        final newSchedule =
            Map<int, List<TimeSlot>>.from(pro.weeklySchedule ?? {});

        newSchedule[widget.dayOfWeek] = [..._slots];

        await Repositories.professional()
            .upsert(pro.copyWith(weeklySchedule: newSchedule));
      }

      if (popAfter && mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _copyToOtherDays() async {
    final selected = <int>{};

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Copiar a otros días'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Se copiarán los mismos turnos a los días elegidos.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.gray,
                ),
              ),
              const SizedBox(height: 8),
              for (var day = 1; day <= 7; day++)
                if (day != widget.dayOfWeek)
                  CheckboxListTile(
                    value: selected.contains(day),
                    onChanged: (v) => setDlg(() {
                      if (v == true) {
                        selected.add(day);
                      } else {
                        selected.remove(day);
                      }
                    }),
                    title: Text(_dayNames[day - 1]),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.of(ctx).pop(true),
              child: const Text(
                'Copiar',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );

    if (ok != true || selected.isEmpty) return;

    final user = _user;
    if (user == null) return;

    setState(() => _saving = true);

    try {
      final pro = _professional;

      if (pro == null) {
        final newSchedule =
            Map<int, List<TimeSlot>>.from(user.weeklySchedule);

        if (_slots.isEmpty) {
          newSchedule.remove(widget.dayOfWeek);
        } else {
          newSchedule[widget.dayOfWeek] = [..._slots];
        }

        for (final day in selected) {
          if (_slots.isEmpty) {
            newSchedule.remove(day);
          } else {
            newSchedule[day] = [..._slots];
          }
        }

        await Repositories.user()
            .save(user.copyWith(weeklySchedule: newSchedule));
      } else {
        final newSchedule =
            Map<int, List<TimeSlot>>.from(pro.weeklySchedule ?? {});

        newSchedule[widget.dayOfWeek] = [..._slots];

        for (final day in selected) {
          newSchedule[day] = [..._slots];
        }

        await Repositories.professional()
            .upsert(pro.copyWith(weeklySchedule: newSchedule));
      }

      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pro = _professional;

    final title = (_isProfessional && pro != null)
        ? '$_dayName · ${pro.name}'
        : _dayName;

    final hasGeneral =
        (_user?.slotsForDay(widget.dayOfWeek) ?? const []).isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(title),
        actions: [
          TextButton(
            onPressed: (!_hasChanges || _saving) ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'Guardar',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          const SizedBox(width: 8),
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
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                    children: [
                      // Encabezado
                      _DayIntro(
                        dayName: _dayName,
                        professionalName:
                            _isProfessional ? pro?.name : null,
                      ),

                      const SizedBox(height: 26),

                      // Horarios configurados
                      _SectionHeader(
                        title: 'TURNOS CONFIGURADOS',
                        trailing: '${_slots.length}',
                      ),

                      const SizedBox(height: 12),

                      if (_slots.isEmpty)
                        _EmptySlots(
                          isProfessional: _isProfessional,
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(17),
                            border: Border.all(
                              color: theme.dividerColor,
                            ),
                          ),
                          child: Wrap(
                            spacing: 9,
                            runSpacing: 9,
                            children: _slots
                                .map(
                                  (s) => _SlotChip(
                                    slot: s,
                                    onRemove: () => _removeSlot(s),
                                  ),
                                )
                                .toList(),
                          ),
                        ),

                      if (_isProfessional && hasGeneral) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _copyFromGeneral,
                            icon: const Icon(
                              Icons.copy_all_rounded,
                              size: 17,
                            ),
                            label: const Text(
                              'Copiar del horario general',
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.accent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 0,
                                vertical: 5,
                              ),
                              minimumSize: const Size(0, 36),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 30),

                      // Generación automática
                      const _SectionHeader(
                        title: 'GENERAR HORARIOS',
                        trailing: 'AUTOMÁTICO',
                      ),

                      const SizedBox(height: 6),

                      Text(
                        'Elegí un rango de horas y el intervalo entre cada turno.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          height: 1.5,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),

                      const SizedBox(height: 16),

                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(
                            color: theme.dividerColor,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _TimeDropdownField(
                                    label: 'Desde',
                                    value: _from,
                                    onChanged: (v) {
                                      setState(() => _from = v);
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _TimeDropdownField(
                                    label: 'Hasta',
                                    value: _to,
                                    onChanged: (v) {
                                      setState(() => _to = v);
                                    },
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 13),

                            _IntervalDropdownField(
                              value: _intervalMin,
                              onChanged: (v) {
                                setState(() => _intervalMin = v);
                              },
                            ),

                            const SizedBox(height: 16),

                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: _generateRange,
                                icon: const Icon(
                                  Icons.add_rounded,
                                  size: 19,
                                ),
                                label: const Text(
                                  'Generar horarios',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.accent,
                                  foregroundColor: AppColors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 30),

                      // Copiar a otros días
                      const _SectionHeader(
                        title: 'REUTILIZAR HORARIOS',
                      ),

                      const SizedBox(height: 12),

                      Material(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          onTap: _saving ? null : _copyToOtherDays,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: theme.dividerColor,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 43,
                                  height: 43,
                                  decoration: BoxDecoration(
                                    color: AppColors.accent.withValues(
                                      alpha: 0.10,
                                    ),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: const Icon(
                                    Icons.copy_all_rounded,
                                    color: AppColors.accent,
                                    size: 21,
                                  ),
                                ),
                                const SizedBox(width: 13),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Copiar a otros días',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Aplicar estos mismos turnos a otros días de la semana.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          fontSize: 11.5,
                                          height: 1.4,
                                          color: theme.colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: theme.colorScheme
                                      .onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      Center(
                        child: Text(
                          'Recordá guardar los cambios para aplicarlos.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: theme.colorScheme.onSurfaceVariant,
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

// ─────────────────────────────────────────────
// COMPONENTES VISUALES
// ─────────────────────────────────────────────

class _DayIntro extends StatelessWidget {
  final String dayName;
  final String? professionalName;

  const _DayIntro({
    required this.dayName,
    this.professionalName,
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
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.access_time_rounded,
              color: AppColors.accent,
              size: 23,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dayName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  professionalName == null
                      ? 'Configurá los turnos disponibles para este día.'
                      : 'Configuración individual de $professionalName.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.4,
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

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;

  const _SectionHeader({
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.labelMedium?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.accent,
              letterSpacing: 0.5,
            ),
          ),
      ],
    );
  }
}

class _EmptySlots extends StatelessWidget {
  final bool isProfessional;

  const _EmptySlots({
    required this.isProfessional,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.dividerColor,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.event_busy_outlined,
            size: 21,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isProfessional
                  ? 'Sin horario propio para este día. Si no guardás nada, hereda el general.'
                  : 'Todavía no hay turnos configurados para este día.',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                height: 1.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotChip extends StatelessWidget {
  final TimeSlot slot;
  final VoidCallback onRemove;

  const _SlotChip({
    required this.slot,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(13, 8, 5, 8),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.20),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.access_time_rounded,
            size: 14,
            color: AppColors.accent,
          ),
          const SizedBox(width: 6),
          Text(
            slot.formatted,
            style: theme.textTheme.titleSmall?.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(width: 5),
          InkWell(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Icon(
                Icons.close_rounded,
                size: 15,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeDropdownField extends StatelessWidget {
  final String label;
  final TimeSlot value;
  final ValueChanged<TimeSlot> onChanged;

  const _TimeDropdownField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  static final List<TimeSlot> _options = () {
    final list = <TimeSlot>[];

    for (var h = 6; h <= 23; h++) {
      list.add(TimeSlot(h, 0));
      list.add(TimeSlot(h, 30));
    }

    return list;
  }();

  @override
  Widget build(BuildContext context) {
    final safeValue =
        _options.contains(value) ? value : _options.first;

    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 4,
        ),
        isDense: true,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<TimeSlot>(
          value: safeValue,
          isDense: true,
          isExpanded: true,
          items: _options
              .map(
                (t) => DropdownMenuItem(
                  value: t,
                  child: Text(t.formatted),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class _IntervalDropdownField extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const _IntervalDropdownField({
    required this.value,
    required this.onChanged,
  });

  static const _options = <int, String>{
    15: '15 minutos',
    30: '30 minutos',
    45: '45 minutos',
    60: '1 hora',
    90: '1 hora 30',
    120: '2 horas',
  };

  @override
  Widget build(BuildContext context) {
    final safeValue = _options.containsKey(value) ? value : 60;

    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Intervalo entre turnos',
        contentPadding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 4,
        ),
        isDense: true,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: safeValue,
          isDense: true,
          isExpanded: true,
          items: _options.entries
              .map(
                (e) => DropdownMenuItem(
                  value: e.key,
                  child: Text(e.value),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}
