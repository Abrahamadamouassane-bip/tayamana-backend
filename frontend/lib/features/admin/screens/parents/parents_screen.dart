import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../providers/admin_provider.dart';

class ParentsScreen extends ConsumerWidget {
  const ParentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(parentsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Parents')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showGenerateCode(context, ref),
        icon: const Icon(Icons.vpn_key_rounded), label: const Text('Générer un code'),
      ),
      body: async.when(
        loading: () => const ShimmerList(),
        error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(parentsProvider)),
        data:    (list) {
          if (list.isEmpty) return EmptyState(message: 'Aucun parent.', icon: Icons.family_restroom_outlined, actionLabel: 'Générer un code', onAction: () => _showGenerateCode(context, ref));
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(parentsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final p = list[i];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF8B5CF6).withOpacity(0.1),
                      child: Text((p['full_name']?[0] ?? 'P').toUpperCase(), style: const TextStyle(color: Color(0xFF8B5CF6), fontWeight: FontWeight.w700)),
                    ),
                    title:    Text(p['full_name'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                    subtitle: Text('${p['phone'] ?? ''} • ${p['children_count'] ?? 0} enfant(s)'),
                    trailing: p['is_first_login'] == 1
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: AppColors.warning.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                            child: const Text('Code non utilisé', style: TextStyle(fontSize: 11, color: AppColors.warning)),
                          )
                        : const Icon(Icons.check_circle, color: AppColors.accent, size: 20),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _showGenerateCode(BuildContext context, WidgetRef ref) async {
    final students = ref.read(studentsProvider).valueOrNull ?? [];
    final result = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => _GenerateCodeForm(students: students),
    );
    if (result == true) ref.invalidate(parentsProvider);
  }
}

class _GenerateCodeForm extends StatefulWidget {
  final List students;
  const _GenerateCodeForm({required this.students});

  @override
  State<_GenerateCodeForm> createState() => _GenerateCodeFormState();
}

class _GenerateCodeFormState extends State<_GenerateCodeForm> {
  final _name  = TextEditingController();
  final _phone = TextEditingController();
  int?   _studentId;
  bool   _loading = false;
  String? _code;

  @override
  void dispose() { _name.dispose(); _phone.dispose(); super.dispose(); }

  Future<void> _generate() async {
    if (_name.text.isEmpty || _phone.text.isEmpty) {
      showSnack(context, 'Nom et téléphone requis.', isError: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await ApiClient.generateParentCode({'fullName': _name.text, 'phone': _phone.text, if (_studentId != null) 'studentId': _studentId});
      setState(() { _code = res['code'] as String?; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
    child: _code != null ? Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 56),
      const SizedBox(height: 16),
      Text('Code généré !', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      const Text('Partagez ce code avec le parent.', style: TextStyle(color: AppColors.textSecondary)),
      const SizedBox(height: 24),
      GestureDetector(
        onTap: () { Clipboard.setData(ClipboardData(text: _code!)); showSnack(context, 'Code copié !'); },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
          decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(_code!, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: 5, color: AppColors.primary)),
            const SizedBox(width: 12),
            const Icon(Icons.copy, color: AppColors.primary),
          ]),
        ),
      ),
      const SizedBox(height: 24),
      ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Fermer')),
    ]) : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Générer un code parent', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 20),
      TextField(controller: _name,  decoration: const InputDecoration(labelText: 'Nom complet *'), textCapitalization: TextCapitalization.words),
      const SizedBox(height: 12),
      TextField(controller: _phone, decoration: const InputDecoration(labelText: 'Téléphone *'), keyboardType: TextInputType.phone),
      const SizedBox(height: 12),
      DropdownButtonFormField<int>(
        value: _studentId,
        decoration: const InputDecoration(labelText: 'Associer à un élève (optionnel)'),
        items: widget.students.map<DropdownMenuItem<int>>((s) => DropdownMenuItem(
          value: s['id'] as int,
          child: Text('${s['first_name']} ${s['last_name']}'),
        )).toList(),
        onChanged: (v) => setState(() => _studentId = v),
      ),
      const SizedBox(height: 24),
      ElevatedButton(onPressed: _loading ? null : _generate, child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Générer le code')),
    ]),
  );
}
