import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/app_widgets.dart';

class CreatePasswordScreen extends StatefulWidget {
  final Map<String, String> extra;
  const CreatePasswordScreen({super.key, required this.extra});

  @override
  State<CreatePasswordScreen> createState() => _CreatePasswordScreenState();
}

class _CreatePasswordScreenState extends State<CreatePasswordScreen> {
  final _formKey  = GlobalKey<FormState>();
  final _pass     = TextEditingController();
  final _confirm  = TextEditingController();
  bool  _loading  = false;
  bool  _obscure1 = true;
  bool  _obscure2 = true;

  @override
  void dispose() { _pass.dispose(); _confirm.dispose(); super.dispose(); }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ApiClient.createPassword(
        userId:   widget.extra['userId']!,
        code:     widget.extra['code']!,
        password: _pass.text,
      );
      if (mounted) {
        showSnack(context, 'Mot de passe créé ! Connectez-vous.');
        context.go(AppRoutes.login);
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.extra['fullName'] ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Créer un mot de passe'), backgroundColor: Colors.transparent, elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (name.isNotEmpty) ...[
            Text('Bonjour, $name !', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text('Créez votre mot de passe pour accéder à l\'application.', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 32),
          ],
          Form(
            key: _formKey,
            child: Column(children: [
              TextFormField(
                controller:     _pass,
                obscureText:    _obscure1,
                textInputAction: TextInputAction.next,
                decoration:     InputDecoration(
                  labelText:  'Nouveau mot de passe',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure1 ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure1 = !_obscure1),
                  ),
                  helperText: '8 caractères min, une majuscule, un chiffre',
                ),
                validator: (v) {
                  if (v == null || v.length < 8) return 'Minimum 8 caractères.';
                  if (!v.contains(RegExp(r'[A-Z]'))) return 'Une majuscule requise.';
                  if (!v.contains(RegExp(r'[0-9]'))) return 'Un chiffre requis.';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller:     _confirm,
                obscureText:    _obscure2,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _create(),
                decoration:     InputDecoration(
                  labelText:  'Confirmer le mot de passe',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure2 ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure2 = !_obscure2),
                  ),
                ),
                validator: (v) => v != _pass.text ? 'Les mots de passe ne correspondent pas.' : null,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _loading ? null : _create,
                child: _loading
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                    : const Text('Confirmer'),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
