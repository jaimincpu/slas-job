import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/job_post_model.dart';
import '../data/job_repository.dart';

final jobRepositoryProvider = Provider<JobRepository>((ref) {
  return JobRepository();
});

final activePostsProvider = StreamProvider<List<JobPost>>((ref) {
  return ref.watch(jobRepositoryProvider).watchActivePosts();
});

final allPostsProvider = StreamProvider<List<JobPost>>((ref) {
  return ref.watch(jobRepositoryProvider).watchAllPosts();
});

final postByIdProvider = StreamProvider.family<JobPost?, String>((ref, postId) {
  return ref.watch(jobRepositoryProvider).watchPostById(postId);
});

final userApplicationForPostProvider =
    StreamProvider.family<JobApplication?, String>((ref, postId) {
  final uid = ref.watch(authStateProvider).valueOrNull?.uid;
  if (uid == null) return Stream.value(null);
  return ref
      .watch(jobRepositoryProvider)
      .watchUserApplicationForPost(postId: postId, userId: uid);
});

final myApplicationsProvider = StreamProvider<List<JobApplication>>((ref) {
  final uid = ref.watch(authStateProvider).valueOrNull?.uid;
  if (uid == null) return Stream.value(const []);
  return ref.watch(jobRepositoryProvider).watchMyApplications(uid);
});

final jobSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredActivePostsProvider = Provider<AsyncValue<List<JobPost>>>((ref) {
  final postsAsync = ref.watch(activePostsProvider);
  final query = ref.watch(jobSearchQueryProvider).trim().toLowerCase();

  return postsAsync.whenData((posts) {
    if (query.isEmpty) return posts;
    return posts.where((post) {
      return post.companyName.toLowerCase().contains(query) ||
          post.companyDescription.toLowerCase().contains(query);
    }).toList();
  });
});
