import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../jobs/data/job_post_model.dart';
import '../providers/admin_providers.dart';

class PostApplicantsScreen extends ConsumerWidget {
  const PostApplicantsScreen({
    super.key,
    required this.postId,
    required this.companyName,
  });

  final String postId;
  final String companyName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appsAsync = ref.watch(postApplicationsProvider(postId));

    return Scaffold(
      appBar: AppBar(title: Text('$companyName Applicants')),
      body: AsyncValueView(
        value: appsAsync,
        onRetry: () => ref.invalidate(postApplicationsProvider(postId)),
        data: (apps) {
          if (apps.isEmpty) {
            return const EmptyStateView(
              icon: Icons.inbox_outlined,
              title: 'No applicants yet',
              subtitle: 'Candidates who apply to this opening will show up here.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: apps.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final app = apps[index];
              final badge = switch (app.status) {
                ApplicationStatus.approved => StatusBadge.approved(),
                ApplicationStatus.rejected => StatusBadge.rejected(),
                ApplicationStatus.pending => StatusBadge.pending(),
              };

              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  leading: UserAvatar(name: app.applicantName),
                  title: Text(
                    app.applicantName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        badge,
                        if (app.appliedAt != null) ...[
                          const SizedBox(height: 4),
                          Text('Applied ${formatShortDate(app.appliedAt)}'),
                        ],
                      ],
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(
                    '/admin/candidates/${app.userId}?postId=$postId&company=${Uri.encodeComponent(companyName)}',
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
