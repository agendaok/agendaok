import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../data/models/app_user.dart';
import '../../../../data/repositories/repositories.dart';

class DrawerMenu extends StatelessWidget {
  final AppUser user;
  final VoidCallback onNewAppointment;
  final VoidCallback onAgendaList;
  final VoidCallback onAddResource;
  final VoidCallback onEditSchedule;
  final VoidCallback onEditBusiness;
  final VoidCallback onChangePassword;

  const DrawerMenu({
    super.key,
    required this.user,
    required this.onNewAppointment,
    required this.onAgendaList,
    required this.onAddResource,
    required this.onEditSchedule,
    required this.onEditBusiness,
    required this.onChangePassword,
  });

  Future<void> _logout(BuildContext context) async {
    bool wasFirebase = false;
    try {
      wasFirebase = FirebaseAuth.instance.currentUser != null;
    } catch (_) {}

    try {
      if (wasFirebase) {
        await FirebaseAuth.instance.signOut();
      }
    } catch (_) {}

    await Repositories.user().clear();

    if (!context.mounted) return;
    if (wasFirebase) {
      context.go('/login');
    } else {
      context.go('/onboarding');
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'AO';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  Future<void> _showPublicLink(BuildContext context) async {
    final uid = user.uid;
    if (uid.isEmpty || uid == 'local') {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Necesitás iniciar sesión con tu cuenta real para tener link público.'),
        ),
      );
      return;
    }

    final url = '${AppConstants.publicBaseUrl}/b/$uid';
    final shareText =
        'Reservá tu turno en ${user.businessName.isEmpty ? 'mi negocio' : user.businessName}: $url';

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tu link público'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Compartí este link con tus clientes para que reserven por su cuenta.',
              style: TextStyle(fontSize: 13, color: AppColors.gray),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.gray, width: 0.4),
              ),
              child: SelectableText(
                url,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: url));
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Link copiado')),
              );
            },
            child: const Text('Copiar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final uri = Uri.parse(
                'https://wa.me/?text=${Uri.encodeComponent(shareText)}',
              );
              try {
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              } catch (_) {}
            },
            child: const Text(
              'Compartir',
              style: TextStyle(
                color: AppColors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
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
                          style: theme.textTheme.bodySmall
                              ?.copyWith(fontSize: 11.5),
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
                  _Item(
                    icon: Icons.access_time_rounded,
                    label: 'Horarios',
                    onTap: () {
                      Navigator.of(context).pop();
                      onEditSchedule();
                    },
                  ),
                  _Item(
                    icon: Icons.link_rounded,
                    label: 'Mi link público',
                    onTap: () async {
                      Navigator.of(context).pop();
                      await _showPublicLink(context);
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
                AppConstants.developerFooter,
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