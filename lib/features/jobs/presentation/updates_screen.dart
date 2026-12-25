import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../data/job_post_model.dart';
import '../providers/job_providers.dart';

class UpdatesScreen extends ConsumerWidget {
  const UpdatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final applicationsAsync = ref.watch(myApplicationsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Application Updates'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(myApplicationsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: AsyncValueView(
        value: applicationsAsync,
        onRetry: () => ref.invalidate(myApplicationsProvider),
        data: (applications) {
          if (applications.isEmpty) {
            return const EmptyStateView(
              icon: Icons.mark_email_unread_outlined,
              title: 'No applications yet',
              subtitle:
                  'Thank you for registering with Slas Job. Once you apply to a company from the Jobs tab, live status updates will appear right here.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: applications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final app = applications[index];
              final badge = switch (app.status) {
                ApplicationStatus.approved => StatusBadge.approved(),
                ApplicationStatus.rejected => StatusBadge.rejected(),
                ApplicationStatus.pending => StatusBadge.pending(),
              };

              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(
                      Icons.business_rounded,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  title: Text(
                    app.companyName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        badge,
                        if (app.appliedAt != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Applied ${formatShortDate(app.appliedAt)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (app.adminNote != null &&
                            app.adminNote!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Note: ${app.adminNote}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/jobs/${app.postId}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
