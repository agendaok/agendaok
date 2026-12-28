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
  static const _trialBusinessName = 'Negocio de prueba';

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

  bool get _isLoggedIn {
    try {
      if (Firebase.apps.isEmpty) return false;
      return FirebaseAuth.instance.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> _initStep() async {
    final user = await Repositories.user().get();

    if (!mounted) return;

    // En trial (no logueado), el onboarding tiene 1 solo paso: elegir rubro.
    // Si ya tiene rubro elegido, no debería estar acá → forzar dashboard.
    if (!_isLoggedIn && user != null && user.rubroSet) {
      if (user.businessName.isEmpty) {
        await Repositories.user().save(
          user.copyWith(businessName: _trialBusinessName),
        );
      }
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.go('/dashboard');
        });
      }
      return;
    }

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

    // ─── Modo trial (no logueado): 1 solo paso ───
    // Guarda nombre de prueba y va directo al dashboard.
    if (!_isLoggedIn) {
      final AppUser user;

      if (existing != null) {
        user = existing.copyWith(
          rubro: _selected,
          rubroSet: true,
          businessName: _trialBusinessName,
        );
      } else {
        user = AppUser(
          uid: _currentUid() ?? 'local',
          username: '',
          rubro: _selected!,
          rubroSet: true,
          businessName: _trialBusinessName,
        );
      }

      await Repositories.user().save(user);

      if (!mounted) return;
      context.go('/dashboard');
      return;
    }

    // ─── Modo logueado: 2 pasos ───
    final AppUser user;

    if (existing != null) {
      user = existing.copyWith(
        rubro: _selected,
        rubroSet: true,
      );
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
      if (mounted) setState(() => _saving = false);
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
        return 'Peluquerías, barberías y estética';
      case Rubro.veterinaria:
        return 'Clínicas y atención animal';
      case Rubro.salud:
        return 'Consultorios y profesionales';
      case Rubro.deporte:
        return 'Gimnasios, canchas y entrenadores';
      case Rubro.comercio:
        return 'Tiendas y atención al cliente';
      case Rubro.gastronomia:
        return 'Restaurantes, bares y eventos';
      case Rubro.servicios:
        return 'Técnicos, talleres y reparaciones';
      case Rubro.otros:
        return 'Cualquier otro tipo de negocio';
    }
  }

  Widget _progressHeader(bool isDark) {
    final total = _isLoggedIn ? 2 : 1;
    final current = _step + 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'AGENDA',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
                color: isDark ? Colors.white : const Color(0xFF202329),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'OK',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
                color: AppColors.accent,
              ),
            ),
            const Spacer(),
            Text(
              '0$current / 0$total',
              style: const TextStyle(
                color: AppColors.gray,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            if (total > 1) ...[
              const SizedBox(width: 7),
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: _step == 1
                        ? AppColors.accent
                        : (isDark
                            ? AppColors.grayDark
                            : AppColors.grayLight),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _stepHeading({
    required String eyebrow,
    required String title,
    required String subtitle,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: TextStyle(
            color: AppColors.accent,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          title,
          style: TextStyle(
            fontSize: 27,
            height: 1.15,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
            color: isDark ? Colors.white : const Color(0xFF202329),
          ),
        ),
        const SizedBox(height: 9),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.gray,
            fontSize: 13,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _primaryButton({
    required String text,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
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
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    text,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 19,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildRubroStep() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _progressHeader(isDark),

              const SizedBox(height: 34),

              _stepHeading(
                eyebrow: 'Personalicemos tu experiencia',
                title: 'Contanos sobre\ntu negocio.',
                subtitle:
                    'Elegí el rubro que mejor representa tu actividad. '
                    'Así podremos adaptar AGENDAOK a vos.',
                isDark: isDark,
              ),

              const SizedBox(height: 25),

              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 640 ? 3 : 2;

                    return GridView.builder(
                      padding: const EdgeInsets.only(bottom: 8),
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: cols == 3 ? 1.35 : 1.08,
                      ),
                      itemCount: Rubro.values.length,
                      itemBuilder: (context, i) {
                        final r = Rubro.values[i];

                        return _RubroCard(
                          icon: _iconFor(r),
                          label: r.label,
                          description: _descFor(r),
                          selected: _selected == r,
                          onTap: () {
                            setState(() => _selected = r);
                          },
                        );
                      },
                    );
                  },
                ),
              ),

              const SizedBox(height: 14),

              _primaryButton(
                text: 'Continuar',
                onPressed:
                    _selected == null || _saving ? null : _nextFromRubro,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _businessPreview(bool isDark) {
    final name = _nameCtrl.text.trim();

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : Colors.black.withValues(alpha: 0.05),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.accentSoft(isDark),
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: Text(
              _previewInitial(name),
              style: TextStyle(
                color: AppColors.accent,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TU NEGOCIO',
                  style: TextStyle(
                    color: AppColors.gray,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  name.isEmpty ? 'Nombre de tu negocio' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.edit_outlined,
            color: AppColors.gray,
            size: 18,
          ),
        ],
      ),
    );
  }

  String _previewInitial(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) return '·';

    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return (parts[0].substring(0, 1) + parts[1].substring(0, 1))
        .toUpperCase();
  }

  Widget _buildBusinessStep() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
            children: [
              _progressHeader(isDark),

              const SizedBox(height: 30),

              Row(
                children: [
                  Material(
                    color: isDark
                        ? AppColors.darkSurfaceElevated
                        : AppColors.lightSurface,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _saving
                          ? null
                          : () => setState(() => _step = 0),
                      child: const SizedBox(
                        width: 42,
                        height: 42,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Último paso',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.gray,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              _stepHeading(
                eyebrow: 'Ya casi terminamos',
                title: 'Dale identidad\na tu negocio.',
                subtitle:
                    'Completá estos datos para personalizar '
                    'tu experiencia y facilitar el contacto con tus clientes.',
                isDark: isDark,
              ),

              const SizedBox(height: 24),

              _businessPreview(isDark),

              const SizedBox(height: 29),

              const Text(
                'INFORMACIÓN GENERAL',
                style: TextStyle(
                  color: AppColors.gray,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),

              const SizedBox(height: 13),

              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofocus: true,
                onChanged: (_) => setState(() {}),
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

                  if (v.trim().length < 2) return 'Muy corto';

                  return null;
                },
              ),

              const SizedBox(height: 27),

              const Text(
                'CONTACTO',
                style: TextStyle(
                  color: AppColors.gray,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),

              const SizedBox(height: 13),

              TextFormField(
                controller: _whatsappCtrl,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'WhatsApp',
                  hintText: 'Ej: 0983000000',
                  prefixIcon: Icon(
                    Icons.phone_outlined,
                    size: 20,
                  ),
                  helperText:
                      'Opcional. Recomendado para facilitar el contacto.',
                  helperStyle: TextStyle(
                    color: AppColors.gray,
                    fontSize: 11,
                  ),
                ),
                validator: (v) {
                  final t = v?.trim() ?? '';

                  if (t.isEmpty) return null;

                  final clean = t.replaceAll(RegExp(r'[^\d]'), '');

                  if (clean.length < 8) {
                    return 'Parece incompleto';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 32),

              _primaryButton(
                text: 'Empezar a usar AGENDAOK',
                onPressed: _saving ? null : _finish,
              ),

              const SizedBox(height: 14),

              const Center(
                child: Text(
                  'Podés modificar estos datos más adelante.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.gray,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_loading) {
      return Scaffold(
        body: Center(
          child: SizedBox(
            width: 23,
            height: 23,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.accent,
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: isDark
            ? AppColors.darkBackground
            : AppColors.lightBackground,
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _step == 0 ? _buildRubroStep() : _buildBusinessStep(),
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
  final VoidCallback onTap;

  const _RubroCard({
    required this.icon,
    required this.label,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final background = selected
        ? AppColors.accentSoft(isDark)
        : (isDark ? AppColors.darkSurface : AppColors.lightSurface);

    final border = selected
        ? AppColors.accent
        : (isDark
            ? Colors.white.withValues(alpha: 0.07)
            : Colors.black.withValues(alpha: 0.06));

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.accent.withValues(
                              alpha: isDark ? 0.22 : 0.13,
                            )
                          : (isDark
                              ? AppColors.darkSurfaceElevated
                              : AppColors.grayLight.withValues(
                                  alpha: 0.45,
                                )),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: selected ? AppColors.accent : AppColors.gray,
                    ),
                  ),
                  const Spacer(),
                  if (selected)
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: AppColors.white,
                      ),
                    )
                  else
                    Container(
                      width: 21,
                      height: 21,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color:
                              isDark ? Colors.white24 : Colors.black12,
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: selected
                      ? AppColors.accent
                      : theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.35,
                  color: AppColors.gray,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}