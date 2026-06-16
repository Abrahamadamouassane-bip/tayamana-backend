import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../providers/admin_provider.dart';

class AbsencesScreen extends ConsumerStatefulWidget {
  const AbsencesScreen({super.key});

  @override
  ConsumerState<AbsencesScreen> createState() => _AbsencesScreenState();
}

class _AbsencesScreenState extends ConsumerState<AbsencesScreen> {
  Map?   _selectedClass;
  String _date = DateTime.now().toIso8601String().substring(0, 10);
  List   _records  = [];
  bool   _loading  = false;

  Future<void> _load() async {
    if (_selectedClass == null) return;
    setState(() { _loading = true; _records = []; });
    try {
      final data = await ApiClient.getAttendance(_selectedClass!['id'].toString(), _date);
      setState(() => _records = data);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _justify(Map record) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Justifier l\'absence'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Motif'), autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirmer')),
        ],
      ),
    );
    if (ok != true || ctrl.text.isEmpty || !mounted) return;
    try {
      await ApiClient.justifyAbsence({
        'studentId': record['student_id'], 'classId': _selectedClass!['id'],
        'date': _date, 'reason': ctrl.text,
      });
      _load();
      if (mounted) showSnack(context, 'Absence justifiée.');
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref.watch(classesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Absences')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            classesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error:   (e, _) => const SizedBox.shrink(),
              data:    (list) => DropdownButtonFormField<Map>(
                value: _selectedClass,
                decoration: const InputDecoration(labelText: 'Sélectionner une classe'),
                items: list.map<DropdownMenuItem<Map>>((c) => DropdownMenuItem(value: c as Map, child: Text(c['name'] ?? ''))).toList(),
                onChanged: (v) { setState(() => _selectedClass = v); _load(); },
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () async {
                final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime.now());
                if (d != null) { setState(() => _date = d.toIso8601String().substring(0, 10)); _load(); }
              },
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Date', prefixIcon: Icon(Icons.calendar_today)),
                child: Text(_date),
              ),
            ),
          ]),
        ),
        Expanded(
          child: _loading ? const ShimmerList() :
            _records.isEmpty ? EmptyState(
              message:  _selectedClass == null ? 'Sélectionnez une classe.' : 'Aucun enregistrement.',
              icon: Icons.event_busy_outlined,
            ) :
            ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: _records.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final r = _records[i];
                final status = r['status'] as String? ?? 'present';
                final color  = switch (status) {
                  'absent'  => AppColors.error,
                  'late'    => AppColors.warning,
                  'excused' => AppColors.info,
                  _         => AppColors.accent,
                };
                return Card(
                  child: ListTile(
                    leading: Container(
                      width: 12, height: 12,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                    title:    Text(r['student_name'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                    subtitle: r['reason'] != null ? Text(r['reason']!) : null,
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                        child: Text(_statusLabel(status), style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
                      ),
                      if (status == 'absent')
                        IconButton(icon: const Icon(Icons.edit_note, color: AppColors.info), onPressed: () => _justify(r)),
                    ]),
                  ),
                );
              },
            ),
        ),
      ]),
    );
  }

  String _statusLabel(String s) => switch (s) {
    'absent'  => 'Absent',
    'late'    => 'Retard',
    'excused' => 'Justifié',
    _         => 'Présent',
  };
}
