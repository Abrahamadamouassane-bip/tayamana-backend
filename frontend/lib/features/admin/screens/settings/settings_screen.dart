import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../providers/admin_provider.dart';
import 'package:go_router/go_router.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _formKey     = GlobalKey<FormState>();
  final _schoolName  = TextEditingController();
  final _address     = TextEditingController();
  final _phone       = TextEditingController();
  final _email       = TextEditingController();
  final _currency    = TextEditingController();
  final _fee         = TextEditingController();
  bool  _loading     = false;
  bool  _initialized = false;

  @override
  void dispose() {
    for (final c in [_schoolName, _address, _phone, _email, _currency, _fee]) c.dispose();
    super.dispose();
  }

  void _init(Map<String, dynamic> s) {
    if (_initialized) return;
    _schoolName.text = s['school_name'] ?? '';
    _address.text    = s['address']     ?? '';
    _phone.text      = s['phone']       ?? '';
    _email.text      = s['email']       ?? '';
    _currency.text   = s['currency']    ?? 'FCFA';
    _fee.text        = s['academic_fee']?.toString() ?? '0';
    _initialized     = true;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ApiClient.updateSettings({
        'schoolName': _schoolName.text, 'address': _address.text,
        'phone': _phone.text, 'email': _email.text,
        'currency': _currency.text, 'academicFee': double.tryParse(_fee.text) ?? 0,
      });
      ref.invalidate(settingsProvider);
      if (mounted) showSnack(context, 'Paramètres enregistrés.');
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(settingsProvider)),
        data:    (s) {
          _init(s);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Informations de l\'école', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 20),
                TextFormField(controller: _schoolName, decoration: const InputDecoration(labelText: 'Nom de l\'établissement *'), validator: (v) => v!.isEmpty ? 'Requis' : null),
                const SizedBox(height: 12),
                TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Adresse')),
                const SizedBox(height: 12),
                TextFormField(controller: _phone, decoration: const InputDecoration(labelText: 'Téléphone'), keyboardType: TextInputType.phone),
                const SizedBox(height: 12),
                TextFormField(controller: _email, decoration: const InputDecoration(labelText: 'Email'), keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 24),
                Text('Scolarité', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                TextFormField(controller: _currency, decoration: const InputDecoration(labelText: 'Devise')),
                const SizedBox(height: 12),
                TextFormField(controller: _fee, decoration: const InputDecoration(labelText: 'Frais de scolarité annuels'), keyboardType: TextInputType.number),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _loading ? null : _save,
                  child:     _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Enregistrer'),
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),
                Text('Compte', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),
                _ActionTile(icon: Icons.lock_outline, label: 'Changer le mot de passe', onTap: () => _changePassword(context)),
                const SizedBox(height: 8),
                _ActionTile(
                  icon: Icons.logout, label: 'Se déconnecter', color: AppColors.error,
                  onTap: () async {
                    await ApiClient.logout();
                    if (context.mounted) context.go(AppRoutes.login);
                  },
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  Future<void> _changePassword(BuildContext context) async {
    final current = TextEditingController();
    final next    = TextEditingController();
    await showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Changer le mot de passe'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: current, obscureText: true, decoration: const InputDecoration(labelText: 'Mot de passe actuel')),
        const SizedBox(height: 12),
        TextField(controller: next,    obscureText: true, decoration: const InputDecoration(labelText: 'Nouveau mot de passe')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        TextButton(onPressed: () async {
          try {
            await ApiClient.changePassword(current: current.text, newPass: next.text);
            if (context.mounted) { Navigator.pop(context); showSnack(context, 'Mot de passe modifié.'); }
          } on ApiException catch (e) {
            if (context.mounted) showSnack(context, e.message, isError: true);
          }
        }, child: const Text('Confirmer')),
      ],
    ));
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String   label;
  final Color    color;
  final VoidCallback onTap;
  const _ActionTile({required this.icon, required this.label, required this.onTap, this.color = AppColors.textPrimary});

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading:  Icon(icon, color: color),
      title:    Text(label, style: TextStyle(color: color)),
      trailing: const Icon(Icons.chevron_right),
      onTap:    onTap,
    ),
  );
}
