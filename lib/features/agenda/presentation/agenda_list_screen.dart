import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/appointment.dart';
import '../../../data/repositories/appointment_repository.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/appointment_card.dart';

class AgendaListScreen extends StatefulWidget {
  const AgendaListScreen({super.key});

  @override
  State<AgendaListScreen> createState() => _AgendaListScreenState();
}

class _AgendaListScreenState extends State<AgendaListScreen> {
  AppointmentFilter _filter = AppointmentFilter.upcoming;

  List<Appointment> _items = const [];
  bool _hasMore = false;
  String? _cursor;

  bool _loadingFirst = true;
  bool _loadingMore = false;
  String? _error;

  FilterCounts? _counts;
  int _filterGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadFilter();
    _loadCounts();
  }

  Future<void> _loadFilter() async {
    final gen = ++_filterGeneration;

    setState(() {
      _loadingFirst = true;
      _loadingMore = false;
      _items = const [];
      _hasMore = false;
      _cursor = null;
      _error = null;
    });

    try {
      final page = await Repositories.appointment().getPage(
        filter: _filter,
        limit: 10,
      );
      if (!mounted || gen != _filterGeneration) return;
      setState(() {
        _items = page.items;
        _hasMore = page.hasMore;
        _cursor = page.cursor;
        _loadingFirst = false;
      });
    } catch (e) {
      if (!mounted || gen != _filterGeneration) return;
      setState(() {
        _error = e.toString();
        _loadingFirst = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _cursor == null) return;
    final gen = _filterGeneration;

    setState(() => _loadingMore = true);

    try {
      final page = await Repositories.appointment().getPage(
        filter: _filter,
        limit: 10,
        cursor: _cursor,
      );
      if (!mounted || gen != _filterGeneration) return;
      setState(() {
        _items = [..._items, ...page.items];
        _hasMore = page.hasMore;
        _cursor = page.cursor;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted || gen != _filterGeneration) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo cargar más: $e')),
      );
    }
  }

  Future<void> _loadCounts() async {
    try {
      final counts =
          await Repositories.appointment().countAllFilters();
      if (!mounted) return;
      setState(() => _counts = counts);
    } catch (_) {
      // No bloquea si fallan los counts (falta de índice, etc.)
    }
  }

  Future<void> _refresh() async {
    await Future.wait([_loadFilter(), _loadCounts()]);
  }

  Future<void> _openDetail(Appointment a) async {
    await context.push('/appointment', extra: a);
    if (mounted) _refresh();
  }

  Future<void> _openNew() async {
    await context.push('/new-appointment');
    if (mounted) _refresh();
  }

  void _onFilterChanged(AppointmentFilter f) {
    if (f == _filter) return;
    setState(() => _filter = f);
    _loadFilter();
  }

  List<({DateTime date, List<Appointment> items})> _groupByDate(
      List<Appointment> list) {
    final map = <DateTime, List<Appointment>>{};
    for (final a in list) {
      map.putIfAbsent(a.dateOnly, () => []).add(a);
    }
    return map.entries
        .map((e) => (date: e.key, items: e.value))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Agenda'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _FilterBar(
              selected: _filter,
              counts: _counts,
              onChanged: _onFilterChanged,
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loadingFirst) {
      return const Center(
        child: SizedBox(
          height: 24,
          width: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (_error != null) {
      return _ErrorAgenda(onRetry: _refresh);
    }

    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        color: AppColors.accent,
        child: _EmptyAgenda(filter: _filter, onCreate: _openNew),
      );
    }

    final groups = _groupByDate(_items);

    return RefreshIndicator(
      onRefresh: _refresh,
      color: AppColors.accent,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            itemCount: groups.length + (_hasMore ? 1 : 0),
            itemBuilder: (context, i) {
              if (i == groups.length) {
                return _LoadMoreButton(
                  loading: _loadingMore,
                  onTap: _loadMore,
                );
              }
              final g = groups[i];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DateHeader(date: g.date),
                  const SizedBox(height: 12),
                  for (var j = 0; j < g.items.length; j++) ...[
                    AppointmentCard(
                      appointment: g.items[j],
                      onTap: () => _openDetail(g.items[j]),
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
    );
  }
}

// ─────────────────────────────────────────────
// BOTÓN CARGAR MÁS
// ─────────────────────────────────────────────

class _LoadMoreButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onTap;

  const _LoadMoreButton({
    required this.loading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Center(
        child: loading
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : OutlinedButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.expand_more_rounded, size: 18),
                label: const Text('Cargar más'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  side: BorderSide(
                    color: AppColors.accent.withValues(alpha: 0.4),
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// FILTROS
// ─────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  final AppointmentFilter selected;
  final FilterCounts? counts;
  final ValueChanged<AppointmentFilter> onChanged;

  const _FilterBar({
    required this.selected,
    required this.counts,
    required this.onChanged,
  });

  String _label(AppointmentFilter f) {
    switch (f) {
      case AppointmentFilter.all:
        return 'Todas';
      case AppointmentFilter.today:
        return 'Hoy';
      case AppointmentFilter.upcoming:
        return 'Próximas';
      case AppointmentFilter.past:
        return 'Pasadas';
    }
  }

  int _countFor(AppointmentFilter f) {
    final c = counts;
    if (c == null) return 0;
    switch (f) {
      case AppointmentFilter.all:
        return c.all;
      case AppointmentFilter.today:
        return c.today;
      case AppointmentFilter.upcoming:
        return c.upcoming;
      case AppointmentFilter.past:
        return c.past;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final showCounts = counts != null;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: AppointmentFilter.values.map((f) {
            final active = f == selected;
            final count = _countFor(f);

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
                        horizontal: 13, vertical: 9),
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
                        if (showCounts) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.accent
                                      .withValues(alpha: 0.12)
                                  : theme.dividerColor
                                      .withValues(alpha: 0.7),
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
              child: Divider(color: theme.dividerColor, height: 1)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// EMPTY STATE / ERROR
// ─────────────────────────────────────────────

class _EmptyAgenda extends StatelessWidget {
  final AppointmentFilter filter;
  final VoidCallback onCreate;

  const _EmptyAgenda({required this.filter, required this.onCreate});

  String _title() {
    switch (filter) {
      case AppointmentFilter.all:
        return 'Sin agendamientos';
      case AppointmentFilter.today:
        return 'Sin agendamientos para hoy';
      case AppointmentFilter.upcoming:
        return 'Sin próximos agendamientos';
      case AppointmentFilter.past:
        return 'Sin agendamientos pasados';
    }
  }

  String _subtitle() {
    switch (filter) {
      case AppointmentFilter.all:
        return 'Cuando crees el primero, va a aparecer acá.';
      case AppointmentFilter.today:
      case AppointmentFilter.upcoming:
        return 'Tocá el botón para añadir un nuevo agendamiento.';
      case AppointmentFilter.past:
        return 'Acá vas a ver los que ya pasaron.';
    }
  }

  bool _showCta() => filter != AppointmentFilter.past;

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
            child: const Icon(Icons.event_note_outlined,
                size: 36, color: AppColors.accent),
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
          style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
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
                    horizontal: 20, vertical: 12),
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
            Icon(Icons.cloud_off_outlined,
                size: 38, color: theme.textTheme.bodySmall?.color),
            const SizedBox(height: 14),
            Text(
              'No pudimos cargar la agenda',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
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