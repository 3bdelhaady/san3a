import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'backend.dart';

/// Firebase Auth (email and password) and Cloud Firestore.
class FirebaseBackend implements Backend {
  FirebaseBackend({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  @override
  bool get persistent => true;

  @override
  Stream<String?> get authUid => _auth.authStateChanges().map((u) => u?.uid);

  @override
  String? get currentUid => _auth.currentUser?.uid;

  String _message(FirebaseAuthException e, {required String fallback}) {
    switch (e.code) {
      case 'invalid-email':
        return 'الإيميل مش مكتوب صح.';
      case 'email-already-in-use':
        return 'الإيميل ده متسجّل قبل كده. جرّب تسجيل الدخول.';
      case 'weak-password':
        return 'الباسورد ضعيف. اكتب 6 حروف أو أرقام على الأقل.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'الإيميل أو الباسورد غلط.';
      case 'user-disabled':
        return 'الحساب ده متوقّف.';
      case 'too-many-requests':
        return 'محاولات كتير. جرّب بعد شوية.';
      case 'network-request-failed':
        return 'مفيش اتصال بالإنترنت.';
      case 'operation-not-allowed':
        return 'تسجيل الدخول بالإيميل مش مفعّل في Firebase (Authentication > Sign-in method).';
      default:
        return fallback;
    }
  }

  Future<void> _run(Future<Object?> Function() f, String fallback) async {
    try {
      await f();
    } on FirebaseAuthException catch (e) {
      throw BackendException(
        _message(e, fallback: fallback),
        code: 'auth/${e.code}',
      );
    }
  }

  @override
  Future<void> signUp(String email, String password) => _run(
    () => _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
    'تعذّر إنشاء الحساب.',
  );

  @override
  Future<void> signIn(String email, String password) => _run(
    () => _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
    'تعذّر تسجيل الدخول.',
  );

  @override
  Future<void> sendPasswordReset(String email) => _run(
    () => _auth.sendPasswordResetEmail(email: email.trim()),
    'تعذّر إرسال رسالة استعادة الباسورد.',
  );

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
    try {
      final d = await _db.doc(path).get();
      return d.exists ? _withId(d) : null;
    } on FirebaseException catch (e) {
      throw BackendException('', code: 'firestore/${e.code}');
    }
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
  Future<void> commit(List<WriteOp> ops) async {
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
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      throw BackendException('', code: 'firestore/${e.code}');
    }
  }
}
