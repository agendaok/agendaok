import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_user.dart';
import '../../../data/repositories/repositories.dart';

class EditBusinessScreen extends StatefulWidget {
  const EditBusinessScreen({super.key});

  @override
  State<EditBusinessScreen> createState() => _EditBusinessScreenState();
}

class _EditBusinessScreenState extends State<EditBusinessScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController();

  AppUser? _user;
  bool _loading = true;
  bool _saving = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await Repositories.user().get();
    if (!mounted) return;
    _nameCtrl.text = u?.businessName ?? '';
    _whatsappCtrl.text = u?.whatsapp ?? '';
    setState(() {
      _user = u;
      _loading = false;
    });
    _nameCtrl.addListener(_onChanged);
    _whatsappCtrl.addListener(_onChanged);
  }

  void _onChanged() {
    if (!_hasChanges) setState(() => _hasChanges = true);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final user = _user;
    if (user == null) return;

    setState(() => _saving = true);

    final updated = user.copyWith(
      businessName: _nameCtrl.text.trim(),
      whatsapp: _whatsappCtrl.text.trim(),
    );
    await Repositories.user().save(updated);

    if (!mounted) return;
    context.pop();
  }

  @override
  void dispose() {
    _nameCtrl.removeListener(_onChanged);
    _whatsappCtrl.removeListener(_onChanged);
    _nameCtrl.dispose();
    _whatsappCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Editar empresa'),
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
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      children: [
                        // Preview
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: isDark
                                ? AppColors.darkSurface
                                : AppColors.grayLight.withValues(alpha: 0.4),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.blueSoft(isDark),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  _previewInitial(
                                    _nameCtrl.text.trim(),
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.blue,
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
                                      'Vista previa',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(fontSize: 11),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _nameCtrl.text.trim().isEmpty
                                          ? 'Tu negocio'
                                          : _nameCtrl.text.trim(),
                                      style: theme.textTheme.titleMedium,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        Text(
                          'NOMBRE DEL NEGOCIO',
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
                          decoration: const InputDecoration(
                            hintText: 'Ej: Barbería El Corte',
                            prefixIcon: Icon(Icons.store_outlined),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Poné el nombre de tu negocio';
                            }
                            if (v.trim().length < 2) return 'Muy corto';
                            return null;
                          },
                        ),

                        const SizedBox(height: 20),
                        Text(
                          'WHATSAPP',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _whatsappCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            hintText: 'Ej: 0983000000',
                            prefixIcon: Icon(Icons.phone_outlined),
                            helperText:
                                'Se usa para enviar mensajes a tus clientes.',
                            helperStyle: TextStyle(
                              color: AppColors.gray,
                              fontSize: 11.5,
                            ),
                          ),
                          validator: (v) {
                            final t = v?.trim() ?? '';
                            if (t.isEmpty) return null; // opcional
                            final clean = t.replaceAll(RegExp(r'[^\d]'), '');
                            if (clean.length < 8) {
                              return 'Parece incompleto';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 32),
                        ElevatedButton(
                          onPressed: (!_hasChanges || _saving) ? null : _save,
                          child: _saving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.white,
                                  ),
                                )
                              : const Text('Guardar cambios'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  String _previewInitial(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '·';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }
}