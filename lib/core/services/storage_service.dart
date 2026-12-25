import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';

/// Handles media and document uploads to Firebase Storage.
class StorageService {
  StorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  Future<String> uploadBytes({
    required String path,
    required Uint8List bytes,
    String? contentType,
  }) async {
    final ref = _storage.ref().child(path);
    final metadata = SettableMetadata(
      contentType: contentType,
      customMetadata: {
        'uploadedAt': DateTime.now().toIso8601String(),
      },
    );
    await ref.putData(bytes, metadata);
    return ref.getDownloadURL();
  }

  UploadTask uploadBytesWithProgress({
    required String path,
    required Uint8List bytes,
    String? contentType,
  }) {
    final ref = _storage.ref().child(path);
    final metadata = SettableMetadata(
      contentType: contentType,
      customMetadata: {
        'uploadedAt': DateTime.now().toIso8601String(),
      },
    );
    return ref.putData(bytes, metadata);
  }
}
