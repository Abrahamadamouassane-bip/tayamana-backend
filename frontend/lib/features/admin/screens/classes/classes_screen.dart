import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../providers/admin_provider.dart';

class ClassesScreen extends ConsumerWidget {
  const ClassesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(classesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Classes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context, ref),
        icon: const Icon(Icons.add), label: const Text('Ajouter'),
      ),
      body: async.when(
        loading: () => const ShimmerList(),
        error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(classesProvider)),
        data:    (list) {
          if (list.isEmpty) return const EmptyState(message: 'Aucune classe.', icon: Icons.class_outlined);
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(classesProvider),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final c = list[i];
                return Card(
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.class_rounded, color: AppColors.accent),
                    ),
                    title:    Text(c['name'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                    subtitle: Text('${c['student_count'] ?? 0} élèves • ${c['level'] ?? ''}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.error),
                      onPressed: () async {
                        final ok = await showConfirmDialog(context, title: 'Supprimer la classe', content: 'Supprimer ${c['name']} ?');
                        if (!ok || !context.mounted) return;
                        try {
                          await ApiClient.deleteClass(c['id'].toString());
                          ref.invalidate(classesProvider);
                        } on ApiException catch (e) {
                          if (context.mounted) showSnack(context, e.message, isError: true);
                        }
                      },
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _showForm(BuildContext context, WidgetRef ref) async {
    final schoolYears = ref.read(schoolYearsProvider).valueOrNull ?? [];
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ClassForm(schoolYears: schoolYears),
    );
    if (result == true) ref.invalidate(classesProvider);
  }
}

class _ClassForm extends StatefulWidget {
  final List schoolYears;
  const _ClassForm({required this.schoolYears});

  @override
  State<_ClassForm> createState() => _ClassFormState();
}

class _ClassFormState extends State<_ClassForm> {
  final _name    = TextEditingController();
  final _section = TextEditingController();
  String? _level;
  int?    _yearId;
  bool    _loading = false;

  static const _levels = [
    ('maternelle', 'Maternelle'), ('primaire', 'Primaire'),
    ('college_6', '6ème'), ('college_5', '5ème'), ('college_4', '4ème'), ('college_3', '3ème'),
    ('lycee_seconde', 'Seconde'), ('lycee_premiere', 'Première'), ('lycee_terminale', 'Terminale'),
  ];

  @override
  void dispose() { _name.dispose(); _section.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (_name.text.isEmpty || _level == null || _yearId == null) {
      showSnack(context, 'Remplissez tous les champs.', isError: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await ApiClient.createClass({'name': _name.text, 'level': _level, 'section': _section.text.isEmpty ? null : _section.text, 'schoolYearId': _yearId});
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Ajouter une classe', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 20),
      TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nom de la classe *')),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        decoration: const InputDecoration(labelText: 'Niveau *'),
        items:      _levels.map((l) => DropdownMenuItem(value: l.$1, child: Text(l.$2))).toList(),
        onChanged:  (v) => setState(() => _level = v),
      ),
      const SizedBox(height: 12),
      TextField(controller: _section, decoration: const InputDecoration(labelText: 'Section (A, B...)')),
      const SizedBox(height: 12),
      DropdownButtonFormField<int>(
        decoration: const InputDecoration(labelText: 'Année scolaire *'),
        items:      widget.schoolYears.map<DropdownMenuItem<int>>((y) => DropdownMenuItem(value: y['id'] as int, child: Text(y['label'] ?? ''))).toList(),
        onChanged:  (v) => setState(() => _yearId = v),
      ),
      const SizedBox(height: 24),
      ElevatedButton(onPressed: _loading ? null : _save, child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Créer la classe')),
    ]),
  );
}
