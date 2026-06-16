import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/network/api_client.dart';
import '../../../core/session/session_service.dart';
import '../../../core/widgets/app_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey  = GlobalKey<FormState>();
  final _phone    = TextEditingController();
  final _password = TextEditingController();
  bool  _loading  = false;
  bool  _obscure  = true;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final res = await ApiClient.login(phone: _phone.text.trim(), password: _password.text);
      final data = res['data'] as Map<String, dynamic>;
      await SessionService.save(
        accessToken:  data['accessToken'],
        refreshToken: data['refreshToken'],
        user:         data['user'] as Map<String, dynamic>,
      );
      if (mounted) context.go(_homeForRole(SessionService.role));
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 48),
          // Logo / header
          Center(
            child: Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                gradient: AppColors.adminGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.school_rounded, size: 44, color: Colors.white),
            ),
          ),
          const SizedBox(height: 32),
          Text('Bienvenue', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 8),
          Text('Connectez-vous à votre compte', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 40),

          Form(
            key: _formKey,
            child: Column(children: [
              TextFormField(
                controller:     _phone,
                keyboardType:   TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration:     const InputDecoration(
                  labelText:   'Numéro de téléphone',
                  prefixIcon:  Icon(Icons.phone_outlined),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Téléphone requis' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller:     _password,
                obscureText:    _obscure,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _login(),
                decoration:     InputDecoration(
                  labelText:   'Mot de passe',
                  prefixIcon:  const Icon(Icons.lock_outline),
                  suffixIcon:  IconButton(
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Mot de passe requis' : null,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _loading ? null : _login,
                child: _loading
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                    : const Text('Se connecter'),
              ),
            ]),
          ),

          const SizedBox(height: 24),
          Center(
            child: TextButton(
              onPressed: () => context.go(AppRoutes.uniqueCode),
              child: const Text('Première connexion ? Utiliser un code'),
            ),
          ),
        ]),
      ),
    ),
  );
}

String _homeForRole(String? role) => switch (role) {
  'admin'   => AppRoutes.adminDashboard,
  'teacher' => AppRoutes.teacherDashboard,
  'parent'  => AppRoutes.parentDashboard,
  'student' => AppRoutes.studentDashboard,
  _         => AppRoutes.login,
};
