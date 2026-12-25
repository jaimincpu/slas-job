import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:file_saver/file_saver.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/storage_service.dart';
import '../../auth/data/user_model.dart';
import '../../jobs/data/job_post_model.dart';

/// Result returned after generating and uploading an Excel export.
class ExcelExportResult {
  const ExcelExportResult({
    required this.fileName,
    required this.rowCount,
    required this.downloadUrl,
  });

  final String fileName;
  final int rowCount;
  final String downloadUrl;
}

/// Repository for Admin candidate management, application decisions, and Excel export.
class AdminRepository {
  AdminRepository({
    FirebaseFirestore? firestore,
    StorageService? storageService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storageService = storageService ?? StorageService();

  final FirebaseFirestore _firestore;
  final StorageService _storageService;

  /// Streams all employee candidates sorted newest first.
  Stream<List<AppUser>> watchAllCandidates() {
    return _firestore
        .collection(FirestoreKeys.users)
        .where(FirestoreKeys.roleField, isEqualTo: FirestoreKeys.roleEmployee)
        .snapshots()
        .map((snap) {
      final users = snap.docs.map(AppUser.fromFirestore).toList();
      users.sort((a, b) {
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
      return users;
    });
  }

  /// Streams all applicants for a given [postId].
  Stream<List<JobApplication>> watchPostApplications(String postId) {
    return _firestore
        .collection(FirestoreKeys.posts)
        .doc(postId)
        .collection(FirestoreKeys.userApplications)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => JobApplication.fromFirestore(doc, postId: postId))
              .toList(),
        );
  }

  /// Persists approval or rejection decision in Firestore.
  Future<void> updateApplicationStatus({
    required String postId,
    required String userId,
    required ApplicationStatus status,
    String? adminNote,
  }) {
    return _firestore
        .collection(FirestoreKeys.posts)
        .doc(postId)
        .collection(FirestoreKeys.userApplications)
        .doc(userId)
        .set({
      FirestoreKeys.applicationStatus: status.name,
      FirestoreKeys.applicationReviewedAt: Timestamp.now(),
      if (adminNote != null && adminNote.trim().isNotEmpty)
        FirestoreKeys.applicationAdminNote: adminNote.trim(),
    }, SetOptions(merge: true));
  }

  /// Builds an Excel workbook from filtered candidates, uploads to Storage, and saves locally.
  Future<ExcelExportResult> exportCandidatesToExcel({
    required List<AppUser> candidates,
    required DateTime startDate,
    required DateTime endDate,
    required void Function(double progress) onProgress,
  }) async {
    final rangeStart = DateTime(startDate.year, startDate.month, startDate.day);
    final rangeEnd =
        DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);

    final filtered = candidates.where((c) {
      final created = c.createdAt;
      if (created == null) return false;
      return !created.isBefore(rangeStart) && !created.isAfter(rangeEnd);
    }).toList();

    final workbookBytes = buildExcelBytes(filtered);
    final fileName =
        'SlasJob_Candidates_${DateTime.now().millisecondsSinceEpoch}.xlsx';

    final uploadTask = _storageService.uploadBytesWithProgress(
      path: 'export_data/$fileName',
      bytes: workbookBytes,
      contentType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );

    final sub = uploadTask.snapshotEvents.listen((event) {
      if (event.totalBytes > 0) {
        onProgress(event.bytesTransferred / event.totalBytes);
      }
    });

    try {
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      await _firestore.collection(FirestoreKeys.exportData).add({
        'fileName': fileName,
        'downloadUrl': downloadUrl,
        'rowCount': filtered.length,
        FirestoreKeys.createdAt: Timestamp.now(),
      });

      // Also save locally for immediate access.
      try {
        await FileSaver.instance.saveFile(
          name: fileName.replaceAll('.xlsx', ''),
          bytes: workbookBytes,
          fileExtension: 'xlsx',
          mimeType: MimeType.microsoftExcel,
        );
      } catch (_) {
        // Cloud upload still succeeded even if local save is cancelled/unsupported.
      }

      return ExcelExportResult(
        fileName: fileName,
        rowCount: filtered.length,
        downloadUrl: downloadUrl,
      );
    } finally {
      await sub.cancel();
    }
  }

  /// Pure helper for generating `.xlsx` bytes (exposed for unit testing).
  static Uint8List buildExcelBytes(List<AppUser> users) {
    final excel = Excel.createExcel();
    const sheetName = 'UserDetails';
    final sheet = excel[sheetName];
    if (excel.sheets.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    const headers = [
      'REGID',
      'Name',
      'Email',
      'Phone No',
      'Alternate Phone',
      'Address',
      'Age',
      'Gender',
      'Job Hours',
      'Work Experience',
      'Education Detail',
    ];

    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());

    for (final user in users) {
      sheet.appendRow([
        TextCellValue(user.regId?.toString() ?? 'N/A'),
        TextCellValue(user.name),
        TextCellValue(user.email),
        TextCellValue(user.phoneNo ?? ''),
        TextCellValue(user.alterPhoneNo ?? ''),
        TextCellValue(user.address ?? ''),
        TextCellValue(user.age ?? ''),
        TextCellValue(user.gender ?? ''),
        TextCellValue(user.jobHours ?? ''),
        TextCellValue(user.workExperience ?? ''),
        TextCellValue(user.educationDetail ?? ''),
      ]);
    }

    final encoded = excel.encode();
    if (encoded == null) {
      throw StateError('Failed to encode Excel workbook.');
    }
    return Uint8List.fromList(encoded);
  }
}
