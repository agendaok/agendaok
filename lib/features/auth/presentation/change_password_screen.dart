
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _showCurrent = false;
  bool _showNew = false;
  bool _showConfirm = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _error = null;
      _saving = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null || user.email == null) {
        throw 'No hay sesión de Firebase activa.';
      }

      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: _currentCtrl.text,
      );

      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(_newCtrl.text);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contraseña actualizada')),
      );

      context.pop();
    } on FirebaseAuthException catch (e) {
      String msg = 'No se pudo cambiar la contraseña';

      if (e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        msg = 'La contraseña actual es incorrecta';
      } else if (e.code == 'weak-password') {
        msg = 'La nueva contraseña es muy débil';
      } else if (e.code == 'requires-recent-login') {
        msg = 'Volvé a iniciar sesión e intentá de nuevo';
      } else if (e.code == 'network-request-failed') {
        msg = 'Sin conexión a internet';
      }

      if (mounted) setState(() => _error = msg);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _sectionLabel(String text, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 20),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: isDark
              ? Colors.white54
              : const Color(0xFF858B95),
        ),
      ),
    );
  }

  Widget _passwordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool visible,
    required VoidCallback onToggle,
    required IconData icon,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: !visible,
      onChanged: onChanged,
      validator: validator,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        suffixIcon: IconButton(
          onPressed: onToggle,
          icon: Icon(
            visible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            size: 20,
            color: AppColors.gray,
          ),
        ),
      ),
    );
  }

  Widget _introCard(bool isDark) {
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
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.accentSoft(isDark),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              Icons.shield_outlined,
              color: AppColors.accent,
              size: 25,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Protegé tu cuenta',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Actualizá tu contraseña para mantener tu cuenta segura.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.gray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _requirement(bool satisfied, bool isDark) {
    return Row(
      children: [
        Icon(
          satisfied
              ? Icons.check_circle_rounded
              : Icons.circle_outlined,
          size: 15,
          color: satisfied
              ? AppColors.success
              : AppColors.gray,
        ),
        const SizedBox(width: 7),
        Text(
          'Al menos 6 caracteres',
          style: TextStyle(
            fontSize: 12,
            color: satisfied
                ? AppColors.success
                : AppColors.gray,
          ),
        ),
      ],
    );
  }

  Widget _errorCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft(isDark),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.danger.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.danger,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _trialContent(bool isDark, ThemeData theme) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Cambiar contraseña'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft(isDark),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 34,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Solo con una cuenta real',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'En modo prueba no hay una contraseña asociada. '
                    'Cuando compres AGENDA OK y crees tu cuenta, '
                    'vas a poder cambiarla desde acá.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.gray,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton(
                      onPressed: () => context.pop(),
                      child: const Text('Volver'),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    bool hasFirebaseSession = false;

    try {
      hasFirebaseSession =
          FirebaseAuth.instance.currentUser?.email != null;
    } catch (_) {
      hasFirebaseSession = false;
    }

    if (!hasFirebaseSession) {
      return _trialContent(isDark, theme);
    }

    final hasMinLength = _newCtrl.text.length >= 6;
    final confirmMatches = _confirmCtrl.text.isNotEmpty &&
        _confirmCtrl.text == _newCtrl.text;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Cambiar contraseña'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: [
                  _introCard(isDark),

                  _sectionLabel('Verificación', isDark),

                  _passwordField(
                    label: 'Contraseña actual',
                    hint: 'Ingresá tu contraseña actual',
                    controller: _currentCtrl,
                    visible: _showCurrent,
                    onToggle: () {
                      setState(() => _showCurrent = !_showCurrent);
                    },
                    icon: Icons.lock_outline_rounded,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Requerido';
                      return null;
                    },
                  ),

                  _sectionLabel('Nueva contraseña', isDark),

                  _passwordField(
                    label: 'Nueva contraseña',
                    hint: 'Ingresá una nueva contraseña',
                    controller: _newCtrl,
                    visible: _showNew,
                    onToggle: () {
                      setState(() => _showNew = !_showNew);
                    },
                    icon: Icons.lock_reset_rounded,
                    onChanged: (_) => setState(() {}),
                    validator: (v) {
                      if (v == null || v.length < 6) {
                        return 'Mínimo 6 caracteres';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 12),

                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: _requirement(hasMinLength, isDark),
                  ),

                  const SizedBox(height: 18),

                  _passwordField(
                    label: 'Confirmar contraseña',
                    hint: 'Repetí la nueva contraseña',
                    controller: _confirmCtrl,
                    visible: _showConfirm,
                    onToggle: () {
                      setState(() => _showConfirm = !_showConfirm);
                    },
                    icon: Icons.lock_reset_rounded,
                    onChanged: (_) => setState(() {}),
                    validator: (v) {
                      if (v != _newCtrl.text) {
                        return 'No coincide con la nueva';
                      }
                      return null;
                    },
                  ),

                  if (_confirmCtrl.text.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Row(
                        children: [
                          Icon(
                            confirmMatches
                                ? Icons.check_circle_rounded
                                : Icons.info_outline_rounded,
                            size: 15,
                            color: confirmMatches
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            confirmMatches
                                ? 'Las contraseñas coinciden'
                                : 'Las contraseñas no coinciden',
                            style: TextStyle(
                              fontSize: 12,
                              color: confirmMatches
                                  ? AppColors.success
                                  : AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_error != null) ...[
                    const SizedBox(height: 20),
                    _errorCard(isDark),
                  ],

                  const SizedBox(height: 28),

                  SizedBox(
                    height: 54,
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _saving
                          ? const SizedBox(
                              height: 21,
                              width: 21,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check_rounded, size: 19),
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
