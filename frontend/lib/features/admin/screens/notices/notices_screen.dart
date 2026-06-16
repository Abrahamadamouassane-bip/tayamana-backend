import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../providers/admin_provider.dart';

class NoticesScreen extends ConsumerWidget {
  const NoticesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(noticesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Annonces')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context, ref),
        icon: const Icon(Icons.add), label: const Text('Nouvelle annonce'),
      ),
      body: async.when(
        loading: () => const ShimmerList(),
        error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(noticesProvider)),
        data:    (list) {
          if (list.isEmpty) return const EmptyState(message: 'Aucune annonce.', icon: Icons.campaign_outlined);
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(noticesProvider),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final n = list[i];
                final typeColor = switch (n['type'] as String?) {
                  'warning' => AppColors.warning,
                  'event'   => AppColors.accent,
                  _         => AppColors.info,
                };
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(width: 4, height: 36, color: typeColor, margin: const EdgeInsets.only(right: 12)),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(n['title'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                          Text('${n['target_role']} • ${_formatDate(n['created_at'])}', style: Theme.of(context).textTheme.bodySmall),
                        ])),
                        Switch(
                          value: n['is_active'] == 1,
                          onChanged: (v) async {
                            try {
                              await ApiClient.toggleNotice(n['id'].toString(), v);
                              ref.invalidate(noticesProvider);
                            } on ApiException catch (e) {
                              if (context.mounted) showSnack(context, e.message, isError: true);
                            }
                          },
                        ),
                      ]),
                      const SizedBox(height: 8),
                      Text(n['content'] ?? '', style: Theme.of(context).textTheme.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        TextButton(
                          onPressed: () => _showForm(context, ref, notice: n),
                          child: const Text('Modifier'),
                        ),
                        TextButton(
                          onPressed: () async {
                            final ok = await showConfirmDialog(context, title: 'Supprimer', content: 'Supprimer cette annonce ?');
                            if (!ok || !context.mounted) return;
                            await ApiClient.deleteNotice(n['id'].toString());
                            ref.invalidate(noticesProvider);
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

  Future<void> _showForm(BuildContext context, WidgetRef ref, {Map? notice}) async {
    final result = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => _NoticeForm(notice: notice),
    );
    if (result == true) ref.invalidate(noticesProvider);
  }

  String _formatDate(dynamic d) {
    if (d == null) return '';
    try { return d.toString().substring(0, 10); } catch (_) { return ''; }
  }
}

class _NoticeForm extends StatefulWidget {
  final Map? notice;
  const _NoticeForm({this.notice});

  @override
  State<_NoticeForm> createState() => _NoticeFormState();
}

class _NoticeFormState extends State<_NoticeForm> {
  final _title   = TextEditingController();
  final _content = TextEditingController();
  String _type   = 'info';
  String _target = 'all';
  bool   _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.notice != null) {
      _title.text   = widget.notice!['title']   ?? '';
      _content.text = widget.notice!['content'] ?? '';
      _type   = widget.notice!['type']        ?? 'info';
      _target = widget.notice!['target_role'] ?? 'all';
    }
  }

  @override
  void dispose() { _title.dispose(); _content.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (_title.text.isEmpty || _content.text.isEmpty) {
      showSnack(context, 'Titre et contenu requis.', isError: true);
      return;
    }
    setState(() => _loading = true);
    final data = {'title': _title.text, 'content': _content.text, 'type': _type, 'targetRole': _target};
    try {
      if (widget.notice != null) {
        await ApiClient.updateNotice(widget.notice!['id'].toString(), {...data, 'isActive': widget.notice!['is_active'] == 1});
      } else {
        await ApiClient.createNotice(data);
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
    child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(widget.notice != null ? 'Modifier l\'annonce' : 'Nouvelle annonce', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 20),
      TextField(controller: _title,   decoration: const InputDecoration(labelText: 'Titre *')),
      const SizedBox(height: 12),
      TextField(controller: _content, decoration: const InputDecoration(labelText: 'Contenu *'), maxLines: 4),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: _type, decoration: const InputDecoration(labelText: 'Type'),
        items: const [DropdownMenuItem(value: 'info', child: Text('Info')), DropdownMenuItem(value: 'warning', child: Text('Avertissement')), DropdownMenuItem(value: 'event', child: Text('Événement'))],
        onChanged: (v) => setState(() => _type = v!),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: _target, decoration: const InputDecoration(labelText: 'Destinataires'),
        items: const [DropdownMenuItem(value: 'all', child: Text('Tous')), DropdownMenuItem(value: 'parent', child: Text('Parents')), DropdownMenuItem(value: 'student', child: Text('Élèves')), DropdownMenuItem(value: 'teacher', child: Text('Enseignants'))],
        onChanged: (v) => setState(() => _target = v!),
      ),
      const SizedBox(height: 24),
      ElevatedButton(onPressed: _loading ? null : _save, child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Publier')),
    ])),
  );
}
