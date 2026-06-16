import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../providers/admin_provider.dart';

class StudentsScreen extends ConsumerStatefulWidget {
  const StudentsScreen({super.key});

  @override
  ConsumerState<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends ConsumerState<StudentsScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(studentsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Élèves')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed:  () => _showForm(context, ref),
        icon:  const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(hintText: 'Rechercher un élève...', prefixIcon: Icon(Icons.search)),
            onChanged:  (v) => setState(() => _search = v.toLowerCase()),
          ),
        ),
        Expanded(child: async.when(
          loading: () => const ShimmerList(),
          error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(studentsProvider)),
          data:    (list) {
            final filtered = list.where((s) =>
              '${s['first_name']} ${s['last_name']} ${s['class_name'] ?? ''}'.toLowerCase().contains(_search),
            ).toList();
            if (filtered.isEmpty) return const EmptyState(message: 'Aucun élève trouvé.', icon: Icons.people_outline);
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(studentsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _StudentCard(
                  student: filtered[i],
                  onEdit:   () => _showForm(context, ref, student: filtered[i]),
                  onDelete: () => _delete(context, ref, filtered[i]),
                ),
              ),
            );
          },
        )),
      ]),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Map s) async {
    final ok = await showConfirmDialog(context, title: 'Supprimer l\'élève', content: 'Supprimer ${s['first_name']} ${s['last_name']} ?');
    if (!ok || !context.mounted) return;
    try {
      await ApiClient.deleteStudent(s['id'].toString());
      ref.invalidate(studentsProvider);
      if (context.mounted) showSnack(context, 'Élève supprimé.');
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, e.message, isError: true);
    }
  }

  Future<void> _showForm(BuildContext context, WidgetRef ref, {Map? student}) async {
    final classes = ref.read(classesProvider).valueOrNull ?? [];
    final result  = await showModalBottomSheet<bool>(
      context:       context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StudentForm(student: student, classes: classes),
    );
    if (result == true) ref.invalidate(studentsProvider);
  }
}

class _StudentCard extends StatelessWidget {
  final Map student;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _StudentCard({required this.student, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.primary.withOpacity(0.1),
        child: Text(
          '${student['first_name']?[0] ?? ''}${student['last_name']?[0] ?? ''}'.toUpperCase(),
          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
        ),
      ),
      title:    Text('${student['first_name']} ${student['last_name']}', style: Theme.of(context).textTheme.titleSmall),
      subtitle: Text(student['class_name'] ?? 'Sans classe', style: Theme.of(context).textTheme.bodyMedium),
      trailing: PopupMenuButton(
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'edit',   child: Text('Modifier')),
          const PopupMenuItem(value: 'delete', child: Text('Supprimer', style: TextStyle(color: AppColors.error))),
        ],
        onSelected: (v) { if (v == 'edit') onEdit(); else onDelete(); },
      ),
    ),
  );
}

class _StudentForm extends StatefulWidget {
  final Map? student;
  final List classes;
  const _StudentForm({this.student, required this.classes});

  @override
  State<_StudentForm> createState() => _StudentFormState();
}

class _StudentFormState extends State<_StudentForm> {
  final _first   = TextEditingController();
  final _last    = TextEditingController();
  int?   _classId;
  String? _gender;
  bool   _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.student != null) {
      _first.text   = widget.student!['first_name'] ?? '';
      _last.text    = widget.student!['last_name']  ?? '';
      _classId      = widget.student!['class_id'];
      _gender       = widget.student!['gender'];
    }
  }

  @override
  void dispose() { _first.dispose(); _last.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (_first.text.isEmpty || _last.text.isEmpty || _classId == null) {
      showSnack(context, 'Remplissez tous les champs obligatoires.', isError: true);
      return;
    }
    setState(() => _loading = true);
    final data = {'firstName': _first.text, 'lastName': _last.text, 'classId': _classId, 'gender': _gender};
    try {
      if (widget.student != null) {
        await ApiClient.updateStudent(widget.student!['id'].toString(), data);
      } else {
        await ApiClient.createStudent(data);
      }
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
      Text(widget.student != null ? 'Modifier l\'élève' : 'Ajouter un élève', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 20),
      TextField(controller: _first, decoration: const InputDecoration(labelText: 'Prénom *'), textCapitalization: TextCapitalization.words),
      const SizedBox(height: 12),
      TextField(controller: _last,  decoration: const InputDecoration(labelText: 'Nom *'), textCapitalization: TextCapitalization.words),
      const SizedBox(height: 12),
      DropdownButtonFormField<int>(
        value:       _classId,
        decoration:  const InputDecoration(labelText: 'Classe *'),
        items:       widget.classes.map<DropdownMenuItem<int>>((c) => DropdownMenuItem(value: c['id'] as int, child: Text(c['name'] ?? ''))).toList(),
        onChanged:   (v) => setState(() => _classId = v),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value:      _gender,
        decoration: const InputDecoration(labelText: 'Genre'),
        items:      const [DropdownMenuItem(value: 'M', child: Text('Masculin')), DropdownMenuItem(value: 'F', child: Text('Féminin'))],
        onChanged:  (v) => setState(() => _gender = v),
      ),
      const SizedBox(height: 24),
      ElevatedButton(
        onPressed: _loading ? null : _save,
        child:     _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Enregistrer'),
      ),
    ]),
  );
}
