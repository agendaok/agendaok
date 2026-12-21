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
    'Lunes', 'Martes', 'Miércoles', 'Jueves',
    'Viernes', 'Sábado', 'Domingo'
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
        if (p.id == pro!.id) {
          pro = p;
          break;
        }
      }
    }

    List<TimeSlot> initial;
    if (pro != null) {
      // IMPORTANTE: si el profesional no tiene override para ese día,
      // arrancamos VACÍO. Si arrancáramos con los slots del negocio,
      // al tocar "Generar" se mezclarían (unión) y el override quedaría
      // contaminado con los turnos del negocio.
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

  List<TimeSlot> _generate(TimeSlot from, TimeSlot to, int intervalMin) {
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
            content: Text('La hora "Hasta" debe ser mayor o igual a "Desde"')),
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
    final general = _user?.slotsForDay(widget.dayOfWeek) ?? const [];
    if (general.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('El horario general para este día está vacío')),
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
        final newSchedule = Map<int, List<TimeSlot>>.from(user.weeklySchedule);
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
                style: TextStyle(fontSize: 13, color: AppColors.gray),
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
        final newSchedule = Map<int, List<TimeSlot>>.from(user.weeklySchedule);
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
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Guardar'),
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
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    children: [
                      Text(
                        'TURNOS CONFIGURADOS (${_slots.length})',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_slots.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.dividerColor,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.access_time_rounded,
                                  size: 18, color: AppColors.gray),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _isProfessional
                                      ? 'Sin horario propio para este día. Si no guardás nada, hereda el general.'
                                      : 'Sin turnos para este día.',
                                  style: theme.textTheme.bodySmall
                                      ?.copyWith(fontSize: 12.5),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _slots
                              .map((s) => _SlotChip(
                                    slot: s,
                                    onRemove: () => _removeSlot(s),
                                  ))
                              .toList(),
                        ),

                      if (_isProfessional && hasGeneral) ...[
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _copyFromGeneral,
                            icon: const Icon(Icons.copy_all_rounded, size: 16),
                            label: const Text('Copiar del horario general'),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 0, vertical: 4),
                              minimumSize: const Size(0, 32),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 28),

                      Text(
                        'AGREGAR VARIOS DE UNA',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Elegí un rango y cada cuánto. Se generan todos los turnos de una.',
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _TimeDropdownField(
                              label: 'Desde',
                              value: _from,
                              onChanged: (v) => setState(() => _from = v),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _TimeDropdownField(
                              label: 'Hasta',
                              value: _to,
                              onChanged: (v) => setState(() => _to = v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _IntervalDropdownField(
                              value: _intervalMin,
                              onChanged: (v) =>
                                  setState(() => _intervalMin = v),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _generateRange,
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Generar'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 28),

                      Text(
                        'COPIAR',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _saving ? null : _copyToOtherDays,
                        icon: const Icon(Icons.copy_all_rounded, size: 18),
                        label: const Text('Copiar a otros días'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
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

class _SlotChip extends StatelessWidget {
  final TimeSlot slot;
  final VoidCallback onRemove;

  const _SlotChip({required this.slot, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            slot.formatted,
            style: theme.textTheme.titleSmall?.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(10),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(
                Icons.close_rounded,
                size: 16,
                color: AppColors.gray,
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
    final safeValue = _options.contains(value) ? value : _options.first;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        isDense: true,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<TimeSlot>(
          value: safeValue,
          isDense: true,
          isExpanded: true,
          items: _options
              .map((t) => DropdownMenuItem(
                    value: t,
                    child: Text(t.formatted),
                  ))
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
    15: '15 min',
    30: '30 min',
    45: '45 min',
    60: '1 hora',
    90: '1 hora 30',
    120: '2 horas',
  };

  @override
  Widget build(BuildContext context) {
    final safeValue = _options.containsKey(value) ? value : 60;
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Cada',
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        isDense: true,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: safeValue,
          isDense: true,
          isExpanded: true,
          items: _options.entries
              .map((e) => DropdownMenuItem(
                    value: e.key,
                    child: Text(e.value),
                  ))
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}