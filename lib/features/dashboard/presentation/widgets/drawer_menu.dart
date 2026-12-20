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

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'AO';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final vocab = user.rubro.vocab;
    final name = user.businessName.isEmpty ? 'Mi negocio' : user.businessName;

    return Drawer(
      backgroundColor: theme.colorScheme.surface,
      child: SafeArea(
        child: Column(
          children: [
            // Header con iniciales
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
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
                      _initials(name),
                      style: const TextStyle(
                        color: AppColors.blue,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: theme.textTheme.titleMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.rubro.label,
                          style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(color: theme.dividerColor, height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  _Item(
                    icon: Icons.add_circle_outline_rounded,
                    label: 'Nuevo ${vocab.agendamiento.toLowerCase()}',
                    onTap: () {
                      Navigator.of(context).pop();
                      onNewAppointment();
                    },
                  ),
                  _Item(
                    icon: Icons.list_alt_rounded,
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
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Divider(color: theme.dividerColor, height: 1),
                  ),
                  _Item(
                    icon: Icons.store_outlined,
                    label: 'Editar empresa',
                    onTap: () {
                      Navigator.of(context).pop();
                      onEditBusiness();
                    },
                  ),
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
                          size: 22,
                        ),
                        title: const Text(
                          'Modo oscuro',
                          style: TextStyle(fontSize: 14),
                        ),
                        trailing: Switch(
                          value: isDarkMode,
                          onChanged: (v) =>
                              ThemeController.instance.setDark(v),
                        ),
                      );
                    },
                  ),
                  _Item(
                    icon: Icons.lock_outline_rounded,
                    label: 'Cambiar contraseña',
                    onTap: () {
                      Navigator.of(context).pop();
                      onChangePassword();
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Divider(color: theme.dividerColor, height: 1),
                  ),
                  _Item(
                    icon: Icons.logout_rounded,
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
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 9.5,
                  letterSpacing: 1.0,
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
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(icon, color: color ?? AppColors.gray, size: 22),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          color: color ?? theme.colorScheme.onSurface,
        ),
      ),
      onTap: onTap,
    );
  }
}