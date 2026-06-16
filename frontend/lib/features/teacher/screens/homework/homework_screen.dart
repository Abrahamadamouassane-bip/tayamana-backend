import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../providers/teacher_provider.dart';

class HomeworkScreen extends ConsumerWidget {
  final Map<String, dynamic> classData;
  const HomeworkScreen({super.key, required this.classData});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classId = classData['id'].toString();
    final async   = ref.watch(classHomeworkProvider(classId));

    return Scaffold(
      appBar: AppBar(title: Text('Devoirs — ${classData['name']}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context, ref, classId),
        icon: const Icon(Icons.add), label: const Text('Ajouter'),
      ),
      body: async.when(
        loading: () => const ShimmerList(),
        error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(classHomeworkProvider(classId))),
        data:    (list) {
          if (list.isEmpty) return const EmptyState(message: 'Aucun devoir.', icon: Icons.assignment_outlined);
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(classHomeworkProvider(classId)),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final h       = list[i];
                final dueDate = h['due_date'] as String? ?? '';
                final isPast  = dueDate.compareTo(DateTime.now().toIso8601String().substring(0,10)) < 0;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(h['subject'] ?? '', style: Theme.of(context).textTheme.titleSmall)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: (isPast ? AppColors.textHint : AppColors.warning).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('Pour le $dueDate',
                            style: TextStyle(fontSize: 11, color: isPast ? AppColors.textHint : AppColors.warning, fontWeight: FontWeight.w600)),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      Text(h['description'] ?? '', style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 8),
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        TextButton(
                          onPressed: () async {
                            final ok = await showConfirmDialog(context, title: 'Supprimer', content: 'Supprimer ce devoir ?');
                            if (!ok || !context.mounted) return;
                            try {
                              await ApiClient.deleteHomework(h['id'].toString());
                              ref.invalidate(classHomeworkProvider(classId));
                            } on ApiException catch (e) {
                              if (context.mounted) showSnack(context, e.message, isError: true);
                            }
                          },
                          style: TextButton.styleFrom(foregroundColor: AppColors.error),
                          child: const Text('Supprimer'),
                        ),
                      ]),
                    ]),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _showForm(BuildContext context, WidgetRef ref, String classId) async {
    final result = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => _HomeworkForm(classId: classId, subject: classData['subject'] ?? ''),
    );
    if (result == true) ref.invalidate(classHomeworkProvider(classId));
  }
}

class _HomeworkForm extends StatefulWidget {
  final String classId, subject;
  const _HomeworkForm({required this.classId, required this.subject});

  @override
  State<_HomeworkForm> createState() => _HomeworkFormState();
}

class _HomeworkFormState extends State<_HomeworkForm> {
  final _desc = TextEditingController();
  String? _dueDate;
  bool    _loading = false;

  @override
  void dispose() { _desc.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (_desc.text.isEmpty || _dueDate == null) {
      showSnack(context, 'Description et date requises.', isError: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await ApiClient.publishHomework({
        'classId': int.parse(widget.classId),
        'subject': widget.subject,
        'description': _desc.text,
        'dueDate': _dueDate,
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
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Publier un devoir', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text('Matière : ${widget.subject}', style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 20),
      TextField(controller: _desc, decoration: const InputDecoration(labelText: 'Description *'), maxLines: 3),
      const SizedBox(height: 12),
      GestureDetector(
        onTap: () async {
          final d = await showDatePicker(context: context, initialDate: DateTime.now().add(const Duration(days: 1)), firstDate: DateTime.now(), lastDate: DateTime(2030));
          if (d != null) setState(() => _dueDate = d.toIso8601String().substring(0,10));
        },
        child: InputDecorator(
          decoration: const InputDecoration(labelText: 'Date limite *', prefixIcon: Icon(Icons.event)),
          child: Text(_dueDate ?? 'Sélectionner une date'),
        ),
      ),
      const SizedBox(height: 24),
      ElevatedButton(onPressed: _loading ? null : _save, child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Publier le devoir')),
    ]),
  );
}
