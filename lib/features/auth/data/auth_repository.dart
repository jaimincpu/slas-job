import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/fcm_service.dart';
import 'user_model.dart';

/// Handles authentication, role profile streaming, and atomic REGID allocation.
class AuthRepository {
  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FcmService? fcmService,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _fcmService = fcmService ?? FcmService();

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FcmService _fcmService;

  Stream<User?> authStateChanges() => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Stream<AppUser?> watchUserProfile(String uid) {
    return _firestore
        .collection(FirestoreKeys.users)
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? AppUser.fromFirestore(doc) : null);
  }

  Future<AppUser?> fetchUserProfile(String uid) async {
    final doc =
        await _firestore.collection(FirestoreKeys.users).doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromFirestore(doc);
  }

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Unable to resolve user session.',
      );
    }

    await _fcmService.syncTokenForUser(user.uid);
    final profile = await fetchUserProfile(user.uid);
    if (profile == null) {
      throw StateError(
        'Account profile not found in Firestore. Please contact support.',
      );
    }
    return profile;
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('User creation failed unexpectedly.');
    }

    final regId = await _allocateNextRegId();
    await _firestore.collection(FirestoreKeys.users).doc(user.uid).set({
      'name': name.trim(),
      'email': email.trim(),
      FirestoreKeys.roleField: FirestoreKeys.roleEmployee,
      FirestoreKeys.regField: FirestoreKeys.regNo,
      FirestoreKeys.regId: regId,
    });

    // Send standard Firebase verification email (non-blocking if SMTP/rate limited).
    try {
      await user.sendEmailVerification();
    } catch (_) {}
  }

  /// Atomically allocates the next sequential registration ID.
  Future<int> _allocateNextRegId() {
    final counterRef = _firestore
        .collection(FirestoreKeys.counters)
        .doc(FirestoreKeys.regCodeDoc);

    return _firestore.runTransaction<int>((transaction) async {
      final snapshot = await transaction.get(counterRef);
      final current = (snapshot.data()?[FirestoreKeys.regId] as int?) ?? 0;
      final next = current + 1;
      transaction.set(
        counterRef,
        {FirestoreKeys.regId: next},
        SetOptions(merge: true),
      );
      return next;
    });
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() => _auth.signOut();
}
