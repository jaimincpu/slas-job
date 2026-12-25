import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/doc_viewer_sheet.dart';

/// Immutable domain model for a document in `users/{uid}`.
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.isRegistered,
    this.regId,
    this.fcmToken,
    this.address,
    this.age,
    this.gender,
    this.phoneNo,
    this.alterPhoneNo,
    this.workExperience,
    this.educationDetail,
    this.jobHours,
    this.createdAt,
    this.profilePhotoUrl,
    this.tenMarkSheetUrl,
    this.itiMarkSheetUrl,
    this.twelfthMarkSheetUrl,
    this.diplomaMarkSheetUrl,
    this.pgUgMarkSheetUrl,
    this.govIDUrl,
  });

  final String uid;
  final String name;
  final String email;
  final String role;
  final bool isRegistered;
  final int? regId;
  final String? fcmToken;
  final String? address;
  final String? age;
  final String? gender;
  final String? phoneNo;
  final String? alterPhoneNo;
  final String? workExperience;
  final String? educationDetail;
  final String? jobHours;
  final DateTime? createdAt;
  final String? profilePhotoUrl;
  final String? tenMarkSheetUrl;
  final String? itiMarkSheetUrl;
  final String? twelfthMarkSheetUrl;
  final String? diplomaMarkSheetUrl;
  final String? pgUgMarkSheetUrl;
  final String? govIDUrl;

  bool get isAdmin => role == FirestoreKeys.roleAdmin;
  bool get isEmployee => role == FirestoreKeys.roleEmployee;

  List<DocumentEntry> get documents => [
        DocumentEntry(title: 'Government ID', url: govIDUrl),
        DocumentEntry(title: '10th Marksheet', url: tenMarkSheetUrl),
        DocumentEntry(title: 'ITI Marksheet', url: itiMarkSheetUrl),
        DocumentEntry(title: '12th Marksheet', url: twelfthMarkSheetUrl),
        DocumentEntry(title: 'Diploma Marksheet', url: diplomaMarkSheetUrl),
        DocumentEntry(title: 'UG / PG Marksheet', url: pgUgMarkSheetUrl),
      ];

  factory AppUser.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return AppUser.fromMap(doc.id, doc.data() ?? const {});
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    final rawRegId = data[FirestoreKeys.regId];
    final int? parsedRegId = rawRegId is int
        ? rawRegId
        : int.tryParse(rawRegId?.toString() ?? '');

    return AppUser(
      uid: uid,
      name: (data['name'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      role: (data[FirestoreKeys.roleField] ?? FirestoreKeys.roleEmployee)
          .toString(),
      isRegistered: data[FirestoreKeys.regField] == FirestoreKeys.regYes,
      regId: parsedRegId,
      fcmToken: data['fcmToken']?.toString(),
      address: data['address']?.toString(),
      age: data['age']?.toString(),
      gender: data['gender']?.toString(),
      phoneNo: data['phoneNo']?.toString(),
      alterPhoneNo: data['alterPhoneNo']?.toString(),
      workExperience: data['workExperience']?.toString(),
      educationDetail: data[FirestoreKeys.educationDetail]?.toString(),
      jobHours: data['jobHours']?.toString(),
      createdAt: parseFirestoreDate(data[FirestoreKeys.createdAt]),
      profilePhotoUrl: data['profilePhotoUrl']?.toString(),
      tenMarkSheetUrl: data['tenMarkSheetUrl']?.toString(),
      itiMarkSheetUrl: data['itiMarkSheetUrl']?.toString(),
      twelfthMarkSheetUrl: data['twelfthMarkSheetUrl']?.toString(),
      diplomaMarkSheetUrl:
          (data['diplomaMarkSheetUrl'] ?? data['DiplomaMarkSheeturl'])
              ?.toString(),
      pgUgMarkSheetUrl: data['pgUgMarkSheetUrl']?.toString(),
      govIDUrl: (data['govIDUrl'] ?? data['GovIDurl'])?.toString(),
    );
  }
}
