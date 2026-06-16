import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/network/api_client.dart';
import '../../../core/session/session_service.dart';
import '../../../core/widgets/app_widgets.dart';
import '../providers/parent_provider.dart';

class ParentDashboard extends ConsumerWidget {
  const ParentDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final childrenAsync = ref.watch(myChildrenProvider);
    final noticesAsync  = ref.watch(parentNoticesProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myChildrenProvider);
          ref.invalidate(parentNoticesProvider);
        },
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: GradientHeader(
              gradient: AppColors.parentGradient,
              title:    'Espace Parent',
              subtitle: SessionService.user?['fullName'] ?? 'Parent',
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: () async { await ApiClient.logout(); if (context.mounted) context.go(AppRoutes.login); },
                ),
              ],
            ),
          ),

          // Announcements
          SliverToBoxAdapter(child: noticesAsync.whenData((list) {
            if (list.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionHeader(title: 'Annonces'),
                const SizedBox(height: 12),
                ...list.take(2).map((n) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.info.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.info.withOpacity(0.2)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(n['title'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 4),
                    Text(n['content'] ?? '', style: Theme.of(context).textTheme.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ]),
                )),
              ]),
            );
          }).value ?? const SizedBox.shrink()),

          // Children
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: const SectionHeader(title: 'Mes enfants'),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            sliver: childrenAsync.when(
              loading: () => const SliverToBoxAdapter(child: ShimmerList(count: 2)),
              error:   (e, _) => SliverToBoxAdapter(child: ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(myChildrenProvider))),
              data:    (list) => list.isEmpty
                  ? const SliverToBoxAdapter(child: EmptyState(message: 'Aucun enfant associé à ce compte.', icon: Icons.child_care_outlined))
                  : SliverList(delegate: SliverChildBuilderDelegate(
                      (_, i) {
                        final child = list[i];
                        return _ChildCard(
                          child: child,
                          onTap: () => context.go('/parent/child/${child['id']}', extra: '${child['first_name']} ${child['last_name']}'),
                        );
                      },
                      childCount: list.length,
                    )),
            ),
          ),
        ]),
      ),
    );
  }
}

class _ChildCard extends StatelessWidget {
  final Map child;
  final VoidCallback onTap;
  const _ChildCard({required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: InkWell(
      onTap:        onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.parentGradient.colors.first.withOpacity(0.12),
            child: Text(
              '${child['first_name']?[0] ?? ''}${child['last_name']?[0] ?? ''}'.toUpperCase(),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.parentGradient.colors.first),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${child['first_name']} ${child['last_name']}', style: Theme.of(context).textTheme.titleMedium),
            Text('${child['class_name'] ?? 'Classe inconnue'} • ${child['level'] ?? ''}', style: Theme.of(context).textTheme.bodyMedium),
          ])),
          const Icon(Icons.chevron_right, color: AppColors.textHint),
        ]),
      ),
    ),
  );
}
