import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/storage_service.dart';

/// Selected upload payload (works across mobile, desktop, and web).
class PickedFilePayload {
  const PickedFilePayload({
    required this.name,
    required this.bytes,
    required this.extension,
  });

  final String name;
  final Uint8List bytes;
  final String extension;
}

/// Persists job seeker onboarding and profile updates to Firestore + Storage.
class ProfileRepository {
  ProfileRepository({
    FirebaseFirestore? firestore,
    StorageService? storageService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storageService = storageService ?? StorageService();

  final FirebaseFirestore _firestore;
  final StorageService _storageService;

  Future<void> saveCandidateProfile({
    required String uid,
    String? name,
    required String address,
    required String age,
    required String gender,
    required String phoneNo,
    required String alterPhoneNo,
    required String workExperience,
    required String educationDetail,
    required String jobHours,
    bool preserveCreatedAt = false,
    PickedFilePayload? profilePhoto,
    PickedFilePayload? tenMarkSheet,
    PickedFilePayload? itiMarkSheet,
    PickedFilePayload? twelfthMarkSheet,
    PickedFilePayload? diplomaMarkSheet,
    PickedFilePayload? pgUgMarkSheet,
    PickedFilePayload? govID,
  }) async {
    final data = <String, dynamic>{
      if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
      'address': address.trim(),
      'age': age.trim(),
      'gender': gender,
      'phoneNo': phoneNo.trim(),
      'alterPhoneNo': alterPhoneNo.trim(),
      'workExperience': workExperience.trim(),
      FirestoreKeys.educationDetail: educationDetail,
      'jobHours': jobHours,
      FirestoreKeys.regField: FirestoreKeys.regYes,
      if (!preserveCreatedAt) FirestoreKeys.createdAt: Timestamp.now(),
    };

    if (profilePhoto != null) {
      data['profilePhotoUrl'] = await _storageService.uploadBytes(
        path: 'profile_photos/$uid.jpg',
        bytes: profilePhoto.bytes,
        contentType: 'image/jpeg',
      );
    }

    if (tenMarkSheet != null) {
      data['tenMarkSheetUrl'] = await _storageService.uploadBytes(
        path: 'documents/${uid}_tenMarkSheet.${tenMarkSheet.extension}',
        bytes: tenMarkSheet.bytes,
        contentType: 'application/pdf',
      );
    }

    if (itiMarkSheet != null) {
      data['itiMarkSheetUrl'] = await _storageService.uploadBytes(
        path: 'documents/${uid}_itiMarkSheet.${itiMarkSheet.extension}',
        bytes: itiMarkSheet.bytes,
        contentType: 'application/pdf',
      );
    }

    if (twelfthMarkSheet != null) {
      data['twelfthMarkSheetUrl'] = await _storageService.uploadBytes(
        path: 'documents/${uid}_twelfthMarkSheet.${twelfthMarkSheet.extension}',
        bytes: twelfthMarkSheet.bytes,
        contentType: 'application/pdf',
      );
    }

    if (diplomaMarkSheet != null) {
      data['diplomaMarkSheetUrl'] = await _storageService.uploadBytes(
        path: 'documents/${uid}_diplomaMarkSheet.${diplomaMarkSheet.extension}',
        bytes: diplomaMarkSheet.bytes,
        contentType: 'application/pdf',
      );
    }

    if (pgUgMarkSheet != null) {
      data['pgUgMarkSheetUrl'] = await _storageService.uploadBytes(
        path: 'documents/${uid}_pgUgMarkSheet.${pgUgMarkSheet.extension}',
        bytes: pgUgMarkSheet.bytes,
        contentType: 'application/pdf',
      );
    }

    if (govID != null) {
      data['govIDUrl'] = await _storageService.uploadBytes(
        path: 'documents/${uid}_govID.${govID.extension}',
        bytes: govID.bytes,
        contentType: 'application/pdf',
      );
    }

    await _firestore
        .collection(FirestoreKeys.users)
        .doc(uid)
        .set(data, SetOptions(merge: true));
  }
}
