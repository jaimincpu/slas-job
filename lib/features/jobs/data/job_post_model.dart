import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_utils.dart';

/// Immutable model for a company job post stored in `post/{id}`.
class JobPost {
  const JobPost({
    required this.id,
    required this.companyName,
    required this.companyDescription,
    required this.companyImage,
    this.postId,
    this.postExpiredData,
    this.createdAt,
  });

  final String id;
  final int? postId;
  final String companyName;
  final String companyDescription;
  final String companyImage;
  final DateTime? postExpiredData;
  final DateTime? createdAt;

  bool get isExpired {
    if (postExpiredData == null) return false;
    return postExpiredData!.isBefore(DateTime.now());
  }

  factory JobPost.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return JobPost.fromMap(doc.id, doc.data() ?? const {});
  }

  factory JobPost.fromMap(String id, Map<String, dynamic> data) {
    final rawPostId = data[FirestoreKeys.postId];
    return JobPost(
      id: id,
      postId: rawPostId is int
          ? rawPostId
          : int.tryParse(rawPostId?.toString() ?? ''),
      companyName: (data[FirestoreKeys.companyName] ?? 'Unnamed Company')
          .toString(),
      companyDescription:
          (data[FirestoreKeys.companyDescription] ?? '').toString(),
      companyImage: (data[FirestoreKeys.companyImage] ?? '').toString(),
      postExpiredData:
          parseFirestoreDate(data[FirestoreKeys.postExpiredData]),
      createdAt: parseFirestoreDate(data[FirestoreKeys.createdAt]),
    );
  }
}

enum ApplicationStatus {
  pending,
  approved,
  rejected;

  static ApplicationStatus fromString(String? raw) {
    switch (raw?.toLowerCase()) {
      case 'approved':
        return ApplicationStatus.approved;
      case 'rejected':
        return ApplicationStatus.rejected;
      default:
        return ApplicationStatus.pending;
    }
  }
}

/// Immutable model for `post/{postId}/userApplications/{userUid}`.
class JobApplication {
  const JobApplication({
    required this.postId,
    required this.userId,
    required this.applicantName,
    required this.companyName,
    required this.status,
    this.appliedAt,
    this.reviewedAt,
    this.adminNote,
  });

  final String postId;
  final String userId;
  final String applicantName;
  final String companyName;
  final ApplicationStatus status;
  final DateTime? appliedAt;
  final DateTime? reviewedAt;
  final String? adminNote;

  factory JobApplication.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required String postId,
  }) {
    final data = doc.data() ?? const {};
    return JobApplication(
      postId: postId,
      userId: (data[FirestoreKeys.applicationUserId] ?? doc.id).toString(),
      applicantName: (data['name'] ?? 'Unknown Applicant').toString(),
      companyName:
          (data[FirestoreKeys.applicationCompanyName] ?? 'Company').toString(),
      status: ApplicationStatus.fromString(
        data[FirestoreKeys.applicationStatus]?.toString(),
      ),
      appliedAt: parseFirestoreDate(data[FirestoreKeys.applicationAppliedAt]),
      reviewedAt: parseFirestoreDate(data[FirestoreKeys.applicationReviewedAt]),
      adminNote: data[FirestoreKeys.applicationAdminNote]?.toString(),
    );
  }
}
