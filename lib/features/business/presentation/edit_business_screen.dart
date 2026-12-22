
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
    if (!_hasChanges) {
      setState(() => _hasChanges = true);
    } else {
      setState(() {});
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;

    final user = _user;
    if (user == null) return;

    setState(() => _saving = true);

    try {
      final updated = user.copyWith(
        businessName: _nameCtrl.text.trim(),
        whatsapp: _whatsappCtrl.text.trim(),
      );

      await Repositories.user().save(updated);

      if (!mounted) return;
      context.pop();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudieron guardar los cambios.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.removeListener(_onChanged);
    _whatsappCtrl.removeListener(_onChanged);
    _nameCtrl.dispose();
    _whatsappCtrl.dispose();
    super.dispose();
  }

  String _previewInitial(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) return '·';

    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return (parts[0].substring(0, 1) +
            parts[1].substring(0, 1))
        .toUpperCase();
  }

  Widget _sectionTitle(
    String title,
    String subtitle,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
            color: isDark
                ? Colors.white54
                : const Color(0xFF858B95),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.gray,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _businessPreview(bool isDark) {
    final name = _nameCtrl.text.trim();
    final whatsapp = _whatsappCtrl.text.trim();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurface
            : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : Colors.black.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft(isDark),
                  borderRadius: BorderRadius.circular(17),
                ),
                alignment: Alignment.center,
                child: Text(
                  _previewInitial(name),
                  style: TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'IDENTIDAD DEL NEGOCIO',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: AppColors.gray,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      name.isEmpty ? 'Tu negocio' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.edit_outlined,
                size: 18,
                color: AppColors.gray,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(
            height: 1,
            color: isDark
                ? Colors.white.withValues(alpha: 0.07)
                : Colors.black.withValues(alpha: 0.06),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                Icons.chat_outlined,
                size: 17,
                color: AppColors.gray,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  whatsapp.isEmpty
                      ? 'WhatsApp no configurado'
                      : whatsapp,
                  style: TextStyle(
                    fontSize: 12,
                    color: whatsapp.isEmpty
                        ? AppColors.gray
                        : null,
                  ),
                ),
              ),
              if (whatsapp.isNotEmpty)
                Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: AppColors.success,
                ),
            ],
          ),
        ],
      ),
    );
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
            onPressed: (!_hasChanges || _saving || _loading)
                ? null
                : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'Guardar',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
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
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        20,
                        16,
                        20,
                        28,
                      ),
                      children: [
                        _businessPreview(isDark),

                        const SizedBox(height: 30),

                        _sectionTitle(
                          'INFORMACIÓN GENERAL',
                          'Así se identifica tu negocio dentro de AGENDAOK.',
                          isDark,
                        ),

                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _nameCtrl,
                          textCapitalization:
                              TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Nombre del negocio',
                            hintText: 'Ej: Barbería El Corte',
                            prefixIcon: Icon(
                              Icons.storefront_outlined,
                              size: 20,
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Poné el nombre de tu negocio';
                            }
                            if (v.trim().length < 2) {
                              return 'Muy corto';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 28),

                        _sectionTitle(
                          'DATOS DE CONTACTO',
                          'Un medio para que tus clientes puedan comunicarse.',
                          isDark,
                        ),

                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _whatsappCtrl,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.done,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Número de WhatsApp',
                            hintText: 'Ej: 0983000000',
                            prefixIcon: Icon(
                              Icons.phone_outlined,
                              size: 20,
                            ),
                            helperText:
                                'Se utiliza para facilitar el contacto con tus clientes.',
                            helperStyle: TextStyle(
                              color: AppColors.gray,
                              fontSize: 11.5,
                            ),
                          ),
                          validator: (v) {
                            final t = v?.trim() ?? '';

                            if (t.isEmpty) return null;

                            final clean =
                                t.replaceAll(RegExp(r'[^\d]'), '');

                            if (clean.length < 8) {
                              return 'Parece incompleto';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 32),

                        SizedBox(
                          height: 54,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: (!_hasChanges || _saving)
                                ? null
                                : _save,
                            style: ElevatedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _saving
                                ? const SizedBox(
                                    width: 21,
                                    height: 21,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.white,
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.check_rounded,
                                        size: 19,
                                      ),
                                      SizedBox(width: 9),
                                      Text(
                                        'Guardar cambios',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
