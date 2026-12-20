import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../data/models/app_user.dart';
import '../../../../data/repositories/repositories.dart';

class DrawerMenu extends StatelessWidget {
  final AppUser user;
  final VoidCallback onNewAppointment;
  final VoidCallback onAgendaList;
  final VoidCallback onAddResource;
  final VoidCallback onEditBusiness;
  final VoidCallback onChangePassword;

  const DrawerMenu({
    super.key,
    required this.user,
    required this.onNewAppointment,
    required this.onAgendaList,
    required this.onAddResource,
    required this.onEditBusiness,
    required this.onChangePassword,
  });

  Future<void> _logout(BuildContext context) async {
  await Repositories.user().clear();
  if (!context.mounted) return;
  context.go('/onboarding');
}

  void _comingSoon(BuildContext context, String what) {
    Navigator.of(context).pop(); // cierra drawer
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$what — próximamente')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final vocab = user.rubro.vocab;

    return Drawer(
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Column(
          children: [
            // Header del drawer
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: isDark ? AppColors.grayDark : AppColors.grayLight,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AGENDA OK',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.businessName.isEmpty
                        ? 'Sin nombre'
                        : user.businessName,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.gray,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _Item(
                    icon: Icons.add_circle_outline,
                    label: 'Nuevo ${vocab.agendamiento.toLowerCase()}',
                    onTap: () {
                      Navigator.of(context).pop();
                      onNewAppointment();
                    },
                  ),
                  _Item(
                    icon: Icons.list_alt,
                    label: 'Agenda',
                    onTap: () {
                      Navigator.of(context).pop();
                      onAgendaList();
                    },
                  ),
                  _Item(
                    icon: Icons.person_add_alt_1_outlined,
                    label: vocab.resourceSingular,
                    onTap: () {
                      Navigator.of(context).pop();
                      onAddResource();
                    },
                  ),
                  const Divider(height: 24),
                  _Item(
                    icon: Icons.store_outlined,
                    label: 'Editar empresa',
                    onTap: () {
                      Navigator.of(context).pop();
                      onEditBusiness();
                    },
                  ),
                  // Modo oscuro (switch)
                  ListenableBuilder(
                    listenable: ThemeController.instance,
                    builder: (context, _) {
                      final isDarkMode = ThemeController.instance.isDark;
                      return ListTile(
                        leading: Icon(
                          isDarkMode
                              ? Icons.dark_mode_outlined
                              : Icons.light_mode_outlined,
                          color: AppColors.gray,
                        ),
                        title: const Text(
                          'Modo oscuro',
                          style: TextStyle(fontSize: 14),
                        ),
                        trailing: Switch(
                          value: isDarkMode,
                          onChanged: (v) => ThemeController.instance.setDark(v),
                        ),
                      );
                    },
                  ),
                  _Item(
                    icon: Icons.lock_outline,
                    label: 'Cambiar contraseña',
                    onTap: () {
                      Navigator.of(context).pop();
                      onChangePassword();
                    },
                  ),
                  const Divider(height: 24),
                  _Item(
                    icon: Icons.logout,
                    label: 'Cerrar sesión',
                    color: AppColors.danger,
                    onTap: () async {
                      Navigator.of(context).pop();
                      await _logout(context);
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'DESARROLLADO POR JPLABS',
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.gray,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _Item({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color ?? AppColors.gray),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          color: color ?? Theme.of(context).colorScheme.onSurface,
        ),
      ),
      onTap: onTap,
    );
  }
}