import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/storage_service.dart';
import '../../auth/data/user_model.dart';
import 'job_post_model.dart';

/// Repository for job postings and candidate applications.
class JobRepository {
  JobRepository({
    FirebaseFirestore? firestore,
    StorageService? storageService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storageService = storageService ?? StorageService();

  final FirebaseFirestore _firestore;
  final StorageService _storageService;

  Stream<List<JobPost>> watchActivePosts() {
    return _firestore
        .collection(FirestoreKeys.posts)
        .where(
          FirestoreKeys.postExpiredData,
          isGreaterThanOrEqualTo: Timestamp.fromDate(DateTime.now()),
        )
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(JobPost.fromFirestore).toList();
      list.sort((a, b) {
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
      return list;
    });
  }

  Stream<List<JobPost>> watchAllPosts() {
    return _firestore
        .collection(FirestoreKeys.posts)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(JobPost.fromFirestore).toList();
      list.sort((a, b) {
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
      return list;
    });
  }

  Stream<JobPost?> watchPostById(String postId) {
    return _firestore
        .collection(FirestoreKeys.posts)
        .doc(postId)
        .snapshots()
        .map((doc) => doc.exists ? JobPost.fromFirestore(doc) : null);
  }

  Stream<JobApplication?> watchUserApplicationForPost({
    required String postId,
    required String userId,
  }) {
    return _firestore
        .collection(FirestoreKeys.posts)
        .doc(postId)
        .collection(FirestoreKeys.userApplications)
        .doc(userId)
        .snapshots()
        .map(
          (doc) => doc.exists
              ? JobApplication.fromFirestore(doc, postId: postId)
              : null,
        );
  }

  /// Watches all applications submitted by [userId] across posts (including legacy docs).
  Stream<List<JobApplication>> watchMyApplications(String userId) {
    return _firestore
        .collection(FirestoreKeys.posts)
        .snapshots()
        .asyncMap((postsSnapshot) async {
      final futures = postsSnapshot.docs.map((postDoc) async {
        final appDoc = await postDoc.reference
            .collection(FirestoreKeys.userApplications)
            .doc(userId)
            .get();
        if (!appDoc.exists) return null;
        return JobApplication.fromFirestore(appDoc, postId: postDoc.id);
      });
      final results = await Future.wait(futures);
      final applications = results.whereType<JobApplication>().toList();
      applications.sort((a, b) {
        final aTime = a.appliedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.appliedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return applications;
    });
  }

  Future<void> applyToJob({
    required JobPost post,
    required AppUser user,
  }) async {
    final appRef = _firestore
        .collection(FirestoreKeys.posts)
        .doc(post.id)
        .collection(FirestoreKeys.userApplications)
        .doc(user.uid);

    await _firestore.runTransaction((tx) async {
      final existing = await tx.get(appRef);
      if (existing.exists) {
        throw StateError('You have already applied to ${post.companyName}.');
      }
      tx.set(appRef, {
        'name': user.name,
        FirestoreKeys.applicationCompanyName: post.companyName,
        FirestoreKeys.applicationUserId: user.uid,
        FirestoreKeys.applicationStatus: ApplicationStatus.pending.name,
        FirestoreKeys.applicationAppliedAt: Timestamp.now(),
      });
    });
  }

  Future<void> createPost({
    required String companyName,
    required String companyDescription,
    required DateTime expiresAt,
    required Uint8List imageBytes,
  }) async {
    final imageName = DateTime.now().millisecondsSinceEpoch;
    final imageUrl = await _storageService.uploadBytes(
      path: 'company_images/$imageName',
      bytes: imageBytes,
      contentType: 'image/jpeg',
    );

    final postId = await _allocateNextPostId();
    await _firestore.collection(FirestoreKeys.posts).doc().set({
      FirestoreKeys.companyName: companyName.trim(),
      FirestoreKeys.companyDescription: companyDescription.trim(),
      FirestoreKeys.companyImage: imageUrl,
      FirestoreKeys.postExpiredData: Timestamp.fromDate(expiresAt),
      FirestoreKeys.createdAt: Timestamp.now(),
      FirestoreKeys.postId: postId,
    });
  }

  Future<void> updatePost({
    required String postId,
    required String companyName,
    required String companyDescription,
    DateTime? expiresAt,
    Uint8List? newImageBytes,
  }) async {
    final payload = <String, dynamic>{
      FirestoreKeys.companyName: companyName.trim(),
      FirestoreKeys.companyDescription: companyDescription.trim(),
    };

    if (expiresAt != null) {
      payload[FirestoreKeys.postExpiredData] = Timestamp.fromDate(expiresAt);
    }

    if (newImageBytes != null) {
      final imageName = DateTime.now().millisecondsSinceEpoch;
      payload[FirestoreKeys.companyImage] = await _storageService.uploadBytes(
        path: 'company_images/$imageName',
        bytes: newImageBytes,
        contentType: 'image/jpeg',
      );
    }

    await _firestore
        .collection(FirestoreKeys.posts)
        .doc(postId)
        .update(payload);
  }

  Future<void> deletePost(String postId) {
    return _firestore.collection(FirestoreKeys.posts).doc(postId).delete();
  }

  Future<int> _allocateNextPostId() {
    final counterRef = _firestore
        .collection(FirestoreKeys.counters)
        .doc(FirestoreKeys.postCodeDoc);

    return _firestore.runTransaction<int>((transaction) async {
      final snapshot = await transaction.get(counterRef);
      final current = (snapshot.data()?[FirestoreKeys.postId] as int?) ?? 0;
      final next = current + 1;
      transaction.set(
        counterRef,
        {FirestoreKeys.postId: next},
        SetOptions(merge: true),
      );
      return next;
    });
  }
}
