import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/network/api_client.dart';
import '../../../core/session/session_service.dart';
import '../../../core/widgets/app_widgets.dart';
import '../providers/admin_provider.dart';

class AdminDashboard extends ConsumerWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students = ref.watch(studentsProvider);
    final classes  = ref.watch(classesProvider);
    final teachers = ref.watch(teachersProvider);
    final payments = ref.watch(paymentsProvider);

    final studentCount = students.valueOrNull?.length ?? 0;
    final classCount   = classes.valueOrNull?.length ?? 0;
    final teacherCount = teachers.valueOrNull?.length ?? 0;
    final totalPaid    = (payments.valueOrNull ?? [])
        .fold<double>(0, (s, p) => s + ((p['amount'] as num?) ?? 0).toDouble());

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(studentsProvider);
          ref.invalidate(classesProvider);
          ref.invalidate(teachersProvider);
          ref.invalidate(paymentsProvider);
        },
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: GradientHeader(
              gradient: AppColors.adminGradient,
              title:    'Tableau de bord',
              subtitle: 'Bienvenue, ${SessionService.user?['fullName'] ?? 'Admin'}',
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: () async {
                    await ApiClient.logout();
                    if (context.mounted) context.go(AppRoutes.login);
                  },
                ),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.1,
              ),
              delegate: SliverChildListDelegate([
                StatCard(label: 'Élèves',       value: '$studentCount', icon: Icons.people_rounded,    color: AppColors.primary, onTap: () => context.go(AppRoutes.adminStudents)),
                StatCard(label: 'Classes',      value: '$classCount',   icon: Icons.class_rounded,      color: AppColors.accent,  onTap: () => context.go(AppRoutes.adminClasses)),
                StatCard(label: 'Enseignants',  value: '$teacherCount', icon: Icons.school_rounded,     color: AppColors.warning, onTap: () => context.go(AppRoutes.adminTeachers)),
                StatCard(label: 'Recettes',     value: '${totalPaid.toStringAsFixed(0)} FCFA', icon: Icons.payments_rounded, color: const Color(0xFF8B5CF6), onTap: () => context.go(AppRoutes.adminPayments)),
              ]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            sliver: SliverList(delegate: SliverChildListDelegate([
              const SectionHeader(title: 'Gestion'),
              const SizedBox(height: 12),
              ..._menuItems(context).map((item) => _MenuItem(item: item)),
            ])),
          ),
        ]),
      ),
    );
  }

  List<_MenuData> _menuItems(BuildContext context) => [
    _MenuData('Élèves',           Icons.people_rounded,        AppColors.primary,              () => context.go(AppRoutes.adminStudents)),
    _MenuData('Classes',          Icons.class_rounded,          AppColors.accent,               () => context.go(AppRoutes.adminClasses)),
    _MenuData('Enseignants',      Icons.school_rounded,         AppColors.warning,              () => context.go(AppRoutes.adminTeachers)),
    _MenuData('Parents',          Icons.family_restroom_rounded, const Color(0xFF8B5CF6),       () => context.go(AppRoutes.adminParents)),
    _MenuData('Paiements',        Icons.payments_rounded,       const Color(0xFF06B6D4),        () => context.go(AppRoutes.adminPayments)),
    _MenuData('Absences',         Icons.event_busy_rounded,     AppColors.error,                () => context.go(AppRoutes.adminAbsences)),
    _MenuData('Annonces',         Icons.campaign_rounded,       const Color(0xFFEC4899),        () => context.go(AppRoutes.adminNotices)),
    _MenuData('Années scolaires', Icons.calendar_today_rounded, const Color(0xFF14B8A6),        () => context.go(AppRoutes.adminSchoolYears)),
    _MenuData('Paramètres',       Icons.settings_rounded,       AppColors.textSecondary,        () => context.go(AppRoutes.adminSettings)),
  ];
}

class _MenuData {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _MenuData(this.label, this.icon, this.color, this.onTap);
}

class _MenuItem extends StatelessWidget {
  final _MenuData item;
  const _MenuItem({required this.item});

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      onTap:    item.onTap,
      leading:  Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: item.color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
        child: Icon(item.icon, color: item.color, size: 20),
      ),
      title:    Text(item.label, style: Theme.of(context).textTheme.titleSmall),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textHint),
    ),
  );
}
