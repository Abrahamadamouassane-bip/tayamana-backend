import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_widgets.dart';
import '../providers/parent_provider.dart';

class ChildDetailScreen extends ConsumerWidget {
  final String childId, childName;
  const ChildDetailScreen({super.key, required this.childId, required this.childName});

  @override
  Widget build(BuildContext context, WidgetRef ref) => DefaultTabController(
    length: 4,
    child: Scaffold(
      appBar: AppBar(
        title: Text(childName),
        bottom: const TabBar(
          isScrollable: true,
          tabs: [
            Tab(text: 'Notes'),
            Tab(text: 'Absences'),
            Tab(text: 'Devoirs'),
            Tab(text: 'Paiements'),
          ],
        ),
      ),
      body: TabBarView(children: [
        _GradesTab(childId: childId, ref: ref),
        _AbsencesTab(childId: childId, ref: ref),
        _HomeworkTab(childId: childId, ref: ref),
        _PaymentsTab(childId: childId, ref: ref),
      ]),
    ),
  );
}

class _GradesTab extends ConsumerWidget {
  final String childId;
  const _GradesTab({required this.childId, required WidgetRef ref});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(childGradesProvider(childId));
    return async.when(
      loading: () => const ShimmerList(),
      error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(childGradesProvider(childId))),
      data:    (list) {
        if (list.isEmpty) return const EmptyState(message: 'Aucune note.', icon: Icons.grade_outlined);
        final avg = list.isEmpty ? 0.0 : list.fold<double>(0, (s, g) => s + (g['value'] as num).toDouble()) / list.length;
        return Column(children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(gradient: AppColors.parentGradient, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 32),
              const SizedBox(width: 16),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Moyenne générale', style: TextStyle(color: Colors.white70, fontSize: 13)),
                Text('${avg.toStringAsFixed(2)}/20', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
              ]),
            ]),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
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
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                      child: Text('${value.toStringAsFixed(1)}', style: TextStyle(fontWeight: FontWeight.w800, color: color)),
                    ),
                    title:    Text(g['subject'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                    subtitle: Text('${g['label']} • Trim. ${g['trimester']} • ${g['teacher_name']}'),
                    trailing: Text('Coef. ${g['coefficient']}', style: Theme.of(context).textTheme.bodySmall),
                  ),
                );
              },
            ),
          ),
        ]);
      },
    );
  }
}

class _AbsencesTab extends ConsumerWidget {
  final String childId;
  const _AbsencesTab({required this.childId, required WidgetRef ref});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(childAbsencesProvider(childId));
    return async.when(
      loading: () => const ShimmerList(),
      error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(childAbsencesProvider(childId))),
      data:    (list) {
        if (list.isEmpty) return const EmptyState(message: 'Aucune absence.', icon: Icons.event_available_outlined);
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final a      = list[i];
            final status = a['status'] as String? ?? 'absent';
            final color  = switch (status) {
              'excused' => AppColors.info,
              'late'    => AppColors.warning,
              _         => AppColors.error,
            };
            return Card(
              child: ListTile(
                leading: Icon(status == 'excused' ? Icons.check_circle_outline : Icons.cancel_outlined, color: color),
                title:    Text(a['date'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                subtitle: a['reason'] != null ? Text(a['reason']!) : null,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                  child: Text(_statusLabel(status), style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _statusLabel(String s) => switch (s) { 'excused' => 'Justifié', 'late' => 'Retard', _ => 'Absent' };
}

class _HomeworkTab extends ConsumerWidget {
  final String childId;
  const _HomeworkTab({required this.childId, required WidgetRef ref});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(childHomeworkProvider(childId));
    return async.when(
      loading: () => const ShimmerList(),
      error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(childHomeworkProvider(childId))),
      data:    (list) {
        if (list.isEmpty) return const EmptyState(message: 'Aucun devoir.', icon: Icons.assignment_outlined);
        return ListView.separated(
          padding: const EdgeInsets.all(16),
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
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(h['subject'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                    Text('Pour le $dueDate', style: TextStyle(fontSize: 12, color: isPast ? AppColors.textHint : AppColors.warning, fontWeight: FontWeight.w600)),
                  ]),
                  const SizedBox(height: 6),
                  Text(h['description'] ?? '', style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 4),
                  Text(h['teacher_name'] ?? '', style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
            );
          },
        );
      },
    );
  }
}

class _PaymentsTab extends ConsumerWidget {
  final String childId;
  const _PaymentsTab({required this.childId, required WidgetRef ref});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(childPaymentsProvider(childId));
    return async.when(
      loading: () => const ShimmerList(),
      error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(childPaymentsProvider(childId))),
      data:    (list) {
        if (list.isEmpty) return const EmptyState(message: 'Aucun paiement.', icon: Icons.payments_outlined);
        final total = list.fold<double>(0, (s, p) => s + ((p['amount'] as num?) ?? 0).toDouble());
        return Column(children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(gradient: AppColors.parentGradient, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 32),
              const SizedBox(width: 16),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Total payé', style: TextStyle(color: Colors.white70, fontSize: 13)),
                Text('${total.toStringAsFixed(0)} FCFA', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
              ]),
            ]),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final p = list[i];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.check_circle, color: AppColors.accent),
                    title:    Text('Tranche ${p['tranche']}', style: Theme.of(context).textTheme.titleSmall),
                    subtitle: Text('${p['payment_date']} • ${p['school_year']}'),
                    trailing: Text('${(p['amount'] as num).toStringAsFixed(0)} FCFA',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.accent)),
                  ),
                );
              },
            ),
          ),
        ]);
      },
    );
  }
}
