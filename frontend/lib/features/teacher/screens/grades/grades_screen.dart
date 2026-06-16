import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../providers/teacher_provider.dart';

class GradesScreen extends ConsumerWidget {
  final Map<String, dynamic> classData;
  const GradesScreen({super.key, required this.classData});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classId    = classData['id'].toString();
    final async      = ref.watch(classGradesProvider(classId));
    final studentsAsync = ref.watch(classStudentsProvider(classId));

    return Scaffold(
      appBar: AppBar(title: Text('Notes — ${classData['name']}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddGrade(context, ref, studentsAsync.valueOrNull ?? []),
        icon: const Icon(Icons.add), label: const Text('Ajouter une note'),
      ),
      body: async.when(
        loading: () => const ShimmerList(),
        error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(classGradesProvider(classId))),
        data:    (list) {
          if (list.isEmpty) return const EmptyState(message: 'Aucune note saisie.', icon: Icons.grade_outlined);
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(classGradesProvider(classId)),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final g     = list[i];
                final value = (g['value'] as num).toDouble();
                final color = value >= 16 ? AppColors.accent : value >= 10 ? AppColors.warning : AppColors.error;
                return Card(
                  child: ListTile(
                    leading: Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                      alignment: Alignment.center,
                      child: Text('${value.toStringAsFixed(1)}', style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 15)),
                    ),
                    title:    Text(g['student_name'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                    subtitle: Text('${g['subject']} • ${g['label']} • Trim. ${g['trimester']}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                      onPressed: () async {
                        final ok = await showConfirmDialog(context, title: 'Supprimer la note', content: 'Supprimer cette note ?');
                        if (!ok || !context.mounted) return;
                        try {
                          await ApiClient.deleteGrade(g['id'].toString());
                          ref.invalidate(classGradesProvider(classId));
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

  Future<void> _showAddGrade(BuildContext context, WidgetRef ref, List students) async {
    final classId = classData['id'].toString();
    final result = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => _GradeForm(classId: classId, subject: classData['subject'] ?? '', students: students),
    );
    if (result == true) ref.invalidate(classGradesProvider(classId));
  }
}

class _GradeForm extends StatefulWidget {
  final String classId, subject;
  final List students;
  const _GradeForm({required this.classId, required this.subject, required this.students});

  @override
  State<_GradeForm> createState() => _GradeFormState();
}

class _GradeFormState extends State<_GradeForm> {
  final _label = TextEditingController();
  final _value = TextEditingController();
  final _coeff = TextEditingController(text: '1');
  int?    _studentId;
  int     _trimester = 1;
  bool    _loading   = false;

  @override
  void dispose() { _label.dispose(); _value.dispose(); _coeff.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (_studentId == null || _label.text.isEmpty || _value.text.isEmpty) {
      showSnack(context, 'Remplissez tous les champs.', isError: true);
      return;
    }
    final v = double.tryParse(_value.text);
    if (v == null || v < 0 || v > 20) {
      showSnack(context, 'Note invalide (0-20).', isError: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await ApiClient.addGrade({
        'studentId': _studentId, 'classId': int.parse(widget.classId),
        'subject': widget.subject, 'label': _label.text,
        'value': v, 'coefficient': double.tryParse(_coeff.text) ?? 1,
        'trimester': _trimester,
      });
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
    child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Ajouter une note', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 20),
      DropdownButtonFormField<int>(
        decoration: const InputDecoration(labelText: 'Élève *'),
        items: widget.students.map<DropdownMenuItem<int>>((s) => DropdownMenuItem(value: s['id'] as int, child: Text('${s['first_name']} ${s['last_name']}'))).toList(),
        onChanged: (v) => setState(() => _studentId = v),
      ),
      const SizedBox(height: 12),
      TextField(controller: _label, decoration: const InputDecoration(labelText: 'Libellé (ex: Interrogation 1) *')),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: TextField(controller: _value, decoration: const InputDecoration(labelText: 'Note /20 *'), keyboardType: TextInputType.number)),
        const SizedBox(width: 12),
        Expanded(child: TextField(controller: _coeff, decoration: const InputDecoration(labelText: 'Coefficient'), keyboardType: TextInputType.number)),
      ]),
      const SizedBox(height: 12),
      DropdownButtonFormField<int>(
        value: _trimester,
        decoration: const InputDecoration(labelText: 'Trimestre'),
        items: const [DropdownMenuItem(value: 1, child: Text('1er trimestre')), DropdownMenuItem(value: 2, child: Text('2ème trimestre')), DropdownMenuItem(value: 3, child: Text('3ème trimestre'))],
        onChanged: (v) => setState(() => _trimester = v!),
      ),
      const SizedBox(height: 24),
      ElevatedButton(onPressed: _loading ? null : _save, child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Enregistrer la note')),
    ])),
  );
}
