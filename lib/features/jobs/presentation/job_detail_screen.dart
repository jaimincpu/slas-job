import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/job_post_model.dart';
import '../providers/job_providers.dart';

class JobDetailScreen extends ConsumerStatefulWidget {
  const JobDetailScreen({
    super.key,
    required this.postId,
  });

  final String postId;

  @override
  ConsumerState<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends ConsumerState<JobDetailScreen> {
  bool _applying = false;

  Future<void> _apply(JobPost post) async {
    final user = ref.read(currentUserProfileProvider).valueOrNull;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in again to apply.')),
      );
      return;
    }

    setState(() => _applying = true);
    try {
      await ref.read(jobRepositoryProvider).applyToJob(post: post, user: user);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Application submitted to ${post.companyName}!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final postAsync = ref.watch(postByIdProvider(widget.postId));
    final applicationAsync =
        ref.watch(userApplicationForPostProvider(widget.postId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Opportunity Details')),
      body: AsyncValueView(
        value: postAsync,
        data: (post) {
          if (post == null) {
            return const EmptyStateView(
              icon: Icons.search_off_rounded,
              title: 'Job post not found',
              subtitle: 'This opening may have been removed.',
            );
          }

          final existingApp = applicationAsync.valueOrNull;

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 700),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: SizedBox(
                              height: 220,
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
                          const SizedBox(height: 18),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  post.companyName,
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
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
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              Chip(
                                avatar: const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  'Closes ${formatDateTime(post.postExpiredData)}',
                                ),
                              ),
                              if (post.postId != null)
                                Chip(
                                  avatar: const Icon(Icons.tag_rounded, size: 16),
                                  label: Text('Post #${post.postId}'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Role & Company Details',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  SelectableText(
                                    post.companyDescription.isNotEmpty
                                        ? post.companyDescription
                                        : 'No description provided.',
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      height: 1.55,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(
                    top: BorderSide(
                      color: theme.colorScheme.outlineVariant
                          .withValues(alpha: 0.5),
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 700),
                      child: SizedBox(
                        width: double.infinity,
                        child: existingApp != null
                            ? FilledButton.tonalIcon(
                                onPressed: null,
                                icon: Icon(
                                  switch (existingApp.status) {
                                    ApplicationStatus.approved =>
                                      Icons.check_circle_rounded,
                                    ApplicationStatus.rejected =>
                                      Icons.cancel_outlined,
                                    ApplicationStatus.pending =>
                                      Icons.hourglass_top_rounded,
                                  },
                                ),
                                label: Text(
                                  switch (existingApp.status) {
                                    ApplicationStatus.approved =>
                                      'Shortlisted by ${post.companyName}',
                                    ApplicationStatus.rejected =>
                                      'Application Not Selected',
                                    ApplicationStatus.pending =>
                                      'Already Applied • Under Review',
                                  },
                                ),
                              )
                            : FilledButton.icon(
                                onPressed: (post.isExpired || _applying)
                                    ? null
                                    : () => _apply(post),
                                icon: _applying
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child:
                                            CircularProgressIndicator.adaptive(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.send_rounded),
                                label: Text(
                                  post.isExpired
                                      ? 'Applications Closed'
                                      : (_applying
                                          ? 'Submitting...'
                                          : 'Apply Now'),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
