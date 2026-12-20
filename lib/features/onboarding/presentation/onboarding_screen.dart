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
  Rubro? _selected;
  bool _saving = false;

  Future<void> _confirm() async {
    final rubro = _selected;
    if (rubro == null || _saving) return;
    setState(() => _saving = true);

    final user = AppUser(
      uid: 'local',
      username: '',
      rubro: rubro,
    );
    await Repositories.user().save(user);

    if (!mounted) return;
    context.go('/dashboard');
  }

  IconData _iconFor(Rubro r) {
    switch (r) {
      case Rubro.salonBelleza:  return Icons.content_cut;
      case Rubro.veterinaria:   return Icons.pets;
      case Rubro.salud:         return Icons.medical_services_outlined;
      case Rubro.deporte:       return Icons.fitness_center;
      case Rubro.comercio:      return Icons.storefront_outlined;
      case Rubro.gastronomia:   return Icons.restaurant;
      case Rubro.servicios:     return Icons.handyman_outlined;
      case Rubro.otros:         return Icons.more_horiz;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.grayDark : AppColors.grayLight;

    return PopScope(
      canPop: false, // no se puede volver atrás desde onboarding
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    const Text(
                      '¿A qué se dedica tu negocio?',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'El vocabulario de la app se adapta a tu rubro.',
                      style: TextStyle(fontSize: 13, color: AppColors.gray),
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          // 2 columnas en mobile, 4 en desktop
                          final cols = constraints.maxWidth >= 600 ? 4 : 2;
                          return GridView.builder(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: cols,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 1.15,
                            ),
                            itemCount: Rubro.values.length,
                            itemBuilder: (context, i) {
                              final r = Rubro.values[i];
                              final selected = _selected == r;
                              return _RubroCard(
                                icon: _iconFor(r),
                                label: r.label,
                                selected: selected,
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
                      onPressed: _selected == null || _saving ? null : _confirm,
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
          ),
        ),
      ),
    );
  }
}

class _RubroCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color borderColor;
  final VoidCallback onTap;

  const _RubroCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = selected
        ? AppColors.blue.withValues(alpha: 0.08)
        : (isDark ? AppColors.darkSurface : AppColors.white);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.blue : borderColor,
              width: selected ? 1.5 : 1,
            ),
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 28,
                color: selected ? AppColors.blue : AppColors.gray,
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected
                      ? AppColors.blue
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}