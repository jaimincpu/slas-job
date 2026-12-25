import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/doc_viewer_sheet.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/data/user_model.dart';
import '../../auth/providers/auth_providers.dart';
import '../../jobs/data/job_post_model.dart';
import '../providers/admin_providers.dart';

final candidateByIdProvider =
    StreamProvider.family<AppUser?, String>((ref, uid) {
  return ref.watch(authRepositoryProvider).watchUserProfile(uid);
});

class CandidateDetailScreen extends ConsumerStatefulWidget {
  const CandidateDetailScreen({
    super.key,
    required this.uid,
    this.applicationPostId,
    this.applicationCompanyName,
  });

  final String uid;
  final String? applicationPostId;
  final String? applicationCompanyName;

  bool get isApplicationReview => applicationPostId != null;

  @override
  ConsumerState<CandidateDetailScreen> createState() =>
      _CandidateDetailScreenState();
}

class _CandidateDetailScreenState extends ConsumerState<CandidateDetailScreen> {
  bool _updatingStatus = false;

  Future<void> _setDecision({
    required AppUser candidate,
    required ApplicationStatus decision,
  }) async {
    final postId = widget.applicationPostId;
    if (postId == null) return;

    setState(() => _updatingStatus = true);
    try {
      await ref.read(adminRepositoryProvider).updateApplicationStatus(
            postId: postId,
            userId: candidate.uid,
            status: decision,
          );
      if (!mounted) return;
      final label = decision == ApplicationStatus.approved
          ? 'Candidate shortlisted!'
          : 'Application marked as not selected.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(label),
          action: candidate.email.isNotEmpty
              ? SnackBarAction(
                  label: 'Email',
                  onPressed: () => _composeEmail(candidate, decision),
                )
              : null,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update status: $e')),
      );
    } finally {
      if (mounted) setState(() => _updatingStatus = false);
    }
  }

  Future<void> _composeEmail(
    AppUser candidate,
    ApplicationStatus decision,
  ) async {
    final company = widget.applicationCompanyName ?? 'Slas Job';
    final subject = decision == ApplicationStatus.approved
        ? 'Job Offer / Shortlist Update - $company'
        : 'Application Update - $company';
    final body = decision == ApplicationStatus.approved
        ? 'Dear ${candidate.name},\n\nCongratulations! You have been shortlisted for $company via Slas Job.\n\nBest regards,\nSlas Job Team'
        : 'Dear ${candidate.name},\n\nThank you for applying to $company via Slas Job. At this time we are moving forward with other candidates.\n\nBest regards,\nSlas Job Team';

    final uri = Uri(
      scheme: 'mailto',
      path: candidate.email,
      query:
          'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
    );
    await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final candidateAsync = ref.watch(candidateByIdProvider(widget.uid));
    final theme = Theme.of(context);

    JobApplication? currentApp;
    if (widget.isApplicationReview) {
      final apps =
          ref.watch(postApplicationsProvider(widget.applicationPostId!)).valueOrNull;
      if (apps != null) {
        for (final app in apps) {
          if (app.userId == widget.uid) {
            currentApp = app;
            break;
          }
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isApplicationReview
              ? 'Applicant Review'
              : 'Candidate Details',
        ),
      ),
      body: AsyncValueView(
        value: candidateAsync,
        data: (candidate) {
          if (candidate == null) {
            return const EmptyStateView(
              icon: Icons.person_off_outlined,
              title: 'Candidate not found',
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            UserAvatar(
                              name: candidate.name,
                              imageUrl: candidate.profilePhotoUrl,
                              radius: 34,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    candidate.name,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (candidate.email.isNotEmpty)
                                    Text(
                                      candidate.email,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      Chip(
                                        label: Text(
                                          'REG #${candidate.regId ?? 'N/A'}',
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      if (currentApp != null)
                                        switch (currentApp.status) {
                                          ApplicationStatus.approved =>
                                            StatusBadge.approved(),
                                          ApplicationStatus.rejected =>
                                            StatusBadge.rejected(),
                                          ApplicationStatus.pending =>
                                            StatusBadge.pending(),
                                        },
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Profile Information',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _DetailItem(
                              label: 'Education',
                              value: candidate.educationDetail ?? 'N/A',
                            ),
                            _DetailItem(
                              label: 'Work Experience',
                              value: candidate.workExperience ?? 'N/A',
                            ),
                            _DetailItem(
                              label: 'Preferred Hours',
                              value: candidate.jobHours ?? 'N/A',
                            ),
                            _DetailItem(
                              label: 'Phone',
                              value: candidate.phoneNo ?? 'N/A',
                            ),
                            _DetailItem(
                              label: 'Alternate Phone',
                              value: candidate.alterPhoneNo ?? 'N/A',
                            ),
                            _DetailItem(
                              label: 'Age & Gender',
                              value:
                                  '${candidate.age ?? 'N/A'} • ${candidate.gender ?? 'N/A'}',
                            ),
                            _DetailItem(
                              label: 'Address',
                              value: candidate.address ?? 'N/A',
                            ),
                            _DetailItem(
                              label: 'Registered On',
                              value: formatShortDate(candidate.createdAt),
                              isLast: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    CandidateDocumentsSection(documents: candidate.documents),
                  ],
                ),
              ),
              if (widget.isApplicationReview)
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
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _updatingStatus
                                ? null
                                : () => _setDecision(
                                      candidate: candidate,
                                      decision: ApplicationStatus.rejected,
                                    ),
                            icon: Icon(
                              Icons.close_rounded,
                              color: theme.colorScheme.error,
                            ),
                            label: Text(
                              'Reject',
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _updatingStatus
                                ? null
                                : () => _setDecision(
                                      candidate: candidate,
                                      decision: ApplicationStatus.approved,
                                    ),
                            icon: const Icon(Icons.check_rounded),
                            label: const Text('Shortlist'),
                          ),
                        ),
                      ],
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

class _DetailItem extends StatelessWidget {
  const _DetailItem({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 128,
                child: Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isLast) const Divider(height: 1),
      ],
    );
  }
}
