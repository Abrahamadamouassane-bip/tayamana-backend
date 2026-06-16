import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_widgets.dart';

class AttendanceScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> classData;
  const AttendanceScreen({super.key, required this.classData});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  String _date = DateTime.now().toIso8601String().substring(0, 10);
  List   _records  = [];
  Map<int, String> _statuses = {};
  bool   _loading  = false;
  bool   _saving   = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _statuses = {}; });
    try {
      final data = await ApiClient.getAttendanceTeacher(widget.classData['id'].toString(), _date);
      setState(() {
        _records = data;
        _statuses = {for (final r in data) r['student_id'] as int: r['status'] as String? ?? 'present'};
      });
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ApiClient.markAttendance({
        'classId': widget.classData['id'],
        'date':    _date,
        'records': _statuses.entries.map((e) => {'studentId': e.key, 'status': e.value}).toList(),
      });
      if (mounted) showSnack(context, 'Présences enregistrées.');
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('Présences — ${widget.classData['name']}'),
      actions: [
        TextButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('Enregistrer', style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: GestureDetector(
          onTap: () async {
            final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime.now());
            if (d != null) { setState(() => _date = d.toIso8601String().substring(0,10)); _load(); }
          },
          child: InputDecorator(
            decoration: const InputDecoration(labelText: 'Date', prefixIcon: Icon(Icons.calendar_today)),
            child: Text(_date),
          ),
        ),
      ),
      // Quick action buttons
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => setState(() { for (final r in _records) _statuses[r['student_id'] as int] = 'present'; }), child: const Text('Tous présents'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton(onPressed: () => setState(() { for (final r in _records) _statuses[r['student_id'] as int] = 'absent'; }), child: const Text('Tous absents'))),
        ]),
      ),
      const SizedBox(height: 8),
      Expanded(
        child: _loading ? const ShimmerList() :
          _records.isEmpty ? const EmptyState(message: 'Aucun élève dans cette classe.') :
          ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: _records.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final r       = _records[i];
              final id      = r['student_id'] as int;
              final status  = _statuses[id] ?? 'present';
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: _statusColor(status).withOpacity(0.12),
                  child: Text(r['student_name']?[0] ?? '', style: TextStyle(color: _statusColor(status), fontWeight: FontWeight.w700)),
                ),
                title: Text(r['student_name'] ?? ''),
                trailing: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'present', icon: Icon(Icons.check,    size: 16)),
                    ButtonSegment(value: 'late',    icon: Icon(Icons.schedule, size: 16)),
                    ButtonSegment(value: 'absent',  icon: Icon(Icons.close,    size: 16)),
                  ],
                  selected: {status},
                  onSelectionChanged: (v) => setState(() => _statuses[id] = v.first),
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              );
            },
          ),
      ),
    ]),
  );

  Color _statusColor(String s) => switch (s) {
    'absent'  => AppColors.error,
    'late'    => AppColors.warning,
    'excused' => AppColors.info,
    _         => AppColors.accent,
  };
}
