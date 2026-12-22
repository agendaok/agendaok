
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/appointment.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/appointment_card.dart';

enum _Filter { all, today, upcoming, past }

class AgendaListScreen extends StatefulWidget {
  const AgendaListScreen({super.key});

  @override
  State<AgendaListScreen> createState() => _AgendaListScreenState();
}

class _AgendaListScreenState extends State<AgendaListScreen> {
  _Filter _filter = _Filter.upcoming;
  late Future<List<Appointment>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Appointment>> _load() async {
    return Repositories.appointment().getAll();
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  Future<void> _openDetail(Appointment a) async {
    await context.push('/appointment', extra: a);
    if (mounted) _refresh();
  }

  Future<void> _openNew() async {
    await context.push('/new-appointment');
    if (mounted) _refresh();
  }

  List<Appointment> _applyFilter(List<Appointment> all) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    switch (_filter) {
      case _Filter.all:
        return all;
      case _Filter.today:
        return all.where((a) => a.dateOnly == todayDate).toList();
      case _Filter.upcoming:
        return all.where((a) => !a.dateOnly.isBefore(todayDate)).toList();
      case _Filter.past:
        return all.where((a) => a.dateOnly.isBefore(todayDate)).toList();
    }
  }

  List<({DateTime date, List<Appointment> items})> _groupByDate(
    List<Appointment> list,
  ) {
    final map = <DateTime, List<Appointment>>{};

    for (final a in list) {
      map.putIfAbsent(a.dateOnly, () => []).add(a);
    }

    final dates = map.keys.toList();

    switch (_filter) {
      case _Filter.upcoming:
        dates.sort();
        break;
      case _Filter.past:
        dates.sort((a, b) => b.compareTo(a));
        break;
      case _Filter.all:
        dates.sort((a, b) => b.compareTo(a));
        break;
      case _Filter.today:
        dates.sort();
        break;
    }

    return dates.map((d) {
      final items = map[d]!
        ..sort((a, b) =>
            a.slot.minutesOfDay.compareTo(b.slot.minutesOfDay));

      return (date: d, items: items);
    }).toList();
  }

  int _countFor(_Filter f, List<Appointment> all) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    switch (f) {
      case _Filter.all:
        return all.length;
      case _Filter.today:
        return all.where((a) => a.dateOnly == todayDate).length;
      case _Filter.upcoming:
        return all.where((a) => !a.dateOnly.isBefore(todayDate)).length;
      case _Filter.past:
        return all.where((a) => a.dateOnly.isBefore(todayDate)).length;
    }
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
        title: const Text('Agenda'),
      ),
      body: SafeArea(
        child: FutureBuilder<List<Appointment>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                child: SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }

            if (snap.hasError) {
              return _ErrorAgenda(onRetry: _refresh);
            }

            final all = snap.data ?? const <Appointment>[];
            final filtered = _applyFilter(all);
            final groups = _groupByDate(filtered);

            return Column(
              children: [
                _FilterBar(
                  selected: _filter,
                  counts: {
                    _Filter.all: _countFor(_Filter.all, all),
                    _Filter.today: _countFor(_Filter.today, all),
                    _Filter.upcoming: _countFor(_Filter.upcoming, all),
                    _Filter.past: _countFor(_Filter.past, all),
                  },
                  onChanged: (f) => setState(() => _filter = f),
                ),

                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    color: AppColors.accent,
                    child: groups.isEmpty
                        ? _EmptyAgenda(
                            filter: _filter,
                            onCreate: _openNew,
                          )
                        : Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: 680,
                              ),
                              child: ListView.builder(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  20, 12, 20, 32,
                                ),
                                itemCount: groups.length,
                                itemBuilder: (context, i) {
                                  final g = groups[i];

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _DateHeader(date: g.date),
                                      const SizedBox(height: 12),

                                      for (var j = 0;
                                          j < g.items.length;
                                          j++) ...[
                                        AppointmentCard(
                                          appointment: g.items[j],
                                          onTap: () =>
                                              _openDetail(g.items[j]),
                                        ),
                                        if (j < g.items.length - 1)
                                          const SizedBox(height: 10),
                                      ],

                                      const SizedBox(height: 26),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// FILTROS
// ─────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  final _Filter selected;
  final Map<_Filter, int> counts;
  final ValueChanged<_Filter> onChanged;

  const _FilterBar({
    required this.selected,
    required this.counts,
    required this.onChanged,
  });

  String _label(_Filter f) {
    switch (f) {
      case _Filter.all:
        return 'Todas';
      case _Filter.today:
        return 'Hoy';
      case _Filter.upcoming:
        return 'Próximas';
      case _Filter.past:
        return 'Pasadas';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: theme.dividerColor),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: _Filter.values.map((f) {
            final active = f == selected;
            final count = counts[f] ?? 0;

            return Padding(
              padding: const EdgeInsets.only(right: 9),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(11),
                  onTap: () => onChanged(f),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.accentSoft(isDark)
                          : (isDark
                              ? AppColors.darkSurface
                              : AppColors.lightBackground),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: active
                            ? AppColors.accent.withValues(alpha: 0.55)
                            : theme.dividerColor,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _label(f),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: active
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: active
                                ? AppColors.accent
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.accent.withValues(alpha: 0.12)
                                : theme.dividerColor.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: active
                                  ? AppColors.accent
                                  : theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// HEADER DE FECHA
// ─────────────────────────────────────────────

class _DateHeader extends StatelessWidget {
  final DateTime date;

  const _DateHeader({required this.date});

  String _fmt(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final diff = target.difference(today).inDays;

    const dias = [
      'Lunes', 'Martes', 'Miércoles', 'Jueves',
      'Viernes', 'Sábado', 'Domingo',
    ];

    const meses = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
    ];

    final base = '${dias[d.weekday - 1]} ${d.day} ${meses[d.month - 1]}';

    if (diff == 0) return 'Hoy · $base';
    if (diff == 1) return 'Mañana · $base';
    if (diff == -1) return 'Ayer · $base';

    return base;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isToday = _fmt(date).startsWith('Hoy');

    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 2),
      child: Row(
        children: [
          if (isToday) ...[
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 9),
          ],
          Text(
            _fmt(date).toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: isToday
                  ? AppColors.accent
                  : theme.textTheme.bodySmall?.color,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Divider(
              color: theme.dividerColor,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// EMPTY STATE
// ─────────────────────────────────────────────

class _EmptyAgenda extends StatelessWidget {
  final _Filter filter;
  final VoidCallback onCreate;

  const _EmptyAgenda({
    required this.filter,
    required this.onCreate,
  });

  String _title() {
    switch (filter) {
      case _Filter.all:
        return 'Sin agendamientos';
      case _Filter.today:
        return 'Sin agendamientos para hoy';
      case _Filter.upcoming:
        return 'Sin próximos agendamientos';
      case _Filter.past:
        return 'Sin agendamientos pasados';
    }
  }

  String _subtitle() {
    switch (filter) {
      case _Filter.all:
        return 'Cuando crees el primero, va a aparecer acá.';
      case _Filter.today:
      case _Filter.upcoming:
        return 'Tocá el botón para añadir un nuevo agendamiento.';
      case _Filter.past:
        return 'Acá vas a ver los que ya pasaron.';
    }
  }

  bool _showCta() => filter != _Filter.past;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 28),
      children: [
        const SizedBox(height: 85),

        Center(
          child: Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: AppColors.accentSoft(isDark),
              borderRadius: BorderRadius.circular(25),
            ),
            child: const Icon(
              Icons.event_note_outlined,
              size: 36,
              color: AppColors.accent,
            ),
          ),
        ),

        const SizedBox(height: 22),

        Text(
          _title(),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          _subtitle(),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            height: 1.5,
          ),
        ),

        if (_showCta()) ...[
          const SizedBox(height: 25),
          Center(
            child: FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded, size: 19),
              label: const Text('Crear agendamiento'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 46),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────
// ERROR
// ─────────────────────────────────────────────

class _ErrorAgenda extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorAgenda({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 38,
              color: theme.textTheme.bodySmall?.color,
            ),
            const SizedBox(height: 14),
            Text(
              'No pudimos cargar la agenda',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Revisá tu conexión e intentá nuevamente.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
