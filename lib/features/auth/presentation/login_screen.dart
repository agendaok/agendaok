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
  String? _error;

  static const _emailDomain = 'agendaok.app';

  String _emailFor(String username) =>
      '${username.trim().toLowerCase()}@$_emailDomain';

  Future<void> _submit() async {
    if (_loading) return;

    final username = _userCtrl.text.trim().toLowerCase();
    final password = _passCtrl.text;
    final pin = _pinCtrl.text.trim();

    if (username.isEmpty) {
      setState(() => _error = 'Ingresá tu usuario');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'La contraseña debe tener al menos 6 caracteres');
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

      // Buscar si el usuario ya existe
      final existingQuery = await fs
          .collection('users')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      if (existingQuery.docs.isNotEmpty) {
        // Usuario existente → solo user/pass
        await auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        // Usuario NO existe → flujo de registro con PIN
        if (pin.isEmpty) {
          throw 'No existe una cuenta con ese usuario. '
              'Si ya tenés cuenta, revisá que esté bien escrito. '
              'Si es tu primera vez, ingresá tu PIN de compra.';
        }
        if (pin.length != 4) {
          throw 'El PIN debe tener 4 dígitos.';
        }

        final pinDoc = await fs.collection('purchase_codes').doc(pin).get();
        if (!pinDoc.exists) {
          throw 'PIN inválido.';
        }
        final pinData = pinDoc.data()!;
        if (pinData['used'] == true) {
          throw 'Este PIN ya fue utilizado.';
        }

        // Crear cuenta en Auth
        final cred = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        // Crear doc de usuario (sin rubro todavía → onboarding lo completa)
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

        // Marcar PIN como usado
        await fs.collection('purchase_codes').doc(pin).update({
          'used': true,
          'usedBy': cred.user!.uid,
          'usedAt': FieldValue.serverTimestamp(),
        });
      }

      // Limpiar trial
      await TrialManager.clear();

      if (!mounted) return;
      context.go('/onboarding');
    } on FirebaseAuthException catch (e) {
      String msg = 'No se pudo iniciar sesión';
      if (e.code == 'user-not-found') msg = 'Usuario no encontrado';
      if (e.code == 'wrong-password') msg = 'Contraseña incorrecta';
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
            onPressed: () => context.go('/locked'),
          ),
          title: const Text('Ingresar'),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: theme.dividerColor),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.calendar_month_rounded,
                          color: AppColors.blue,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Ingresá a tu cuenta',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Si es tu primera vez, ingresá tu PIN de compra.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 28),

                    TextFormField(
                      controller: _userCtrl,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        hintText: 'Usuario',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passCtrl,
                      obscureText: !_showPass,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        hintText: 'Contraseña',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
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
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _pinCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      decoration: const InputDecoration(
                        hintText: 'PIN de compra (solo nuevos)',
                        prefixIcon: Icon(Icons.vpn_key_outlined),
                        counterText: '',
                      ),
                    ),

                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: isDark
                              ? AppColors.dangerSoft(true)
                              : AppColors.dangerSoft(false),
                        ),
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

                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : const Text('Ingresar'),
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