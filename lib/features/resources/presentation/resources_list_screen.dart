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
          color: AppColors.blue,
          child: FutureBuilder<List<Professional>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }
              final list = snap.data ?? const <Professional>[];
              if (list.isEmpty) {
                return _Empty(
                  label: (vocab?.resourceLabel ?? 'recurso'),
                  plural: (vocab?.profesionales.toLowerCase() ?? 'recursos'),
                  onCreate: () => _openForm(),
                );
              }
              return ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _ResourceCard(
                  resource: list[i],
                  showSchedule: showSchedule,
                  onTap: () => _openForm(resource: list[i]),
                  onToggle: (v) => _toggleActive(list[i], v),
                  onScheduleTap: () => _openSchedule(list[i]),
                ),
              );
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded, size: 22),
        label: Text(vocab?.resourceSingular ?? 'Añadir'),
        shape: const StadiumBorder(),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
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
        const SizedBox(height: 80),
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
              Icons.group_outlined,
              size: 32,
              color: AppColors.blue,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Aún no tenés $plural',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          'Añadí tu primer $label para empezar a organizar tus horarios.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 24),
        Center(
          child: OutlinedButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text('Añadir $label'),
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

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: resource.active
                      ? (isDark
                          ? AppColors.blueSoft(true)
                          : AppColors.blueSoft(false))
                      : AppColors.graySoft(isDark),
                ),
                alignment: Alignment.center,
                child: Text(
                  resource.name.isEmpty
                      ? '?'
                      : resource.name.substring(0, 1).toUpperCase(),
                  style: TextStyle(
                    color: resource.active ? AppColors.blue : AppColors.gray,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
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
                        color: resource.active
                            ? theme.colorScheme.onSurface
                            : AppColors.gray,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          resource.active ? 'Activo' : 'Inactivo',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11.5,
                            color: resource.active
                                ? AppColors.green
                                : AppColors.gray,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (showSchedule && hasCustomSchedule) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: isDark
                                  ? AppColors.blueSoft(true)
                                  : AppColors.blueSoft(false),
                            ),
                            child: const Text(
                              'Horario propio',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.blue,
                              ),
                            ),
                          ),
                        ],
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
                    color: AppColors.gray,
                  ),
                  tooltip: 'Horario',
                  onPressed: onScheduleTap,
                ),
              Switch(
                value: resource.active,
                onChanged: onToggle,
              ),
              const SizedBox(width: 4),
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