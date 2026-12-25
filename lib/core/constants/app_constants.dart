/// Application-wide constants and legacy-compatible Firestore schema keys.
class AppConstants {
  AppConstants._();

  static const String appName = 'Slas Job';
  static const String supportEmail = 'slasgroup7381@gmail.com';
  static const String supportPhone = '+91 97769 04103';
  static const String termsUrl =
      'https://jaimincpu.github.io/slas_Job_terms-condation/';
  static const String developerLinkedIn =
      'https://www.linkedin.com/in/jaimin-patel-104999244/';

  // Upload limits in bytes
  static const int maxProfilePhotoBytes = 1024 * 1024; // 1 MB
  static const int maxDocumentBytes = 1536 * 1024; // 1.5 MB

  // Education levels (preserving existing Firestore values)
  static const List<String> educationLevels = [
    '10 passed',
    'ITI',
    '12th passed',
    'Diploma passed',
    'Graduation',
    'Post Graduation',
  ];

  static const List<String> jobHourOptions = [
    '8 Hours',
    '12 Hours',
  ];
}

/// Exact Firestore collection and field names used by the existing `slash-j0b` database.
class FirestoreKeys {
  FirestoreKeys._();

  // Collections
  static const String users = 'users';
  static const String posts = 'post';
  static const String userApplications = 'userApplications';
  static const String counters = 'Unique_Code_Generate';
  static const String regCodeDoc = 'reg_code';
  static const String postCodeDoc = 'post_code';
  static const String exportData = 'export_data';

  // User roles & registration state
  static const String roleField = 'User';
  static const String roleEmployee = 'Employ';
  static const String roleAdmin = 'Admin';
  static const String regField = 'Reg';
  static const String regYes = 'YES';
  static const String regNo = 'NO';
  static const String regId = 'REGID';
  static const String educationDetail = 'Education detail';

  // Post fields
  static const String postId = 'postID';
  static const String companyName = 'companyName';
  static const String companyDescription = 'companyDescription';
  static const String companyImage = 'companyImage';
  static const String postExpiredData = 'postExpiredData';
  static const String createdAt = 'createdAt';

  // Application fields
  static const String applicationCompanyName = 'Company Name';
  static const String applicationStatus = 'status';
  static const String applicationUserId = 'userId';
  static const String applicationAppliedAt = 'appliedAt';
  static const String applicationReviewedAt = 'reviewedAt';
  static const String applicationAdminNote = 'adminNote';
}
