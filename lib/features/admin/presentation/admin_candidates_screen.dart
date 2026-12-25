import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_router.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/user_avatar.dart';
import '../providers/admin_providers.dart';

class AdminCandidatesScreen extends ConsumerStatefulWidget {
  const AdminCandidatesScreen({super.key});

  @override
  ConsumerState<AdminCandidatesScreen> createState() =>
      _AdminCandidatesScreenState();
}

class _AdminCandidatesScreenState extends ConsumerState<AdminCandidatesScreen> {
  final _searchController = TextEditingController();

  static const _educationOptions = <({String label, String? value})>[
    (label: 'All Edu', value: null),
    (label: '10th', value: '10 passed'),
    (label: '12th', value: '12th passed'),
    (label: 'ITI', value: 'ITI'),
    (label: 'Diploma', value: 'Diploma passed'),
    (label: 'UG / PG', value: 'UG / PG'),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final candidatesAsync = ref.watch(filteredCandidatesProvider);
    final timeFilter = ref.watch(candidateTimeFilterProvider);
    final eduFilter = ref.watch(candidateEducationFilterProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Candidates'),
        actions: [
          IconButton(
            tooltip: 'Export to Excel',
            onPressed: () => context.push(AppRoutes.adminExport),
            icon: const Icon(Icons.download_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SearchBar(
              controller: _searchController,
              hintText: 'Search name, email, phone, or REG ID...',
              leading: const Icon(Icons.search_rounded),
              trailing: [
                if (_searchController.text.isNotEmpty)
                  IconButton(
                    onPressed: () {
                      _searchController.clear();
                      ref.read(candidateSearchQueryProvider.notifier).state = '';
                      setState(() {});
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
              elevation: const WidgetStatePropertyAll(0),
              backgroundColor: WidgetStatePropertyAll(
                theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              ),
              onChanged: (value) {
                ref.read(candidateSearchQueryProvider.notifier).state = value;
                setState(() {});
              },
            ),
          ),
          // Time Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All Time'),
                  selected: timeFilter == CandidateTimeFilter.all,
                  onSelected: (_) => ref
                      .read(candidateTimeFilterProvider.notifier)
                      .state = CandidateTimeFilter.all,
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('This Month'),
                  selected: timeFilter == CandidateTimeFilter.thisMonth,
                  onSelected: (_) => ref
                      .read(candidateTimeFilterProvider.notifier)
                      .state = CandidateTimeFilter.thisMonth,
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Earlier'),
                  selected: timeFilter == CandidateTimeFilter.earlier,
                  onSelected: (_) => ref
                      .read(candidateTimeFilterProvider.notifier)
                      .state = CandidateTimeFilter.earlier,
                ),
                const SizedBox(width: 12),
                ..._educationOptions.map(
                  (opt) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(opt.label),
                      selected: eduFilter == opt.value,
                      onSelected: (_) => ref
                          .read(candidateEducationFilterProvider.notifier)
                          .state = opt.value,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: AsyncValueView(
              value: candidatesAsync,
              onRetry: () => ref.invalidate(allCandidatesProvider),
              data: (users) {
                if (users.isEmpty) {
                  return const EmptyStateView(
                    icon: Icons.person_search_rounded,
                    title: 'No matching candidates',
                    subtitle: 'Try adjusting your search query or filters.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: users.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final user = users[index];
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        leading: UserAvatar(
                          name: user.name,
                          imageUrl: user.profilePhotoUrl,
                          radius: 24,
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                user.name.isNotEmpty
                                    ? user.name
                                    : 'Unnamed User',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (user.regId != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '#${user.regId}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            [
                              user.educationDetail ?? 'Profile incomplete',
                              if (user.phoneNo != null &&
                                  user.phoneNo!.isNotEmpty)
                                user.phoneNo!,
                            ].join(' • '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () =>
                            context.push('/admin/candidates/${user.uid}'),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
