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
  Rubro? _selected;
  bool _saving = false;

  String? _currentUid() {
    try {
      if (Firebase.apps.isEmpty) return 'local';
      final u = FirebaseAuth.instance.currentUser;
      return u?.uid ?? 'local';
    } catch (_) {
      return 'local';
    }
  }

  Future<void> _confirm() async {
    final rubro = _selected;
    if (rubro == null || _saving) return;
    setState(() => _saving = true);

    final existing = await Repositories.user().get();
    final user = existing?.copyWith(rubro: rubro) ??
        AppUser(uid: _currentUid() ?? 'local', username: '', rubro: rubro);
    await Repositories.user().save(user);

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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.grayDark : AppColors.grayLight;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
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
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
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