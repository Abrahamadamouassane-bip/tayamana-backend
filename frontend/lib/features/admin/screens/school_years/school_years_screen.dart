import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../providers/admin_provider.dart';

class SchoolYearsScreen extends ConsumerWidget {
  const SchoolYearsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(schoolYearsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Années scolaires')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context, ref),
        icon: const Icon(Icons.add), label: const Text('Nouvelle année'),
      ),
      body: async.when(
        loading: () => const ShimmerList(),
        error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(schoolYearsProvider)),
        data:    (list) {
          if (list.isEmpty) return const EmptyState(message: 'Aucune année scolaire.', icon: Icons.calendar_today_outlined);
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(schoolYearsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final y = list[i];
                final isActive = y['is_active'] == 1;
                return Card(
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (isActive ? AppColors.accent : AppColors.textHint).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.calendar_today_rounded, color: isActive ? AppColors.accent : AppColors.textHint),
                    ),
                    title: Row(children: [
                      Text(y['label'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                      if (isActive) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                          child: const Text('Active', style: TextStyle(fontSize: 11, color: AppColors.accent, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ]),
                    subtitle: Text('${y['start_date']} → ${y['end_date']}'),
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
    final result = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => const _SchoolYearForm(),
    );
    if (result == true) ref.invalidate(schoolYearsProvider);
  }
}

class _SchoolYearForm extends StatefulWidget {
  const _SchoolYearForm();

  @override
  State<_SchoolYearForm> createState() => _SchoolYearFormState();
}

class _SchoolYearFormState extends State<_SchoolYearForm> {
  final _label = TextEditingController();
  String? _start, _end;
  bool _loading = false;

  @override
  void dispose() { _label.dispose(); super.dispose(); }

  Future<void> _pickDate(bool isStart) async {
    final d = await showDatePicker(
      context: context, initialDate: DateTime.now(),
      firstDate: DateTime(2020), lastDate: DateTime(2035),
    );
    if (d != null) setState(() => isStart ? _start = d.toIso8601String().substring(0,10) : _end = d.toIso8601String().substring(0,10));
  }

  Future<void> _save() async {
    if (_label.text.isEmpty || _start == null || _end == null) {
      showSnack(context, 'Tous les champs sont requis.', isError: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await ApiClient.createSchoolYear({'label': _label.text, 'startDate': _start, 'endDate': _end});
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
      Text('Nouvelle année scolaire', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 20),
      TextField(controller: _label, decoration: const InputDecoration(labelText: 'Libellé (ex: 2025-2026) *')),
      const SizedBox(height: 12),
      GestureDetector(
        onTap: () => _pickDate(true),
        child: InputDecorator(decoration: const InputDecoration(labelText: 'Date de début *', prefixIcon: Icon(Icons.calendar_today)), child: Text(_start ?? 'Sélectionner')),
      ),
      const SizedBox(height: 12),
      GestureDetector(
        onTap: () => _pickDate(false),
        child: InputDecorator(decoration: const InputDecoration(labelText: 'Date de fin *', prefixIcon: Icon(Icons.event)), child: Text(_end ?? 'Sélectionner')),
      ),
      const SizedBox(height: 24),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.warning.withOpacity(0.08), borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.warning.withOpacity(0.3))),
        child: const Row(children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 18),
          SizedBox(width: 8),
          Expanded(child: Text('Créer une nouvelle année désactivera l\'année en cours.', style: TextStyle(fontSize: 13, color: AppColors.warning))),
        ]),
      ),
      const SizedBox(height: 20),
      ElevatedButton(onPressed: _loading ? null : _save, child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Créer l\'année')),
    ]),
  );
}
