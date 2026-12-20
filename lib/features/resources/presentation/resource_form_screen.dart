import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/professional.dart';
import '../../../data/repositories/repositories.dart';

class ResourceFormScreen extends StatefulWidget {
  final Professional? resource;

  const ResourceFormScreen({super.key, this.resource});

  @override
  State<ResourceFormScreen> createState() => _ResourceFormScreenState();
}

class _ResourceFormScreenState extends State<ResourceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();

  bool _active = true;
  bool _busy = false;
  AppUser? _user;

  bool get _isEdit => widget.resource != null;

  @override
  void initState() {
    super.initState();
    final r = widget.resource;
    if (r != null) {
      _nameCtrl.text = r.name;
      _active = r.active;
    }
    _loadUser();
  }

  Future<void> _loadUser() async {
    final u = await Repositories.user().get();
    if (!mounted) return;
    setState(() => _user = u);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _busy) return;
    setState(() => _busy = true);

    final name = _nameCtrl.text.trim();
    final existing = widget.resource;

    final toSave = existing == null
        ? Professional(
            ownerUid: _user?.uid ?? 'local',
            name: name,
            active: _active,
          )
        : existing.copyWith(name: name, active: _active);

    await Repositories.professional().upsert(toSave);

    if (!mounted) return;
    context.pop();
  }

  Future<void> _delete() async {
    final r = widget.resource;
    if (r == null || _busy) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Eliminar ${_label}'),
        content: Text(
          '¿Eliminar a "${r.name}"? Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Eliminar',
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

    setState(() => _busy = true);
    await Repositories.professional().delete(r.id);
    if (!mounted) return;
    context.pop();
  }

  String get _label => _user?.rubro.vocab.resourceLabel ?? 'recurso';

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = _isEdit;
    final label = _label;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(
          isEdit
              ? 'Editar $label'
              : 'Nuevo $label',
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  Text(
                    'NOMBRE',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    autofocus: !isEdit,
                    decoration: InputDecoration(
                      hintText: 'Ej: Juan, Mesa 1',
                      prefixIcon: const Icon(Icons.badge_outlined),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Requerido';
                      if (v.trim().length < 2) return 'Muy corto';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  // Switch activo (siempre visible, pero en modo crear por defecto ON)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor, width: 1),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Activo',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontSize: 14),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Si está inactivo, no aparece al agendar.',
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _active,
                          onChanged: (v) => setState(() => _active = v),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: _busy ? null : _save,
                    child: _busy
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : Text(isEdit ? 'Guardar cambios' : 'Crear $label'),
                  ),

                  if (isEdit) ...[
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _busy ? null : _delete,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.danger,
                        size: 20,
                      ),
                      label: const Text(
                        'Eliminar',
                        style: TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}