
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
    return (parts[0].substring(0, 1) +
            parts[1].substring(0, 1))
        .toUpperCase();
  }

  Future<void> _showPublicLink(BuildContext context) async {
    final uid = user.uid;
    if (uid.isEmpty || uid == 'local') {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Necesitás iniciar sesión con tu cuenta real para tener link público.',
          ),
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
                color: Theme.of(ctx).brightness == Brightness.dark
                    ? AppColors.darkSurfaceElevated
                    : AppColors.lightBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(ctx).dividerColor,
                ),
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
                  await launchUrl(
                    uri,
                    mode: LaunchMode.externalApplication,
                  );
                }
              } catch (_) {}
            },
            child: const Text(
              'Compartir',
              style: TextStyle(
                color: AppColors.success,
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
    final name = user.businessName.isEmpty
        ? 'Mi negocio'
        : user.businessName;

    return Drawer(
      backgroundColor: theme.colorScheme.surface,
      child: SafeArea(
        child: Column(
          children: [
            // ENCABEZADO DEL NEGOCIO
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 24, 20, 22),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft(isDark),
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.18),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _initials(name),
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          user.rubro.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Divider(
              color: theme.dividerColor,
              height: 1,
              indent: 20,
              endIndent: 20,
            ),

            // OPCIONES
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                children: [
                  _SectionLabel(label: 'GESTIÓN'),

                  _Item(
                    icon: Icons.add_circle_outline_rounded,
                    label: vocab.agendamientoAction,
                    onTap: () {
                      Navigator.of(context).pop();
                      onNewAppointment();
                    },
                  ),
                  _Item(
                    icon: Icons.calendar_month_outlined,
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

                  const SizedBox(height: 18),
                  const _SectionLabel(label: 'CONFIGURACIÓN'),

                  _Item(
                    icon: Icons.store_outlined,
                    label: 'Editar empresa',
                    onTap: () {
                      Navigator.of(context).pop();
                      onEditBusiness();
                    },
                  ),

                  // MODO OSCURO
                  ListenableBuilder(
                    listenable: ThemeController.instance,
                    builder: (context, _) {
                      final isDarkMode =
                          ThemeController.instance.isDark;

                      return Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 3,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? AppColors.darkSurfaceElevated
                              : AppColors.lightBackground,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isDarkMode
                                  ? Icons.dark_mode_outlined
                                  : Icons.light_mode_outlined,
                              color: AppColors.accent,
                              size: 21,
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Text(
                                'Modo oscuro',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Switch.adaptive(
                              value: isDarkMode,
                              onChanged: (v) =>
                                  ThemeController.instance.setDark(v),
                            ),
                          ],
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

                  const SizedBox(height: 18),
                  const _SectionLabel(label: 'CUENTA'),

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

            // PIE
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              child: Column(
                children: [
                  Divider(
                    color: theme.dividerColor,
                    height: 1,
                  ),
                  const SizedBox(height: 15),
                  Text(
                    AppConstants.developerFooter,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 9,
                      letterSpacing: 1.3,
                      fontWeight: FontWeight.w600,
                      color: theme.textTheme.bodySmall?.color
                          ?.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 9),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.25,
          color: AppColors.accent.withValues(alpha: 0.85),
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

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        minLeadingWidth: 25,
        horizontalTitleGap: 12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        leading: Icon(
          icon,
          color: color ?? AppColors.accent,
          size: 21,
        ),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: color ?? theme.colorScheme.onSurface,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
