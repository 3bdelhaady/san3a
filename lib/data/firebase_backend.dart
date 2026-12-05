import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'backend.dart';

/// Firebase Auth (phone OTP) and Cloud Firestore.
class FirebaseBackend implements Backend {
  FirebaseBackend({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  String? _verificationId;
  int? _resendToken;

  @override
  bool get persistent => true;

  @override
  Stream<String?> get authUid => _auth.authStateChanges().map((u) => u?.uid);

  @override
  String? get currentUid => _auth.currentUser?.uid;

  @override
  String? get currentPhone => _auth.currentUser?.phoneNumber;

  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-phone-number':
        return 'رقم الموبايل غير صحيح.';
      case 'invalid-verification-code':
        return 'الكود غلط، جرّب تاني.';
      case 'session-expired':
      case 'code-expired':
        return 'الكود انتهت صلاحيته. ابعت كود جديد.';
      case 'too-many-requests':
      case 'quota-exceeded':
        return 'محاولات كتير. جرّب بعد شوية.';
      case 'network-request-failed':
        return 'مفيش اتصال بالإنترنت.';
      case 'operation-not-allowed':
        return 'تسجيل الدخول بالموبايل مش مفعّل بعد.';
      default:
        return 'حصلت مشكلة في تسجيل الدخول. جرّب تاني.';
    }
  }

  @override
  Future<void> sendCode(String phoneE164) {
    final done = Completer<void>();
    _auth.verifyPhoneNumber(
      phoneNumber: phoneE164,
      timeout: const Duration(seconds: 60),
      forceResendingToken: _resendToken,
      // Android can read the SMS by itself and sign in without the code.
      verificationCompleted: (cred) async {
        try {
          await _auth.signInWithCredential(cred);
        } catch (_) {}
        if (!done.isCompleted) done.complete();
      },
      verificationFailed: (e) {
        if (!done.isCompleted) {
          done.completeError(BackendException(_message(e)));
        }
      },
      codeSent: (id, token) {
        _verificationId = id;
        _resendToken = token;
        if (!done.isCompleted) done.complete();
      },
      codeAutoRetrievalTimeout: (id) => _verificationId ??= id,
    );
    return done.future;
  }

  @override
  Future<void> confirmCode(String code) async {
    final id = _verificationId;
    if (id == null) throw BackendException('ابعت الكود الأول.');
    try {
      await _auth.signInWithCredential(
        PhoneAuthProvider.credential(verificationId: id, smsCode: code),
      );
    } on FirebaseAuthException catch (e) {
      throw BackendException(_message(e));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  String newId() => _db.collection('_ids').doc().id;

  Map<String, dynamic> _withId(DocumentSnapshot<Map<String, dynamic>> d) => {
    ...?d.data(),
    'id': d.id,
  };

  @override
  Future<Map<String, dynamic>?> getDoc(String path) async {
    final d = await _db.doc(path).get();
    return d.exists ? _withId(d) : null;
  }

  @override
  Stream<List<Map<String, dynamic>>> watch(List<DataQuery> queries) {
    final results = List.generate(
      queries.length,
      (_) => <String, Map<String, dynamic>>{},
    );
    final subs = <StreamSubscription>[];
    late final StreamController<List<Map<String, dynamic>>> out;

    void emit() => out.add([for (final m in results) ...m.values]);

    out = StreamController<List<Map<String, dynamic>>>(
      onListen: () {
        if (queries.isEmpty) emit();
        for (var i = 0; i < queries.length; i++) {
          final q = queries[i];
          if (q.docId != null) {
            subs.add(
              _db.collection(q.collection).doc(q.docId).snapshots().listen((d) {
                results[i] = d.exists ? {d.id: _withId(d)} : {};
                emit();
              }, onError: (_) => emit()),
            );
            continue;
          }
          Query<Map<String, dynamic>> query = _db.collection(q.collection);
          q.equals.forEach((k, v) => query = query.where(k, isEqualTo: v));
          final ac = q.arrayContains;
          if (ac != null) {
            query = query.where(ac.key, arrayContains: ac.value);
          }
          subs.add(
            query.snapshots().listen(
              (s) {
                results[i] = {for (final d in s.docs) d.id: _withId(d)};
                emit();
              },
              // A query the rules refuse gives no documents instead of
              // breaking the others.
              onError: (_) => emit(),
            ),
          );
        }
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return out.stream;
  }

  @override
  Future<void> commit(List<WriteOp> ops) {
    final batch = _db.batch();
    for (final op in ops) {
      final ref = _db.doc(op.path);
      if (op.delete) {
        batch.delete(ref);
        continue;
      }
      final data = <String, Object?>{...op.data};
      op.increments.forEach((k, v) => data[k] = FieldValue.increment(v));
      op.arrayUnions.forEach((k, v) => data[k] = FieldValue.arrayUnion(v));
      batch.set(ref, data, SetOptions(merge: true));
    }
    return batch.commit();
  }
}
