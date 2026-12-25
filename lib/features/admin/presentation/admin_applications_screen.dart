import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../jobs/providers/job_providers.dart';
import '../providers/admin_providers.dart';

class AdminApplicationsScreen extends ConsumerWidget {
  const AdminApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsAsync = ref.watch(allPostsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Job Applications')),
      body: AsyncValueView(
        value: postsAsync,
        onRetry: () => ref.invalidate(allPostsProvider),
        data: (posts) {
          if (posts.isEmpty) {
            return const EmptyStateView(
              icon: Icons.assignment_outlined,
              title: 'No companies posted yet',
              subtitle: 'Create a company post to start receiving applications.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: posts.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final post = posts[index];
              final appsCount = ref
                      .watch(postApplicationsProvider(post.id))
                      .valueOrNull
                      ?.length ??
                  0;

              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(
                      Icons.business_center_outlined,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  title: Text(
                    post.companyName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    appsCount == 1
                        ? '1 candidate applied'
                        : '$appsCount candidates applied',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (appsCount > 0)
                        Badge(
                          label: Text('$appsCount'),
                          backgroundColor: theme.colorScheme.primary,
                        ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                  onTap: () => context.push(
                    '/admin/posts/${post.id}/applicants?company=${Uri.encodeComponent(post.companyName)}',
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
