
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/professional.dart';
import '../../../data/repositories/repositories.dart';

class ResourceFormScreen extends StatefulWidget {
  final Professional? resource;

  const ResourceFormScreen({
    super.key,
    this.resource,
  });

  @override
  State<ResourceFormScreen> createState() => _ResourceFormScreenState();
}

class _ResourceFormScreenState extends State<ResourceFormScreen> {
  static const Color _accent = Color(0xFF526B85);

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();

  bool _active = true;
  bool _busy = false;
  AppUser? _user;

  bool get _isEdit => widget.resource != null;

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _background => _isDark
      ? const Color(0xFF101215)
      : const Color(0xFFF5F6F8);

  Color get _surface => _isDark
      ? const Color(0xFF191D22)
      : Colors.white;

  Color get _surfaceElevated => _isDark
      ? const Color(0xFF222830)
      : const Color(0xFFF9FAFB);

  Color get _border => _isDark
      ? Colors.white.withValues(alpha: 0.08)
      : const Color(0xFFE8EBEF);

  Color get _primaryText => _isDark
      ? const Color(0xFFF1F3F5)
      : const Color(0xFF20252B);

  Color get _secondaryText => _isDark
      ? const Color(0xFF9BA4AE)
      : const Color(0xFF7D8792);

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
        : existing.copyWith(
            name: name,
            active: _active,
          );

    await Repositories.professional().upsert(toSave);
// Marcar professionalsEnabled = true si el negocio usa profesionales.
try {
  final user = _user ?? await Repositories.user().get();
  if (user != null && !user.professionalsEnabled) {
    await Repositories.user().save(
      user.copyWith(professionalsEnabled: true),
    );
  }
} catch (_) {
  // No bloquea el guardado del profesional
}
    if (!mounted) return;

    context.pop();
  }

  Future<void> _delete() async {
    final r = widget.resource;

    if (r == null || _busy) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Eliminar $_label',
          style: TextStyle(
            color: _primaryText,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          '¿Eliminar a "${r.name}"? Esta acción no se puede deshacer.',
          style: TextStyle(
            color: _secondaryText,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancelar',
              style: TextStyle(color: _secondaryText),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Eliminar',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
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

  String get _label =>
      _user?.rubro.vocab.resourceLabel ?? 'recurso';

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      hintText: 'Ej: Juan, Mesa 1',
      prefixIcon: const Icon(
        Icons.badge_outlined,
        size: 19,
      ),
      filled: true,
      fillColor: _surfaceElevated,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 17,
      ),
      hintStyle: TextStyle(
        color: _secondaryText,
        fontSize: 13,
      ),
      prefixIconColor: _secondaryText,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: _accent,
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.danger,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.danger,
          width: 1.4,
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: _accent.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(17),
          ),
          child: const Icon(
            Icons.badge_outlined,
            color: _accent,
            size: 25,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          _isEdit ? 'Editar $_label' : 'Nuevo $_label',
          style: TextStyle(
            color: _primaryText,
            fontSize: 25,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          _isEdit
              ? 'Actualizá la información y disponibilidad de este $_label.'
              : 'Agregá un nuevo $_label para organizar tus agendamientos.',
          style: TextStyle(
            color: _secondaryText,
            fontSize: 13,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildNameField() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nombre',
            style: TextStyle(
              color: _primaryText,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ingresá un nombre fácil de identificar.',
            style: TextStyle(
              color: _secondaryText,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            autofocus: !_isEdit,
            style: TextStyle(
              color: _primaryText,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            decoration: _inputDecoration(),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Requerido';
              }

              if (v.trim().length < 2) {
                return 'Muy corto';
              }

              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActiveCard() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _active
              ? const Color(0xFF6D9B83).withValues(alpha: 0.35)
              : _border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: _active
                  ? const Color(0xFF6D9B83).withValues(alpha: 0.12)
                  : _surfaceElevated,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              _active
                  ? Icons.check_circle_outline_rounded
                  : Icons.pause_circle_outline_rounded,
              color: _active
                  ? const Color(0xFF6D9B83)
                  : _secondaryText,
              size: 22,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _active ? 'Activo' : 'Inactivo',
                  style: TextStyle(
                    color: _primaryText,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _active
                      ? 'Disponible para nuevos agendamientos.'
                      : 'No aparecerá al momento de agendar.',
                  style: TextStyle(
                    color: _secondaryText,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: _active,
            activeTrackColor: const Color(0xFF6D9B83),
            onChanged: (v) => setState(() => _active = v),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _busy ? null : _save,
        style: ElevatedButton.styleFrom(
          backgroundColor: _accent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _accent.withValues(alpha: 0.5),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: _busy
            ? const SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_rounded,
                    size: 19,
                  ),
                  const SizedBox(width: 9),
                  Text(
                    _isEdit ? 'Guardar cambios' : 'Crear $_label',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildDeleteButton() {
    if (!_isEdit) return const SizedBox.shrink();

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: TextButton.icon(
        onPressed: _busy ? null : _delete,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.danger,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: const Icon(
          Icons.delete_outline_rounded,
          size: 19,
        ),
        label: const Text(
          'Eliminar',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _isDark
            ? const Color(0xFF101215)
            : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: _primaryText,
          ),
          onPressed: () => context.pop(),
        ),
        title: Text(
          _isEdit ? 'Editar' : 'Nuevo registro',
          style: TextStyle(
            color: _primaryText,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  30,
                ),
                children: [
                  _buildHeader(),
                  const SizedBox(height: 27),
                  _buildNameField(),
                  const SizedBox(height: 14),
                  _buildActiveCard(),
                  const SizedBox(height: 25),
                  _buildSaveButton(),
                  _buildDeleteButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
