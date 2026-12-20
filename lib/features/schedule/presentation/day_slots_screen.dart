import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/scheduling/time_slot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_user.dart';
import '../../../data/repositories/repositories.dart';

class DaySlotsScreen extends StatefulWidget {
  final int dayOfWeek; // 1 = Lunes ... 7 = Domingo

  const DaySlotsScreen({super.key, required this.dayOfWeek});

  @override
  State<DaySlotsScreen> createState() => _DaySlotsScreenState();
}

class _DaySlotsScreenState extends State<DaySlotsScreen> {
  AppUser? _user;
  List<TimeSlot> _slots = [];
  bool _loading = true;
  bool _hasChanges = false;
  bool _saving = false;

  static const _dayNames = [
    'Lunes', 'Martes', 'Miércoles', 'Jueves',
    'Viernes', 'Sábado', 'Domingo'
  ];

  String get _dayName => _dayNames[widget.dayOfWeek - 1];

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
      _slots = [...(u?.slotsForDay(widget.dayOfWeek) ?? const [])];
      _loading = false;
    });
  }

  Future<void> _addSlot() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;

    final newSlot = TimeSlot(picked.hour, picked.minute);
    if (_slots.contains(newSlot)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ese horario ya está cargado')),
      );
      return;
    }

    setState(() {
      _slots.add(newSlot);
      _slots.sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay));
      _hasChanges = true;
    });
  }

  void _removeSlot(TimeSlot slot) {
    setState(() {
      _slots.remove(slot);
      _hasChanges = true;
    });
  }

  Future<void> _save() async {
    final user = _user;
    if (user == null || _saving) return;

    setState(() => _saving = true);

    final newSchedule = Map<int, List<TimeSlot>>.from(user.weeklySchedule);
    if (_slots.isEmpty) {
      newSchedule.remove(widget.dayOfWeek);
    } else {
      newSchedule[widget.dayOfWeek] = [..._slots];
    }

    final updated = user.copyWith(weeklySchedule: newSchedule);
    await Repositories.user().save(updated);

    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(_dayName),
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
                  child: Column(
                    children: [
                      Expanded(
                        child: _slots.isEmpty
                            ? _Empty(onAdd: _addSlot)
                            : ListView(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 16, 20, 20),
                                children: [
                                  Text(
                                    '${_slots.length} horario${_slots.length == 1 ? '' : 's'} configurado${_slots.length == 1 ? '' : 's'}',
                                    style: theme.textTheme.bodySmall
                                        ?.copyWith(fontSize: 13),
                                  ),
                                  const SizedBox(height: 16),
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
                                  const SizedBox(height: 24),
                                  OutlinedButton.icon(
                                    onPressed: _addSlot,
                                    icon: const Icon(Icons.add_rounded,
                                        size: 18),
                                    label: const Text('Añadir horario'),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 44),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 18, vertical: 10),
                                    ),
                                  ),
                                ],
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

class _Empty extends StatelessWidget {
  final VoidCallback onAdd;
  const _Empty({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      children: [
        const SizedBox(height: 60),
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color:
                  isDark ? AppColors.blueSoft(true) : AppColors.blueSoft(false),
            ),
            child: const Icon(
              Icons.access_time_rounded,
              size: 32,
              color: AppColors.blue,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Sin horarios para este día',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          'Añadí uno o varios horarios para que estén disponibles al agendar.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 24),
        Center(
          child: OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Añadir horario'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
          ),
        ),
      ],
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