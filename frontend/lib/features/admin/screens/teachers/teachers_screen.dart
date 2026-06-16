import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../providers/admin_provider.dart';

class TeachersScreen extends ConsumerStatefulWidget {
  const TeachersScreen({super.key});

  @override
  ConsumerState<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeachersScreenState extends ConsumerState<TeachersScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(teachersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Enseignants')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context, ref),
        icon: const Icon(Icons.add), label: const Text('Ajouter'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(hintText: 'Rechercher...', prefixIcon: Icon(Icons.search)),
            onChanged: (v) => setState(() => _search = v.toLowerCase()),
          ),
        ),
        Expanded(child: async.when(
          loading: () => const ShimmerList(),
          error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(teachersProvider)),
          data:    (list) {
            final filtered = list.where((t) => '${t['full_name']} ${t['subject'] ?? ''}'.toLowerCase().contains(_search)).toList();
            if (filtered.isEmpty) return const EmptyState(message: 'Aucun enseignant.', icon: Icons.school_outlined);
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(teachersProvider),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final t = filtered[i];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.warning.withOpacity(0.1),
                        child: Text((t['full_name']?[0] ?? 'E').toUpperCase(), style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w700)),
                      ),
                      title:    Text(t['full_name'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                      subtitle: Text('${t['subject'] ?? 'Matière non définie'} • ${t['assigned_classes'] ?? 'Aucune classe'}'),
                      trailing: PopupMenuButton(
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: 'edit',   child: Text('Modifier')),
                          const PopupMenuItem(value: 'delete', child: Text('Supprimer', style: TextStyle(color: AppColors.error))),
                        ],
                        onSelected: (v) async {
                          if (v == 'edit') {
                            _showForm(context, ref, teacher: t);
                          } else {
                            final ok = await showConfirmDialog(context, title: 'Supprimer', content: 'Supprimer ${t['full_name']} ?');
                            if (!ok || !context.mounted) return;
                            try {
                              await ApiClient.deleteTeacher(t['id'].toString());
                              ref.invalidate(teachersProvider);
                            } on ApiException catch (e) {
                              if (context.mounted) showSnack(context, e.message, isError: true);
                            }
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
            );
          },
        )),
      ]),
    );
  }

  Future<void> _showForm(BuildContext context, WidgetRef ref, {Map? teacher}) async {
    final result = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => _TeacherForm(teacher: teacher),
    );
    if (result == true) {
      ref.invalidate(teachersProvider);
      if (context.mounted && teacher == null) {
        // Show generated code if new teacher
      }
    }
  }
}

class _TeacherForm extends StatefulWidget {
  final Map? teacher;
  const _TeacherForm({this.teacher});

  @override
  State<_TeacherForm> createState() => _TeacherFormState();
}

class _TeacherFormState extends State<_TeacherForm> {
  final _name    = TextEditingController();
  final _phone   = TextEditingController();
  final _email   = TextEditingController();
  final _subject = TextEditingController();
  bool  _loading = false;
  Map?  _created;

  @override
  void initState() {
    super.initState();
    if (widget.teacher != null) {
      _name.text    = widget.teacher!['full_name']  ?? '';
      _phone.text   = widget.teacher!['phone']      ?? '';
      _email.text   = widget.teacher!['email']      ?? '';
      _subject.text = widget.teacher!['subject']    ?? '';
    }
  }

  @override
  void dispose() { _name.dispose(); _phone.dispose(); _email.dispose(); _subject.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (_name.text.isEmpty || _phone.text.isEmpty) {
      showSnack(context, 'Nom et téléphone requis.', isError: true);
      return;
    }
    setState(() => _loading = true);
    final data = {'fullName': _name.text, 'phone': _phone.text, 'email': _email.text.isEmpty ? null : _email.text, 'subject': _subject.text.isEmpty ? null : _subject.text};
    try {
      if (widget.teacher != null) {
        await ApiClient.updateTeacher(widget.teacher!['id'].toString(), data);
        if (mounted) Navigator.pop(context, true);
      } else {
        final res = await ApiClient.createTeacher(data);
        setState(() => _created = res);
      }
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
    child: _created != null ? _CodeResult(code: _created!['code'] as String, onDone: () => Navigator.pop(context, true)) : Column(
      mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.teacher != null ? 'Modifier l\'enseignant' : 'Ajouter un enseignant', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 20),
        TextField(controller: _name,    decoration: const InputDecoration(labelText: 'Nom complet *'), textCapitalization: TextCapitalization.words),
        const SizedBox(height: 12),
        TextField(controller: _phone,   decoration: const InputDecoration(labelText: 'Téléphone *'), keyboardType: TextInputType.phone),
        const SizedBox(height: 12),
        TextField(controller: _email,   decoration: const InputDecoration(labelText: 'Email'), keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 12),
        TextField(controller: _subject, decoration: const InputDecoration(labelText: 'Matière principale'), textCapitalization: TextCapitalization.sentences),
        const SizedBox(height: 24),
        ElevatedButton(onPressed: _loading ? null : _save, child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Enregistrer')),
      ],
    ),
  );
}

class _CodeResult extends StatelessWidget {
  final String code;
  final VoidCallback onDone;
  const _CodeResult({required this.code, required this.onDone});

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 56),
    const SizedBox(height: 16),
    Text('Enseignant créé !', style: Theme.of(context).textTheme.headlineSmall),
    const SizedBox(height: 8),
    const Text('Transmettez ce code à l\'enseignant pour sa première connexion.'),
    const SizedBox(height: 24),
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
      decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
      child: Text(code, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: 6, color: AppColors.primary)),
    ),
    const SizedBox(height: 24),
    ElevatedButton(onPressed: onDone, child: const Text('Fermer')),
  ]);
}
