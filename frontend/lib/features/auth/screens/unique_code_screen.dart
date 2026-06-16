import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/app_widgets.dart';

class UniqueCodeScreen extends StatefulWidget {
  const UniqueCodeScreen({super.key});

  @override
  State<UniqueCodeScreen> createState() => _UniqueCodeScreenState();
}

class _UniqueCodeScreenState extends State<UniqueCodeScreen> {
  final _ctrl    = TextEditingController();
  bool  _loading = false;

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _validate() async {
    if (_ctrl.text.trim().isEmpty) return;
    setState(() => _loading = true);
    try {
      final res  = await ApiClient.validateCode(_ctrl.text.trim());
      final user = res['data'] as Map<String, dynamic>;
      if (mounted) {
        context.go(AppRoutes.createPassword, extra: {
          'userId':   user['id'].toString(),
          'code':     _ctrl.text.trim(),
          'fullName': user['full_name'] as String? ?? '',
        });
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Code unique'), backgroundColor: Colors.transparent, foregroundColor: AppColors.textPrimary, elevation: 0),
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            const Icon(Icons.info_outline, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Entrez le code unique fourni par l\'administrateur de votre établissement.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.primary),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 40),
        Text('Code d\'accès', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text('Ce code vous a été remis lors de votre inscription.', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 24),
        TextFormField(
          controller:   _ctrl,
          autofocus:    true,
          textCapitalization: TextCapitalization.characters,
          style:        const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: 4),
          textAlign:    TextAlign.center,
          decoration:   const InputDecoration(hintText: 'P12AB3', prefixIcon: Icon(Icons.vpn_key_outlined)),
          onFieldSubmitted: (_) => _validate(),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: _loading ? null : _validate,
          child: _loading
              ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
              : const Text('Valider le code'),
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: () => context.go(AppRoutes.login),
            child: const Text('J\'ai déjà un compte'),
          ),
        ),
      ]),
    ),
  );
}
