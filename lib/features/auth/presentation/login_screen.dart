
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/trial/trial_manager.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();

  bool _showPass = false;
  bool _loading = false;
  bool _acceptedLegal = false;
  String? _error;

  static const _emailDomain = 'agendaok.app';

  String _emailFor(String username) =>
      '${username.trim().toLowerCase()}@$_emailDomain';

  Future<void> _submit() async {
    if (_loading) return;

    if (!_acceptedLegal) {
      setState(() {
        _error = 'Debés aceptar los Términos y Condiciones '
            'y la Política de Privacidad para continuar.';
      });
      return;
    }

    final username = _userCtrl.text.trim().toLowerCase();
    final password = _passCtrl.text;
    final pin = _pinCtrl.text.trim();

    if (username.isEmpty) {
      setState(() => _error = 'Ingresá tu usuario');
      return;
    }

    if (password.length < 6) {
      setState(() => _error =
          'La contraseña debe tener al menos 6 caracteres');
      return;
    }

    setState(() {
      _error = null;
      _loading = true;
    });

    try {
      final auth = FirebaseAuth.instance;
      final fs = FirebaseFirestore.instance;
      final email = _emailFor(username);

      final existingQuery = await fs
          .collection('users')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      if (existingQuery.docs.isNotEmpty) {
        await auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        if (pin.isEmpty) {
          throw 'No existe una cuenta con ese usuario. '
              'Si ya tenés cuenta, revisá que esté bien escrito. '
              'Si es tu primera vez, ingresá tu PIN de compra.';
        }

        if (pin.length != 4) {
          throw 'El PIN debe tener 4 dígitos.';
        }

        final pinDoc =
            await fs.collection('purchase_codes').doc(pin).get();

        if (!pinDoc.exists) {
          throw 'PIN inválido.';
        }

        final pinData = pinDoc.data()!;

        if (pinData['used'] == true) {
          throw 'Este PIN ya fue utilizado.';
        }

        final cred = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        await fs.collection('users').doc(cred.user!.uid).set({
          'uid': cred.user!.uid,
          'username': username,
          'rubro': null,
          'rubroSet': false,
          'businessName': '',
          'whatsapp': '',
          'slotsEnabled': false,
          'professionalsEnabled': false,
          'weeklySchedule': <String, dynamic>{},
          'createdAt': FieldValue.serverTimestamp(),
        });

        await fs.collection('purchase_codes').doc(pin).update({
          'used': true,
          'usedBy': cred.user!.uid,
          'usedAt': FieldValue.serverTimestamp(),
        });
      }

      await TrialManager.clear();

      if (!mounted) return;
      context.go('/onboarding');
    } on FirebaseAuthException catch (e) {
      String msg = 'No se pudo iniciar sesión';

      if (e.code == 'user-not-found') {
        msg = 'Usuario no encontrado';
      }
      if (e.code == 'wrong-password') {
        msg = 'Contraseña incorrecta';
      }
      if (e.code == 'email-already-in-use') {
        msg = 'Ese usuario ya existe. Probá iniciar sesión sin PIN.';
      }
      if (e.code == 'invalid-credential') {
        msg = 'Usuario o contraseña incorrectos';
      }

      setState(() => _error = msg);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.go('/dashboard'),
          ),
          title: const Text('Ingresar'),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),

                    // LOGO
                    Center(
                      child: Image.asset(
                        isDark
                            ? 'assets/logodark.webp'
                            : 'assets/logo.webp',
                        width: 210,
                        height: 105,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                      ),
                    ),

                    const SizedBox(height: 28),

                    Text(
                      'Bienvenido de nuevo',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.7,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Ingresá a tu cuenta para continuar.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.58,
                        ),
                      ),
                    ),

                    const SizedBox(height: 34),

                    _FieldLabel(label: 'USUARIO'),
                    const SizedBox(height: 8),

                    TextFormField(
                      controller: _userCtrl,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        hintText: 'Tu nombre de usuario',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),

                    const SizedBox(height: 20),

                    _FieldLabel(label: 'CONTRASEÑA'),
                    const SizedBox(height: 8),

                    TextFormField(
                      controller: _passCtrl,
                      obscureText: !_showPass,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        hintText: 'Tu contraseña',
                        prefixIcon:
                            const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _showPass
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.gray,
                          ),
                          onPressed: () =>
                              setState(() => _showPass = !_showPass),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    _FieldLabel(label: 'PIN DE COMPRA'),
                    const SizedBox(height: 8),

                    TextFormField(
                      controller: _pinCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      decoration: const InputDecoration(
                        hintText: 'Solo para cuentas nuevas',
                        prefixIcon: Icon(Icons.vpn_key_outlined),
                        counterText: '',
                      ),
                    ),

                    const SizedBox(height: 22),

                    // ACEPTACIÓN OBLIGATORIA DE DOCUMENTOS LEGALES
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: _acceptedLegal
                              ? AppColors.blue.withValues(alpha: 0.45)
                              : theme.dividerColor.withValues(
                                  alpha: 0.45,
                                ),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Checkbox(
                            value: _acceptedLegal,
                            activeColor: AppColors.blue,
                            onChanged: _loading
                                ? null
                                : (value) {
                                    setState(() {
                                      _acceptedLegal = value ?? false;
                                      _error = null;
                                    });
                                  },
                          ),
                          Expanded(
                            child: Wrap(
                              crossAxisAlignment:
                                  WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Acepto los ',
                                  style: theme.textTheme.bodySmall,
                                ),
                                InkWell(
                                  onTap: () => context.push('/terms'),
                                  child: const Text(
                                    'Términos y Condiciones',
                                    style: TextStyle(
                                      color: AppColors.blue,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                                Text(
                                  ' y la ',
                                  style: theme.textTheme.bodySmall,
                                ),
                                InkWell(
                                  onTap: () => context.push('/privacy'),
                                  child: const Text(
                                    'Política de Privacidad',
                                    style: TextStyle(
                                      color: AppColors.blue,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                                Text(
                                  '.',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: AppColors.dangerSoft(isDark),
                          border: Border.all(
                            color: AppColors.danger.withValues(
                              alpha: 0.18,
                            ),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: AppColors.danger,
                              size: 19,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  color: AppColors.danger,
                                  fontSize: 12.5,
                                  height: 1.45,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    const SizedBox(height: 8),

                    SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        onPressed:
                            _loading || !_acceptedLegal ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: _loading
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
                                  Text(
                                    'Ingresar',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(width: 9),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 19,
                                  ),
                                ],
                              ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    Text(
                      'AGENDAOK',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        letterSpacing: 2.5,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.35,
                        ),
                      ),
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

class _FieldLabel extends StatelessWidget {
  final String label;

  const _FieldLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Text(
      label,
      style: theme.textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
      ),
    );
  }
}
