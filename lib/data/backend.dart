import 'dart:async';

/// The seam between the app and the cloud. [AppState] keeps the working copy
/// of the data and talks to a [Backend] to sign in, listen and write. The
/// Firebase version is in `firebase_backend.dart`; tests use
/// [InMemoryBackend]; the demo build uses [LocalBackend] (nothing leaves the
/// device).

/// A failure with a message that is safe to show to the person (Arabic).
class BackendException implements Exception {
  BackendException(this.message, {this.code});
  final String message;

  /// The raw error code of the service (for example `auth/invalid-phone-number`
  /// or `firestore/permission-denied`). Shown in debug builds only.
  final String? code;
  @override
  String toString() => message;
}

/// What to listen to. All conditions are equalities, so every query can be
/// proven against the security rules.
class DataQuery {
  const DataQuery(
    this.collection, {
    this.equals = const {},
    this.arrayContains,
    this.docId,
  });

  final String collection;
  final Map<String, Object?> equals;

  /// `field -> value`: the array field must contain the value.
  final MapEntry<String, Object?>? arrayContains;

  /// Listen to a single document of the collection.
  final String? docId;
}

/// One write of a batch. Batches are atomic.
class WriteOp {
  const WriteOp.set(
    this.path,
    this.data, {
    this.increments = const {},
    this.arrayUnions = const {},
  }) : delete = false;
  const WriteOp.delete(this.path)
    : data = const {},
      increments = const {},
      arrayUnions = const {},
      delete = true;

  /// `collection/id`
  final String path;

  /// Merged into the document (created when missing).
  final Map<String, Object?> data;

  /// Numbers added to the stored value (race free).
  final Map<String, num> increments;

  /// Values added to a stored list when missing.
  final Map<String, List<String>> arrayUnions;
  final bool delete;
}

abstract class Backend {
  /// False for the local demo: there is no sign-in and nothing is stored.
  bool get persistent;

  /// The signed-in account id, null when signed out. Emits the current value
  /// first.
  Stream<String?> get authUid;
  String? get currentUid;

  /// Phone of the signed-in account in international form (+20...).
  String? get currentPhone;

  Future<void> sendCode(String phoneE164);
  Future<void> confirmCode(String code);
  Future<void> signOut();

  /// New unique document id.
  String newId();

  Future<Map<String, dynamic>?> getDoc(String path);

  /// Union of the documents of all [queries]; each map carries its `id`.
  Stream<List<Map<String, dynamic>>> watch(List<DataQuery> queries);

  Future<void> commit(List<WriteOp> ops);
}

/// Demo backend: signed out, no cloud, writes are dropped. The in-memory
/// [AppState] works on its seed data.
class LocalBackend implements Backend {
  @override
  bool get persistent => false;
  @override
  Stream<String?> get authUid => const Stream.empty();
  @override
  String? get currentUid => null;
  @override
  String? get currentPhone => null;
  @override
  Future<void> sendCode(String phoneE164) async {}
  @override
  Future<void> confirmCode(String code) async {}
  @override
  Future<void> signOut() async {}
  @override
  String newId() => throw UnsupportedError('local backend');
  @override
  Future<Map<String, dynamic>?> getDoc(String path) async => null;
  @override
  Stream<List<Map<String, dynamic>>> watch(List<DataQuery> queries) =>
      const Stream.empty();
  @override
  Future<void> commit(List<WriteOp> ops) async {}
}

/// Test double with the behaviour of the cloud: documents, equality queries,
/// live updates, phone codes (always [validCode]). Several
/// [InMemoryBackend.session]s share one database like several phones do.
class InMemoryBackend implements Backend {
  InMemoryBackend() : _db = _Db();
  InMemoryBackend._shared(this._db);

  static const validCode = '123456';

  final _Db _db;
  final _uid = StreamController<String?>.broadcast();
  String? _current;
  String? _phone;
  String? _pendingPhone;

  /// Test hooks: make a step fail with this error.
  BackendException? failSendCode;
  BackendException? failGetDoc;

  /// Another device on the same database.
  InMemoryBackend session() => InMemoryBackend._shared(_db);

  /// Stored documents, `collection/id -> data`.
  Map<String, Map<String, dynamic>> get docs => _db.docs;

  /// Test hook: set a stored field directly (what the console would do).
  void seed(String path, Map<String, dynamic> data) {
    _db.docs[path] = {...(_db.docs[path] ?? {}), ...data};
    _db.changed.add(null);
  }

  @override
  bool get persistent => true;
  @override
  Stream<String?> get authUid async* {
    yield _current;
    yield* _uid.stream;
  }

  @override
  String? get currentUid => _current;
  @override
  String? get currentPhone => _phone;

  @override
  Future<void> sendCode(String phoneE164) async {
    final f = failSendCode;
    if (f != null) throw f;
    _pendingPhone = phoneE164;
  }

  @override
  Future<void> confirmCode(String code) async {
    if (code != validCode) {
      throw BackendException('الكود غلط، جرّب تاني');
    }
    _phone = _pendingPhone;
    _current = 'uid-${_phone!.replaceAll('+', '')}';
    _uid.add(_current);
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _phone = null;
    _uid.add(null);
  }

  @override
  String newId() => 'id${_db.seq++}';

  @override
  Future<Map<String, dynamic>?> getDoc(String path) async {
    final f = failGetDoc;
    if (f != null) throw f;
    final d = _db.docs[path];
    return d == null ? null : {...d, 'id': path.split('/').last};
  }

  bool _matches(String path, Map<String, dynamic> d, DataQuery q) {
    if (!path.startsWith('${q.collection}/')) return false;
    final id = path.substring(q.collection.length + 1);
    if (q.docId != null && id != q.docId) return false;
    for (final e in q.equals.entries) {
      if (d[e.key] != e.value) return false;
    }
    final ac = q.arrayContains;
    if (ac != null) {
      final v = d[ac.key];
      if (v is! List || !v.contains(ac.value)) return false;
    }
    return true;
  }

  List<Map<String, dynamic>> _snapshot(List<DataQuery> queries) {
    final out = <String, Map<String, dynamic>>{};
    for (final e in _db.docs.entries) {
      for (final q in queries) {
        if (_matches(e.key, e.value, q)) {
          out[e.key] = {...e.value, 'id': e.key.split('/').last};
        }
      }
    }
    return out.values.toList();
  }

  @override
  Stream<List<Map<String, dynamic>>> watch(List<DataQuery> queries) {
    StreamSubscription? sub;
    late final StreamController<List<Map<String, dynamic>>> c;
    c = StreamController(
      onListen: () {
        // Subscribe before the first snapshot so no change is missed.
        sub = _db.changed.stream.listen((_) => c.add(_snapshot(queries)));
        c.add(_snapshot(queries));
      },
      onCancel: () => sub?.cancel(),
    );
    return c.stream;
  }

  @override
  Future<void> commit(List<WriteOp> ops) async {
    for (final op in ops) {
      if (op.delete) {
        _db.docs.remove(op.path);
        continue;
      }
      final d = {...(_db.docs[op.path] ?? {}), ...op.data};
      op.increments.forEach((k, v) => d[k] = ((d[k] as num?) ?? 0) + v);
      op.arrayUnions.forEach((k, v) {
        final list = List<String>.from((d[k] as List?) ?? const []);
        for (final x in v) {
          if (!list.contains(x)) list.add(x);
        }
        d[k] = list;
      });
      _db.docs[op.path] = d;
    }
    _db.changed.add(null);
  }
}

class _Db {
  final docs = <String, Map<String, dynamic>>{};
  final changed = StreamController<void>.broadcast();
  int seq = 1;
}
