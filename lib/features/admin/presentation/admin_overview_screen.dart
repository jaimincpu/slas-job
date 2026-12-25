import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../auth/data/user_model.dart';
import '../../auth/providers/auth_providers.dart';
import '../../jobs/providers/job_providers.dart';
import '../providers/admin_providers.dart';
import 'admin_shell.dart';

class AdminOverviewScreen extends ConsumerWidget {
  const AdminOverviewScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out of Admin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authRepositoryProvider).signOut();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final candidates = ref.watch(allCandidatesProvider).valueOrNull ?? const <AppUser>[];
    final posts = ref.watch(allPostsProvider).valueOrNull ?? const [];
    final themeMode = ref.watch(themeModeProvider);
    final theme = Theme.of(context);

    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final thisMonthCount = candidates
        .where((c) => c.createdAt != null && !c.createdAt!.isBefore(startOfMonth))
        .length;
    final activePostsCount = posts.where((p) => !p.isExpired).length;

    int countEdu(bool Function(String edu) match) {
      return candidates
          .where((c) => match((c.educationDetail ?? '').toLowerCase()))
          .length;
    }

    final eduCounts = [
      (label: '10th Passed', filter: '10 passed', count: countEdu((e) => e == '10 passed')),
      (
        label: '12th Passed',
        filter: '12th passed',
        count: countEdu((e) => e == '12th passed' || e == '12 passed')
      ),
      (label: 'ITI', filter: 'ITI', count: countEdu((e) => e == 'iti')),
      (
        label: 'Diploma',
        filter: 'Diploma passed',
        count: countEdu((e) => e == 'diploma passed')
      ),
      (
        label: 'UG / PG',
        filter: 'UG / PG',
        count: countEdu((e) => e == 'graduation' || e == 'post graduation')
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            onPressed: () {
              final next = themeMode == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark;
              ref.read(themeModeProvider.notifier).setThemeMode(next);
            },
            icon: Icon(
              themeMode == ThemeMode.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => _confirmSignOut(context, ref),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // KPI Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth >= 700 ? 4 : 2;
              return GridView.count(
                crossAxisCount: crossAxisCount,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.5,
                children: [
                  _KpiCard(
                    title: 'Total Candidates',
                    value: '${candidates.length}',
                    icon: Icons.groups_rounded,
                    color: theme.colorScheme.primary,
                    onTap: () {
                      ref.read(candidateTimeFilterProvider.notifier).state =
                          CandidateTimeFilter.all;
                      ref.read(candidateEducationFilterProvider.notifier).state =
                          null;
                      ref.read(adminTabIndexProvider.notifier).state = 1;
                    },
                  ),
                  _KpiCard(
                    title: 'This Month',
                    value: '$thisMonthCount',
                    icon: Icons.person_add_alt_1_rounded,
                    color: const Color(0xFF059669),
                    onTap: () {
                      ref.read(candidateTimeFilterProvider.notifier).state =
                          CandidateTimeFilter.thisMonth;
                      ref.read(candidateEducationFilterProvider.notifier).state =
                          null;
                      ref.read(adminTabIndexProvider.notifier).state = 1;
                    },
                  ),
                  _KpiCard(
                    title: 'Active Posts',
                    value: '$activePostsCount',
                    icon: Icons.campaign_rounded,
                    color: const Color(0xFFD97706),
                    onTap: () =>
                        ref.read(adminTabIndexProvider.notifier).state = 2,
                  ),
                  _KpiCard(
                    title: 'Total Posts',
                    value: '${posts.length}',
                    icon: Icons.inventory_2_outlined,
                    color: const Color(0xFF7C3AED),
                    onTap: () =>
                        ref.read(adminTabIndexProvider.notifier).state = 2,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 22),

          Text(
            'Quick Actions',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: () => context.push(AppRoutes.adminPostNew),
                icon: const Icon(Icons.add_circle_outline_rounded),
                label: const Text('New Company Post'),
              ),
              FilledButton.tonalIcon(
                onPressed: () => context.push(AppRoutes.adminExport),
                icon: const Icon(Icons.table_view_rounded),
                label: const Text('Export to Excel'),
              ),
              OutlinedButton.icon(
                onPressed: () =>
                    ref.read(adminTabIndexProvider.notifier).state = 3,
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text('Review Applicants'),
              ),
            ],
          ),
          const SizedBox(height: 24),

          Text(
            'Candidates by Education',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < eduCounts.length; i++) ...[
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Icon(
                        Icons.school_outlined,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    title: Text(
                      eduCounts[i].label,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            '${eduCounts[i].count}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                    onTap: () {
                      ref.read(candidateTimeFilterProvider.notifier).state =
                          CandidateTimeFilter.all;
                      ref.read(candidateEducationFilterProvider.notifier).state =
                          eduCounts[i].filter;
                      ref.read(adminTabIndexProvider.notifier).state = 1;
                    },
                  ),
                  if (i != eduCounts.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 20, color: color),
                  ),
                  Icon(
                    Icons.arrow_outward_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
