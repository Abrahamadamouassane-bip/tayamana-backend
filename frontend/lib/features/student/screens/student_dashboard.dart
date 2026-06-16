import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/network/api_client.dart';
import '../../../core/session/session_service.dart';
import '../../../core/widgets/app_widgets.dart';
import '../providers/student_provider.dart';

class StudentDashboard extends ConsumerWidget {
  const StudentDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => DefaultTabController(
    length: 4,
    child: Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverToBoxAdapter(
            child: GradientHeader(
              gradient: AppColors.studentGradient,
              title:    'Mon Espace',
              subtitle: SessionService.user?['fullName'] ?? 'Élève',
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: () async { await ApiClient.logout(); if (context.mounted) context.go(AppRoutes.login); },
                ),
              ],
            ),
          ),
          const SliverToBoxAdapter(
            child: TabBar(
              tabs: [Tab(text: 'Notes'), Tab(text: 'Devoirs'), Tab(text: 'Emploi du temps'), Tab(text: 'Annonces')],
              isScrollable: true,
            ),
          ),
        ],
        body: TabBarView(children: [
          _GradesTab(ref: ref),
          _HomeworkTab(ref: ref),
          _ScheduleTab(ref: ref),
          _NoticesTab(ref: ref),
        ]),
      ),
    ),
  );
}

class _GradesTab extends ConsumerWidget {
  const _GradesTab({required WidgetRef ref});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(studentGradesProvider);
    return async.when(
      loading: () => const ShimmerList(),
      error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(studentGradesProvider)),
      data:    (list) {
        if (list.isEmpty) return const EmptyState(message: 'Aucune note disponible.', icon: Icons.grade_outlined);
        final avg = list.fold<double>(0, (s, g) => s + (g['value'] as num).toDouble()) / list.length;

        // Group by trimester
        final byTrimester = <int, List>{};
        for (final g in list) {
          final t = g['trimester'] as int? ?? 1;
          (byTrimester[t] ??= []).add(g);
        }

        return CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(gradient: AppColors.studentGradient, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 32),
                const SizedBox(width: 16),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Moyenne générale', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  Text('${avg.toStringAsFixed(2)}/20', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                ]),
              ]),
            ),
          ),
          for (final entry in byTrimester.entries.toList()..sort((a, b) => a.key.compareTo(b.key))) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text('Trimestre ${entry.key}', style: Theme.of(context).textTheme.titleMedium),
              ),
            ),
            SliverList(delegate: SliverChildBuilderDelegate((_, i) {
              final g     = entry.value[i];
              final value = (g['value'] as num).toDouble();
              final color = value >= 16 ? AppColors.accent : value >= 10 ? AppColors.warning : AppColors.error;
              return Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Card(
                  child: ListTile(
                    leading: Container(
                      width: 44, height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                      child: Text(value.toStringAsFixed(1), style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 15)),
                    ),
                    title:    Text(g['subject'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                    subtitle: Text('${g['label']} • ${g['teacher_name']}'),
                    trailing: Text('Coef. ${g['coefficient']}', style: Theme.of(context).textTheme.bodySmall),
                  ),
                ),
              );
            }, childCount: entry.value.length)),
          ],
        ]);
      },
    );
  }
}

class _HomeworkTab extends ConsumerWidget {
  const _HomeworkTab({required WidgetRef ref});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(studentHomeworkProvider);
    return async.when(
      loading: () => const ShimmerList(),
      error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(studentHomeworkProvider)),
      data:    (list) {
        if (list.isEmpty) return const EmptyState(message: 'Aucun devoir.', icon: Icons.assignment_outlined);
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final h      = list[i];
            final due    = h['due_date'] as String? ?? '';
            final isPast = due.compareTo(DateTime.now().toIso8601String().substring(0,10)) < 0;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(h['subject'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: (isPast ? AppColors.textHint : AppColors.warning).withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                      child: Text('Pour le $due', style: TextStyle(fontSize: 11, color: isPast ? AppColors.textHint : AppColors.warning, fontWeight: FontWeight.w600)),
                    ),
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

class _ScheduleTab extends ConsumerWidget {
  const _ScheduleTab({required WidgetRef ref});

  static const _days = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(studentScheduleProvider);
    return async.when(
      loading: () => const ShimmerList(),
      error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(studentScheduleProvider)),
      data:    (list) {
        if (list.isEmpty) return const EmptyState(message: 'Emploi du temps non disponible.', icon: Icons.schedule_outlined);
        final byDay = <String, List>{};
        for (final s in list) {
          final d = s['day_of_week'] as String? ?? '';
          (byDay[d] ??= []).add(s);
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: _days.where(byDay.containsKey).map((day) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(_capitalize(day), style: Theme.of(context).textTheme.titleMedium),
            ),
            ...byDay[day]!.map((s) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppColors.studentGradient.colors.first.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: Text('${s['start_time']?.toString().substring(0,5)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.warning)),
                ),
                title:    Text(s['subject'] ?? ''),
                subtitle: Text('${s['start_time']?.toString().substring(0,5)} - ${s['end_time']?.toString().substring(0,5)} ${s['room'] != null ? '• ${s['room']}' : ''}'),
                trailing: Text(s['teacher_name'] ?? '', style: Theme.of(context).textTheme.bodySmall),
              ),
            )),
          ])).toList(),
        );
      },
    );
  }

  String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _NoticesTab extends ConsumerWidget {
  const _NoticesTab({required WidgetRef ref});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(studentNoticesProvider);
    return async.when(
      loading: () => const ShimmerList(),
      error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(studentNoticesProvider)),
      data:    (list) {
        if (list.isEmpty) return const EmptyState(message: 'Aucune annonce.', icon: Icons.campaign_outlined);
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final n = list[i];
            final color = switch (n['type'] as String?) { 'warning' => AppColors.warning, 'event' => AppColors.accent, _ => AppColors.info };
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 4, height: 48, color: color, margin: const EdgeInsets.only(right: 12)),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(n['title'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 4),
                    Text(n['content'] ?? '', style: Theme.of(context).textTheme.bodyMedium, maxLines: 3, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Text(n['created_at']?.toString().substring(0,10) ?? '', style: Theme.of(context).textTheme.bodySmall),
                  ])),
                ]),
              ),
            );
          },
        );
      },
    );
  }
}
