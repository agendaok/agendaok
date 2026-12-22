
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/professional.dart';
import '../../../data/repositories/repositories.dart';

class ResourcesListScreen extends StatefulWidget {
  const ResourcesListScreen({super.key});

  @override
  State<ResourcesListScreen> createState() => _ResourcesListScreenState();
}

class _ResourcesListScreenState extends State<ResourcesListScreen> {
  AppUser? _user;
  late Future<List<Professional>> _future;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _future = _loadList();
  }

  Future<void> _loadUser() async {
    final u = await Repositories.user().get();
    if (!mounted) return;
    setState(() => _user = u);
  }

  Future<List<Professional>> _loadList() async {
    return Repositories.professional().getAll();
  }

  Future<void> _refresh() async {
    setState(() => _future = _loadList());
    await _future;
  }

  Future<void> _openForm({Professional? resource}) async {
    await context.push('/resources/form', extra: resource);
    if (mounted) _refresh();
  }

  Future<void> _toggleActive(Professional p, bool value) async {
    await Repositories.professional().upsert(p.copyWith(active: value));
    if (mounted) _refresh();
  }

  Future<void> _openSchedule(Professional p) async {
    await context.push('/schedule', extra: p);
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vocab = _user?.rubro.vocab;
    final title = vocab?.profesionales ?? 'Recursos';
    final showSchedule = vocab?.resourceHasOwnSchedule ?? true;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(title),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: AppColors.accent,
          child: FutureBuilder<List<Professional>>(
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

              final list = snap.data ?? const <Professional>[];

              if (list.isEmpty) {
                return _Empty(
                  label: vocab?.resourceLabel ?? 'recurso',
                  plural: vocab?.profesionales.toLowerCase() ?? 'recursos',
                  onCreate: () => _openForm(),
                );
              }

              final activeCount = list.where((e) => e.active).length;

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
                children: [
                  _SummaryPanel(
                    title: title,
                    total: list.length,
                    active: activeCount,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Text(
                        'Listado',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${list.length} ${list.length == 1 ? 'registrado' : 'registrados'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.55,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(list.length, (i) {
                    final resource = list[i];

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ResourceCard(
                        resource: resource,
                        showSchedule: showSchedule,
                        onTap: () => _openForm(resource: resource),
                        onToggle: (v) => _toggleActive(resource, v),
                        onScheduleTap: () => _openSchedule(resource),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded, size: 21),
        label: Text(vocab?.resourceSingular ?? 'Añadir'),
        shape: const StadiumBorder(),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}

class _SummaryPanel extends StatelessWidget {
  final String title;
  final int total;
  final int active;

  const _SummaryPanel({
    required this.title,
    required this.total,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurfaceElevated
            : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft(isDark),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.groups_2_outlined,
                  color: AppColors.accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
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
                    const SizedBox(height: 2),
                    Text(
                      'Administrá tus recursos y disponibilidad.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.58,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _SummaryValue(
                  label: 'Total',
                  value: total.toString(),
                  icon: Icons.people_outline_rounded,
                ),
              ),
              Container(
                width: 1,
                height: 34,
                color: theme.dividerColor,
              ),
              Expanded(
                child: _SummaryValue(
                  label: 'Activos',
                  value: active.toString(),
                  icon: Icons.check_circle_outline_rounded,
                  valueColor: AppColors.success,
                ),
              ),
              Container(
                width: 1,
                height: 34,
                color: theme.dividerColor,
              ),
              Expanded(
                child: _SummaryValue(
                  label: 'Inactivos',
                  value: (total - active).toString(),
                  icon: Icons.pause_circle_outline_rounded,
                  valueColor: theme.colorScheme.onSurface.withValues(
                    alpha: 0.55,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;

  const _SummaryValue({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          icon,
          size: 17,
          color: valueColor ??
              theme.colorScheme.onSurface.withValues(alpha: 0.55),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor,
            height: 1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 11,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  final String label;
  final String plural;
  final VoidCallback onCreate;

  const _Empty({
    required this.label,
    required this.plural,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      children: [
        const SizedBox(height: 90),
        Center(
          child: Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accentSoft(isDark),
            ),
            child: Icon(
              Icons.groups_2_outlined,
              size: 36,
              color: AppColors.accent,
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Aún no tenés $plural',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Añadí tu primer $label para empezar a organizar tus horarios y administrar tu disponibilidad.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.58),
            height: 1.5,
          ),
        ),
        const SizedBox(height: 26),
        Center(
          child: OutlinedButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text('Añadir $label'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.accent,
              side: BorderSide(
                color: AppColors.accent.withValues(alpha: 0.45),
              ),
              minimumSize: const Size(0, 46),
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ResourceCard extends StatelessWidget {
  final Professional resource;
  final bool showSchedule;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onScheduleTap;

  const _ResourceCard({
    required this.resource,
    required this.showSchedule,
    required this.onTap,
    required this.onToggle,
    required this.onScheduleTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasCustomSchedule = resource.weeklySchedule != null;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.5),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(17),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 13, 9, 13),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: resource.active
                        ? AppColors.accentSoft(isDark)
                        : AppColors.graySoft(isDark),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    resource.name.isEmpty
                        ? '?'
                        : resource.name.substring(0, 1).toUpperCase(),
                    style: TextStyle(
                      color: resource.active
                          ? AppColors.accent
                          : AppColors.gray,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        resource.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: resource.active
                              ? theme.colorScheme.onSurface
                              : AppColors.gray,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 7,
                        runSpacing: 5,
                        children: [
                          _StatusLabel(active: resource.active),
                          if (showSchedule && hasCustomSchedule)
                            _ScheduleLabel(isDark: isDark),
                        ],
                      ),
                    ],
                  ),
                ),
                if (showSchedule)
                  IconButton(
                    icon: const Icon(
                      Icons.access_time_rounded,
                      size: 20,
                    ),
                    color: theme.colorScheme.onSurface.withValues(
                      alpha: 0.55,
                    ),
                    tooltip: 'Horario',
                    onPressed: onScheduleTap,
                    visualDensity: VisualDensity.compact,
                  ),
                Switch(
                  value: resource.active,
                  onChanged: onToggle,
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurface.withValues(
                    alpha: 0.35,
                  ),
                  size: 21,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  final bool active;

  const _StatusLabel({required this.active});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: active
            ? AppColors.greenSoft(isDark)
            : AppColors.graySoft(isDark),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        active ? 'Activo' : 'Inactivo',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: active ? AppColors.success : AppColors.gray,
        ),
      ),
    );
  }
}

class _ScheduleLabel extends StatelessWidget {
  final bool isDark;

  const _ScheduleLabel({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.accentSoft(isDark),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'Horario propio',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: AppColors.accent,
        ),
      ),
    );
  }
}
