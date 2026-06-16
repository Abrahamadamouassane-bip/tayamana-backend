import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/network/api_client.dart';
import '../../../core/session/session_service.dart';
import '../../../core/widgets/app_widgets.dart';
import '../providers/teacher_provider.dart';

class TeacherDashboard extends ConsumerWidget {
  const TeacherDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classesAsync = ref.watch(myClassesProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(myClassesProvider),
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: GradientHeader(
              gradient: AppColors.teacherGradient,
              title:    'Mes Classes',
              subtitle: SessionService.user?['fullName'] ?? 'Enseignant',
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: () async { await ApiClient.logout(); if (context.mounted) context.go(AppRoutes.login); },
                ),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: classesAsync.when(
              loading: () => const SliverToBoxAdapter(child: ShimmerList()),
              error:   (e, _) => SliverToBoxAdapter(child: ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(myClassesProvider))),
              data:    (list) => list.isEmpty
                  ? const SliverToBoxAdapter(child: EmptyState(message: 'Aucune classe assignée.', icon: Icons.class_outlined))
                  : SliverList(delegate: SliverChildBuilderDelegate(
                      (_, i) => _ClassCard(classData: list[i] as Map<String, dynamic>),
                      childCount: list.length,
                    )),
            ),
          ),
        ]),
      ),
    );
  }
}

class _ClassCard extends StatelessWidget {
  final Map<String, dynamic> classData;
  const _ClassCard({required this.classData});

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.class_rounded, color: AppColors.accent),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(classData['name'] ?? '', style: Theme.of(context).textTheme.titleMedium),
            Text('${classData['subject'] ?? ''} • ${classData['student_count'] ?? 0} élèves',
              style: Theme.of(context).textTheme.bodyMedium),
          ])),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _ActionBtn(icon: Icons.how_to_reg_rounded, label: 'Présences',  color: AppColors.info,    onTap: () => context.go(AppRoutes.teacherAttendance, extra: classData))),
          const SizedBox(width: 8),
          Expanded(child: _ActionBtn(icon: Icons.grade_rounded,       label: 'Notes',     color: AppColors.warning, onTap: () => context.go(AppRoutes.teacherGrades,    extra: classData))),
          const SizedBox(width: 8),
          Expanded(child: _ActionBtn(icon: Icons.assignment_rounded,  label: 'Devoirs',   color: AppColors.accent,  onTap: () => context.go(AppRoutes.teacherHomework,  extra: classData))),
        ]),
      ]),
    ),
  );
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String   label;
  final Color    color;
  final VoidCallback onTap;
  const _ActionBtn({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
      child: Column(children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
      ]),
    ),
  );
}
