import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/data/user_model.dart';
import '../../jobs/data/job_post_model.dart';
import '../data/admin_repository.dart';

enum CandidateTimeFilter { all, thisMonth, earlier }

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository();
});

final allCandidatesProvider = StreamProvider<List<AppUser>>((ref) {
  return ref.watch(adminRepositoryProvider).watchAllCandidates();
});

final candidateSearchQueryProvider = StateProvider<String>((ref) => '');
final candidateTimeFilterProvider = StateProvider<CandidateTimeFilter>(
  (ref) => CandidateTimeFilter.all,
);
final candidateEducationFilterProvider = StateProvider<String?>((ref) => null);

final filteredCandidatesProvider = Provider<AsyncValue<List<AppUser>>>((ref) {
  final candidatesAsync = ref.watch(allCandidatesProvider);
  final query = ref.watch(candidateSearchQueryProvider).trim().toLowerCase();
  final timeFilter = ref.watch(candidateTimeFilterProvider);
  final educationFilter = ref.watch(candidateEducationFilterProvider);

  final now = DateTime.now();
  final startOfMonth = DateTime(now.year, now.month, 1);

  return candidatesAsync.whenData((candidates) {
    return candidates.where((user) {
      // Education filter (supports legacy '12 passed' and '12th passed')
      if (educationFilter != null) {
        final edu = (user.educationDetail ?? '').toLowerCase();
        if (educationFilter == '12th passed') {
          if (edu != '12th passed' && edu != '12 passed') return false;
        } else if (educationFilter == 'UG / PG') {
          if (edu != 'graduation' && edu != 'post graduation') return false;
        } else {
          if (edu != educationFilter.toLowerCase()) return false;
        }
      }

      // Time filter
      if (timeFilter == CandidateTimeFilter.thisMonth) {
        if (user.createdAt == null || user.createdAt!.isBefore(startOfMonth)) {
          return false;
        }
      } else if (timeFilter == CandidateTimeFilter.earlier) {
        if (user.createdAt == null || !user.createdAt!.isBefore(startOfMonth)) {
          return false;
        }
      }

      // Search query
      if (query.isNotEmpty) {
        final regStr = user.regId?.toString() ?? '';
        final matches = user.name.toLowerCase().contains(query) ||
            user.email.toLowerCase().contains(query) ||
            (user.phoneNo ?? '').toLowerCase().contains(query) ||
            (user.educationDetail ?? '').toLowerCase().contains(query) ||
            regStr.contains(query);
        if (!matches) return false;
      }

      return true;
    }).toList();
  });
});

final postApplicationsProvider =
    StreamProvider.family<List<JobApplication>, String>((ref, postId) {
  return ref.watch(adminRepositoryProvider).watchPostApplications(postId);
});
