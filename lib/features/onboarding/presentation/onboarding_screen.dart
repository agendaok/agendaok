import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/rubros.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_user.dart';
import '../../../data/repositories/repositories.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  Rubro? _selected;
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController();

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _initStep();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _whatsappCtrl.dispose();
    super.dispose();
  }

  Future<void> _initStep() async {
    final user = await Repositories.user().get();
    if (!mounted) return;
    setState(() {
      if (user != null && user.rubroSet) {
        _step = 1;
        _selected = user.rubro;
        _nameCtrl.text = user.businessName;
        _whatsappCtrl.text = user.whatsapp;
      }
      _loading = false;
    });
  }

  String? _currentUid() {
    try {
      if (Firebase.apps.isEmpty) return 'local';
      final u = FirebaseAuth.instance.currentUser;
      return u?.uid ?? 'local';
    } catch (_) {
      return 'local';
    }
  }

  Future<void> _nextFromRubro() async {
    if (_selected == null || _saving) return;
    setState(() => _saving = true);

    final existing = await Repositories.user().get();
    final AppUser user;
    if (existing != null) {
      user = existing.copyWith(rubro: _selected, rubroSet: true);
    } else {
      user = AppUser(
        uid: _currentUid() ?? 'local',
        username: '',
        rubro: _selected!,
        rubroSet: true,
      );
    }
    await Repositories.user().save(user);

    if (!mounted) return;
    setState(() {
      _step = 1;
      _nameCtrl.text = user.businessName;
      _whatsappCtrl.text = user.whatsapp;
      _saving = false;
    });
  }

  Future<void> _finish() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    final existing = await Repositories.user().get();
    if (existing == null) {
      setState(() => _saving = false);
      return;
    }
    final updated = existing.copyWith(
      businessName: _nameCtrl.text.trim(),
      whatsapp: _whatsappCtrl.text.trim(),
    );
    await Repositories.user().save(updated);

    if (!mounted) return;
    context.go('/dashboard');
  }

  IconData _iconFor(Rubro r) {
    switch (r) {
      case Rubro.salonBelleza:
        return Icons.content_cut_rounded;
      case Rubro.veterinaria:
        return Icons.pets_rounded;
      case Rubro.salud:
        return Icons.medical_services_outlined;
      case Rubro.deporte:
        return Icons.fitness_center_rounded;
      case Rubro.comercio:
        return Icons.storefront_outlined;
      case Rubro.gastronomia:
        return Icons.restaurant_rounded;
      case Rubro.servicios:
        return Icons.handyman_outlined;
      case Rubro.otros:
        return Icons.more_horiz_rounded;
    }
  }

  String _descFor(Rubro r) {
    switch (r) {
      case Rubro.salonBelleza:
        return 'Peluquerías, barberías, centros de estética';
      case Rubro.veterinaria:
        return 'Clínicas, consultorios, peluquería canina';
      case Rubro.salud:
        return 'Consultorios, kinesiología, nutrición';
      case Rubro.deporte:
        return 'Gimnasios, canchas, clases, entrenadores';
      case Rubro.comercio:
        return 'Tiendas, visitas, atención al cliente';
      case Rubro.gastronomia:
        return 'Restaurantes, bares, mesas, eventos';
      case Rubro.servicios:
        return 'Técnicos, talleres, reparaciones';
      case Rubro.otros:
        return 'Cualquier otro tipo de negocio';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: _step == 0 ? _buildRubroStep() : _buildBusinessStep(),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // PASO 1: RUBRO
  // ─────────────────────────────────────────────
  Widget _buildRubroStep() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.grayDark : AppColors.grayLight;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Text(
                'Elegí tu rubro',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'El vocabulario y las opciones de la app se adaptan a tu negocio.',
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 640 ? 3 : 2;
                    return GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: cols == 3 ? 1.15 : 0.95,
                      ),
                      itemCount: Rubro.values.length,
                      itemBuilder: (context, i) {
                        final r = Rubro.values[i];
                        return _RubroCard(
                          icon: _iconFor(r),
                          label: r.label,
                          description: _descFor(r),
                          selected: _selected == r,
                          borderColor: borderColor,
                          onTap: () => setState(() => _selected = r),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed:
                    _selected == null || _saving ? null : _nextFromRubro,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : const Text('Continuar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // PASO 2: DATOS DEL NEGOCIO
  // ─────────────────────────────────────────────
  Widget _buildBusinessStep() {
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: _saving
                        ? null
                        : () => setState(() => _step = 0),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Datos de tu negocio',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  'Aparecerá en los mensajes de WhatsApp que envíes a tus clientes.',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                ),
              ),
              const SizedBox(height: 28),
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
                autofocus: true,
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
                  helperText: 'Opcional, pero recomendado.',
                  helperStyle: TextStyle(
                    color: AppColors.gray,
                    fontSize: 11.5,
                  ),
                ),
                validator: (v) {
                  final t = v?.trim() ?? '';
                  if (t.isEmpty) return null;
                  final clean = t.replaceAll(RegExp(r'[^\d]'), '');
                  if (clean.length < 8) return 'Parece incompleto';
                  return null;
                },
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _saving ? null : _finish,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : const Text('Empezar a usar AGENDA OK'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RubroCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final bool selected;
  final Color borderColor;
  final VoidCallback onTap;

  const _RubroCard({
    required this.icon,
    required this.label,
    required this.description,
    required this.selected,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = selected
        ? AppColors.blueSoft(isDark)
        : (isDark ? AppColors.darkSurface : AppColors.white);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.blue : borderColor,
              width: selected ? 1.5 : 1,
            ),
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected
                          ? AppColors.blue
                              .withValues(alpha: isDark ? 0.25 : 0.15)
                          : (isDark
                              ? AppColors.grayDark
                              : AppColors.grayLight.withValues(alpha: 0.6)),
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: selected ? AppColors.blue : AppColors.gray,
                    ),
                  ),
                  const Spacer(),
                  if (selected)
                    Container(
                      width: 22,
                      height: 22,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.blue,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: AppColors.white,
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.blue
                      : theme.colorScheme.onSurface,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}