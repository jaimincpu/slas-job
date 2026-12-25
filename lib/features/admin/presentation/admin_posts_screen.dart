import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_router.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../../jobs/providers/job_providers.dart';

class AdminPostsScreen extends ConsumerWidget {
  const AdminPostsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsAsync = ref.watch(allPostsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Company Posts'),
        actions: [
          IconButton(
            tooltip: 'New Post',
            onPressed: () => context.push(AppRoutes.adminPostNew),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.adminPostNew),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Post'),
      ),
      body: AsyncValueView(
        value: postsAsync,
        onRetry: () => ref.invalidate(allPostsProvider),
        data: (posts) {
          if (posts.isEmpty) {
            return EmptyStateView(
              icon: Icons.campaign_outlined,
              title: 'No company posts yet',
              subtitle: 'Publish an opening so job seekers can apply.',
              action: FilledButton.icon(
                onPressed: () => context.push(AppRoutes.adminPostNew),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create First Post'),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            itemCount: posts.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final post = posts[index];
              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.push('/admin/posts/${post.id}/edit'),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 78,
                            height: 78,
                            child: post.companyImage.startsWith('http')
                                ? CachedNetworkImage(
                                    imageUrl: post.companyImage,
                                    fit: BoxFit.cover,
                                    errorWidget: (_, __, ___) => Image.asset(
                                      'assets/NO_FEED.png',
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : Image.asset(
                                    'assets/NO_FEED.png',
                                    fit: BoxFit.cover,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      post.companyName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  post.isExpired
                                      ? StatusBadge.expired()
                                      : StatusBadge.active(
                                          formatExpiryCountdown(
                                            post.postExpiredData,
                                          ),
                                        ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                post.companyDescription,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Text(
                                    'Expires ${formatShortDate(post.postExpiredData)}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton.icon(
                                    onPressed: () => context.push(
                                      '/admin/posts/${post.id}/applicants?company=${Uri.encodeComponent(post.companyName)}',
                                    ),
                                    icon: const Icon(
                                      Icons.people_outline_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Applicants'),
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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
