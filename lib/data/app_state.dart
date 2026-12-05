import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import 'backend.dart';
import 'ledger.dart';
import 'mock_data.dart';
import 'models.dart';
import 'serialization.dart';

/// The working copy of all data, shared by every screen. Screens only call the
/// public methods here.
///
/// Two modes, chosen by the [Backend]:
///  * demo ([LocalBackend]): seeded mock data, nothing is stored;
///  * cloud (Firebase or [InMemoryBackend]): sign-in with a phone code, the
///    account role comes from the user record, lists are filled from live
///    queries that match the security rules, and every change is written
///    through the backend.
class AppState extends ChangeNotifier {
  AppState({DateTime? now, Backend? backend})
    : backend = backend ?? LocalBackend(),
      _fixedNow = now {
    if (this.backend.persistent) {
      specialties = [];
      areas = [];
      craftsmen = [];
      _requests = [];
      offers = [];
      messages = [];
      complaints = [];
      ledger = [];
      ratings = [];
      booting = true;
      _authSub = this.backend.authUid.listen(_onAuth);
    } else {
      final seed = MockData.build(now ?? DateTime.now());
      specialties = seed.specialties;
      areas = seed.areas;
      craftsmen = seed.craftsmen;
      _requests = seed.requests;
      offers = seed.offers;
      messages = seed.messages;
      complaints = seed.complaints;
      ledger = seed.ledger;
      ratings = seed.ratings;
    }
  }

  final Backend backend;
  StreamSubscription<String?>? _authSub;
  final _subs = <StreamSubscription>[];

  bool get cloud => backend.persistent;

  /// True while a saved sign-in is being restored at start.
  bool booting = false;

  /// Last problem to show to the person (a failed write or a failed photo
  /// upload). The app shows it once and clears it.
  String? notice;

  void _notice(String text) {
    notice = text;
    notifyListeners();
  }

  void clearNotice() => notice = null;

  @override
  void dispose() {
    _authSub?.cancel();
    _stopListening();
    super.dispose();
  }

  /// A request that nobody picked expires after this long.
  static const requestLifetime = Duration(days: 7);

  DateTime? _fixedNow;
  DateTime get _now => _fixedNow ?? DateTime.now();

  /// Tests move the clock with this.
  set debugNow(DateTime v) => _fixedNow = v;

  // Identity of the demo customer.
  static const mockUserId = 'u1';

  /// Name written on the requests of a customer. Customers have no profile
  /// name yet.
  static const mockUserName = 'طالب جامعة قنا';

  Role? role;

  /// Phone of the account in local form (01...).
  String? phone;

  /// Account id of the signed-in person (cloud mode).
  String? uid;

  /// The id the customer's own data is stored under.
  String get userId => uid ?? mockUserId;

  Role? _pendingRole;
  String? _pendingPhone;

  /// The craftsman account of the signed-in phone, or null while the person
  /// has not registered yet.
  String? currentCraftsmanId;

  late List<Specialty> specialties;
  late List<Area> areas;
  late List<Craftsman> craftsmen;
  late List<ServiceRequest> _requests;
  late List<Offer> offers;
  late List<ChatMessage> messages;
  late List<Complaint> complaints;
  late List<LedgerEntry> ledger;
  late List<Rating> ratings;

  // The shared lists and the commission live in one document, config/app.
  bool _configLoaded = false;
  Map<String, dynamic>? _config;

  /// Commission percentage, controlled by the admin. Starts at 0%.
  double commissionPercent = 0;

  int _seq = 1000;
  String _id(String p) => cloud ? backend.newId() : '$p${_seq++}';

  /// All requests. Open requests older than [requestLifetime] are expired
  /// first, so every screen sees the same state.
  List<ServiceRequest> get requests {
    _expireStale();
    return _requests;
  }

  void _expireStale() {
    final now = _now;
    for (final r in _requests) {
      if (r.status == RequestStatus.open &&
          now.difference(r.openedAt) >= requestLifetime) {
        r.status = RequestStatus.expired;
      }
    }
  }

  // ---------------------------------------------------------------- session

  /// Demo only: signs in with a phone, no account.
  void signIn(Role r, String phoneNumber) {
    role = r;
    phone = phoneNumber;
    currentCraftsmanId = r == Role.craftsman
        ? craftsmen.where((c) => c.phone == phoneNumber).firstOrNull?.id
        : null;
    notifyListeners();
  }

  /// The message for a failure. Debug builds add the raw error code on a
  /// second line so a failure can be diagnosed from the screen.
  static String _failure(String message, Object e) {
    final code = e is BackendException ? e.code : 'error/${e.runtimeType}';
    return kDebugMode && code != null ? '$message\n($code)' : message;
  }

  /// Creates an account. The role is only a hint for a new account (admins
  /// are made by hand in the console). The phone is typed by the person and
  /// not verified. Returns a message to show when it failed.
  Future<String?> signUp(
    Role r, {
    required String email,
    required String password,
    required String phone,
  }) async {
    _pendingRole = r == Role.craftsman ? Role.craftsman : Role.user;
    _pendingPhone = phone;
    try {
      await backend.signUp(email, password);
      return null;
    } catch (e) {
      // Failure 1: the account could not be created.
      final m = e is BackendException && e.message.isNotEmpty
          ? e.message
          : 'تعذّر إنشاء الحساب.';
      return _failure(m, e);
    }
  }

  /// Signs in to an existing account. Returns a message when it failed.
  Future<String?> logIn(String email, String password) async {
    _pendingRole = null;
    _pendingPhone = null;
    try {
      await backend.signIn(email, password);
      return null;
    } catch (e) {
      // Failure 2: the email or password was refused.
      final m = e is BackendException && e.message.isNotEmpty
          ? e.message
          : 'الإيميل أو الباسورد غلط.';
      return _failure(m, e);
    }
  }

  /// Sends the password reset email. Returns a message when it failed.
  Future<String?> resetPassword(String email) async {
    try {
      await backend.sendPasswordReset(email);
      return null;
    } catch (e) {
      final m = e is BackendException && e.message.isNotEmpty
          ? e.message
          : 'تعذّر إرسال رسالة استعادة الباسورد.';
      return _failure(m, e);
    }
  }

  Future<void> signOut() async {
    if (cloud) {
      await backend.signOut();
      return;
    }
    _clearSession();
    notifyListeners();
  }

  void _clearSession() {
    _stopListening();
    role = null;
    phone = null;
    uid = null;
    currentCraftsmanId = null;
    if (cloud) {
      specialties = [];
      areas = [];
      craftsmen = [];
      _requests = [];
      offers = [];
      messages = [];
      complaints = [];
      ledger = [];
      ratings = [];
      commissionPercent = 0;
    }
  }

  Future<void> _onAuth(String? id) async {
    if (id == null) {
      _clearSession();
      booting = false;
      notifyListeners();
      return;
    }
    if (uid == id && role != null) return;
    try {
      var rec = await backend.getDoc('users/$id');
      if (rec == null) {
        final r = _pendingRole ?? Role.user;
        rec = {
          'role': r.name,
          'phone': _pendingPhone ?? '',
          'createdAt': _now.millisecondsSinceEpoch,
        };
        await backend.commit([WriteOp.set('users/$id', rec)]);
      }
      uid = id;
      role =
          Role.values.where((r) => r.name == rec!['role']).firstOrNull ??
          Role.user;
      phone = rec['phone'] as String?;
      currentCraftsmanId = role == Role.craftsman ? id : null;
      _startListening();
    } catch (e) {
      // Failure 3: sign-in worked, but the user record could not be
      // read or created (for example the Firestore rules are not deployed).
      await backend.signOut();
      _clearSession();
      notice = _failure(
        'تم تسجيل الدخول لكن تعذّر فتح حسابك على قاعدة البيانات. اتأكد إن قاعدة Firestore موجودة والقواعد منشورة.',
        e,
      );
    }
    booting = false;
    notifyListeners();
  }

  // ---------------------------------------------------------------- listening

  void _stopListening() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _craftsmanQuerySig = null;
    _requestSubs.clear();
    _configLoaded = false;
    _config = null;
  }

  void _listen(List<DataQuery> q, void Function(List<Map<String, dynamic>>) f) {
    _subs.add(
      backend.watch(q).listen((docs) {
        f(docs);
        notifyListeners();
      }),
    );
  }

  final _requestSubs = <StreamSubscription>[];
  String? _craftsmanQuerySig;

  void _startListening() {
    final me = uid!;
    _listen([const DataQuery('config')], (d) {
      _config = d.where((x) => x['id'] == 'app').firstOrNull;
      final c = _config;
      specialties = [
        for (final m in (c?['specialties'] as List?) ?? const [])
          specialtyFromMap(Map<String, dynamic>.from(m as Map)),
      ];
      areas = [
        for (final m in (c?['areas'] as List?) ?? const [])
          areaFromMap(Map<String, dynamic>.from(m as Map)),
      ];
      commissionPercent = (c?['commissionPercent'] as num?)?.toDouble() ?? 0;
      _configLoaded = true;
      _maybeSeed();
    });

    switch (role!) {
      case Role.user:
        _listen([
          DataQuery('requests', equals: {'userId': me}),
        ], (d) => _requests = d.map(requestFromMap).toList());
        _listen([
          DataQuery('offers', equals: {'requestUserId': me}),
        ], (d) => offers = d.map(offerFromMap).toList());
        _listen([
          DataQuery('messages', equals: {'userId': me}),
        ], (d) => messages = d.map(messageFromMap).toList());
        _listen([
          const DataQuery('craftsmen', equals: {'status': 'approved'}),
        ], (d) => craftsmen = d.map(craftsmanFromMap).toList());
        _listen([
          const DataQuery('ratings', equals: {'fromRole': 'user'}),
          DataQuery('ratings', equals: {'toId': me}),
        ], (d) => ratings = d.map(ratingFromMap).toList());
      case Role.craftsman:
        _listen([DataQuery('craftsmen', docId: me)], (d) {
          craftsmen = d.map(craftsmanFromMap).toList();
          _refreshCraftsmanQueries();
        });
        _listen([
          DataQuery('offers', equals: {'craftsmanId': me}),
        ], (d) => offers = d.map(offerFromMap).toList());
        _listen([
          DataQuery('messages', equals: {'craftsmanId': me}),
        ], (d) => messages = d.map(messageFromMap).toList());
        _listen([
          DataQuery('ledger', equals: {'craftsmanId': me}),
        ], (d) => ledger = d.map(ledgerFromMap).toList());
        _listen([
          const DataQuery('ratings', equals: {'fromRole': 'user'}),
          DataQuery('ratings', equals: {'fromUid': me}),
        ], (d) => ratings = d.map(ratingFromMap).toList());
      case Role.admin:
        _listen([
          const DataQuery('craftsmen'),
        ], (d) => craftsmen = d.map(craftsmanFromMap).toList());
        _listen([
          const DataQuery('requests'),
        ], (d) => _requests = d.map(requestFromMap).toList());
        _listen([
          const DataQuery('offers'),
        ], (d) => offers = d.map(offerFromMap).toList());
        _listen([
          const DataQuery('complaints'),
        ], (d) => complaints = d.map(complaintFromMap).toList());
        _listen([
          const DataQuery('ledger'),
        ], (d) => ledger = d.map(ledgerFromMap).toList());
        _listen([
          const DataQuery('ratings'),
        ], (d) => ratings = d.map(ratingFromMap).toList());
    }
  }

  /// An approved craftsman listens to the open requests of each of his
  /// (specialty, area) pairs, plus every request he sent an offer on. One
  /// query per pair, because the rules check both values.
  void _refreshCraftsmanQueries() {
    final c = currentCraftsman;
    final approved = c?.status == CraftsmanStatus.approved;
    final sig = approved
        ? '${(List.of(c!.specialtyIds)..sort()).join(',')}|${(List.of(c.areaIds)..sort()).join(',')}'
        : '';
    if (sig == _craftsmanQuerySig) return;
    _craftsmanQuerySig = sig;
    for (final s in _requestSubs) {
      s.cancel();
      _subs.remove(s);
    }
    _requestSubs.clear();
    if (!approved) {
      _requests = [];
      return;
    }
    final queries = [
      DataQuery('requests', arrayContains: MapEntry('offerCraftsmanIds', uid)),
      for (final s in c!.specialtyIds)
        for (final a in c.areaIds)
          DataQuery(
            'requests',
            equals: {'status': 'open', 'specialtyId': s, 'areaId': a},
          ),
    ];
    final sub = backend.watch(queries).listen((d) {
      _requests = d.map(requestFromMap).toList();
      notifyListeners();
    });
    _requestSubs.add(sub);
    _subs.add(sub);
  }

  /// A new project has no lists yet. The first person to open the app, of
  /// any role, writes the starting specialties, areas and a 0% commission
  /// into config/app. Only what is missing is filled, so lists that exist
  /// are never replaced. Once the document exists only an admin can change
  /// it, so a customer or craftsman never writes it again.
  void _maybeSeed() {
    if (!_configLoaded) return;
    final c = _config;
    if (c != null && role != Role.admin) return;
    final seed = MockData.build(_now);
    final fill = <String, Object?>{
      if (c == null || c['commissionPercent'] == null) 'commissionPercent': 0,
      if (c == null || c['specialties'] == null)
        'specialties': [for (final x in seed.specialties) _specialtyMap(x)],
      if (c == null || c['areas'] == null)
        'areas': [for (final x in seed.areas) _areaMap(x)],
    };
    if (fill.isEmpty) return;
    // Mark the document as present so one snapshot cannot trigger two writes.
    _config = {...?c, ...fill, 'id': 'app'};
    _write([WriteOp.set('config/app', fill)]);
  }

  Map<String, Object?> _specialtyMap(Specialty s) => {
    'id': s.id,
    ...specialtyToMap(s),
  };
  Map<String, Object?> _areaMap(Area a) => {'id': a.id, ...areaToMap(a)};

  void _saveLists() {
    _write([
      WriteOp.set('config/app', {
        'specialties': [for (final x in specialties) _specialtyMap(x)],
        'areas': [for (final x in areas) _areaMap(x)],
      }),
    ]);
  }

  /// Sends changes to the backend without making the screen wait. A refused
  /// write shows a notice.
  void _write(List<WriteOp> ops) {
    if (!cloud || ops.isEmpty) return;
    unawaited(
      backend.commit(ops).catchError((_) {
        _notice('تعذّر حفظ التغيير. اتأكد من الاتصال وجرّب تاني.');
      }),
    );
  }

  // ---------------------------------------------------------------- lookups

  String specialtyName(String id) =>
      specialties.where((s) => s.id == id).firstOrNull?.name ?? '-';

  String areaName(String id) =>
      areas.where((a) => a.id == id).firstOrNull?.name ?? '-';

  /// A craftsman by id. A craftsman that cannot be read (for example one who
  /// was suspended) shows as a dash instead of breaking the screen.
  Craftsman craftsman(String id) =>
      craftsmen.where((c) => c.id == id).firstOrNull ??
      Craftsman(
        id: id,
        name: '-',
        phone: '',
        specialtyIds: [],
        areaIds: [],
        status: CraftsmanStatus.suspended,
      );

  Craftsman? get currentCraftsman => currentCraftsmanId == null
      ? null
      : craftsmen.where((c) => c.id == currentCraftsmanId).firstOrNull;

  /// The signed-in craftsman. Only valid after registration.
  Craftsman get me => currentCraftsman!;

  String get _craftsmanId => currentCraftsmanId!;

  ServiceRequest request(String id) => requests.firstWhere((r) => r.id == id);

  Offer offer(String id) => offers.firstWhere((o) => o.id == id);

  /// Offers on a request, cheapest first. Withdrawn offers are left out.
  List<Offer> offersFor(String requestId) =>
      offers
          .where(
            (o) =>
                o.requestId == requestId && o.status != OfferStatus.withdrawn,
          )
          .toList()
        ..sort((a, b) => a.price.compareTo(b.price));

  /// The signed-in craftsman's live offer on a request (not withdrawn).
  Offer? myOfferOn(String requestId) => offers
      .where(
        (o) =>
            o.requestId == requestId &&
            o.craftsmanId == currentCraftsmanId &&
            o.status != OfferStatus.withdrawn,
      )
      .firstOrNull;

  // ------------------------------------------------------------ user flow

  List<ServiceRequest> get myRequests {
    final list = requests.where((r) => r.userId == userId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Posts a request (text only in version 1).
  ServiceRequest postRequest({
    required String specialtyId,
    required String areaId,
    required String description,
  }) {
    final id = _id('r');
    final r = ServiceRequest(
      id: id,
      userId: userId,
      userName: mockUserName,
      specialtyId: specialtyId,
      areaId: areaId,
      description: description,
      createdAt: _now,
    );
    _requests.add(r);
    _write([WriteOp.set('requests/$id', requestToMap(r))]);
    notifyListeners();
    return r;
  }

  void cancelRequest(String requestId) {
    request(requestId).status = RequestStatus.cancelled;
    _write([
      WriteOp.set('requests/$requestId', {'status': 'cancelled'}),
    ]);
    notifyListeners();
  }

  /// Whole days left before an open request expires (0 on the last day).
  int daysLeft(ServiceRequest r) {
    final left = requestLifetime - _now.difference(r.openedAt);
    return left.isNegative ? 0 : left.inDays;
  }

  /// One tap reopen of an expired request: a new 7-day period starts. The
  /// offers it already had stay.
  void reopenRequest(String requestId) {
    final r = request(requestId);
    if (r.status != RequestStatus.expired) return;
    r.status = RequestStatus.open;
    r.openedAt = _now;
    _write([
      WriteOp.set('requests/$requestId', {
        'status': 'open',
        'openedAt': _now.millisecondsSinceEpoch,
      }),
    ]);
    notifyListeners();
  }

  /// The user picks one offer. The other offers on the request are closed.
  void acceptOffer(String offerId) {
    final chosen = offer(offerId);
    final req = request(chosen.requestId);
    if (req.status != RequestStatus.open) return;
    if (chosen.status != OfferStatus.pending) return;
    final ops = <WriteOp>[];
    for (final o in offers.where(
      (o) => o.requestId == req.id && o.status != OfferStatus.withdrawn,
    )) {
      o.status = o.id == offerId ? OfferStatus.accepted : OfferStatus.rejected;
      ops.add(WriteOp.set('offers/${o.id}', {'status': o.status.name}));
    }
    req.acceptedOfferId = offerId;
    req.status = RequestStatus.inProgress;
    ops.add(
      WriteOp.set('requests/${req.id}', {
        'status': 'inProgress',
        'acceptedOfferId': offerId,
      }),
    );
    _write(ops);
    notifyListeners();
  }

  /// Marks an in-progress job as done and records the money side.
  ///
  /// Only cash is available for now (online payment is a disabled button), but
  /// the online branch is implemented and tested so it is ready when a gateway
  /// is added.
  void completeJob(String requestId, PaymentMethod method) {
    final req = request(requestId);
    if (req.status != RequestStatus.inProgress) return;
    final accepted = offer(req.acceptedOfferId!);
    final c = craftsman(accepted.craftsmanId);
    final price = accepted.price;
    final duesBefore = c.dues;
    final ledgerBefore = ledger.length;

    if (method == PaymentMethod.cash) {
      final due = commissionFor(price, commissionPercent);
      if (due > 0) {
        c.dues = round2(c.dues + due);
        ledger.add(
          LedgerEntry(
            id: _id('l'),
            craftsmanId: c.id,
            requestId: req.id,
            type: LedgerType.commissionDue,
            amount: due,
            createdAt: _now,
          ),
        );
      }
    } else {
      final split = splitOnlinePayment(
        price: price,
        ratePercent: commissionPercent,
        outstandingDues: c.dues,
      );
      if (split.duesCleared > 0) {
        ledger.add(
          LedgerEntry(
            id: _id('l'),
            craftsmanId: c.id,
            requestId: req.id,
            type: LedgerType.dueSettled,
            amount: split.duesCleared,
            createdAt: _now,
          ),
        );
      }
      if (split.commissionTaken > 0) {
        ledger.add(
          LedgerEntry(
            id: _id('l'),
            craftsmanId: c.id,
            requestId: req.id,
            type: LedgerType.onlineCommission,
            amount: split.commissionTaken,
            createdAt: _now,
          ),
        );
      }
      if (split.commissionLeftAsDue > 0) {
        ledger.add(
          LedgerEntry(
            id: _id('l'),
            craftsmanId: c.id,
            requestId: req.id,
            type: LedgerType.commissionDue,
            amount: split.commissionLeftAsDue,
            createdAt: _now,
          ),
        );
      }
      c.dues = round2(c.dues - split.duesCleared + split.commissionLeftAsDue);
    }

    req.paymentMethod = method;
    req.status = RequestStatus.done;
    c.jobsDone += 1;
    _write([
      WriteOp.set('requests/${req.id}', {
        'status': 'done',
        'paymentMethod': method.name,
      }),
      // Dues and the job count are added to, so two jobs finishing at the
      // same moment cannot overwrite each other.
      WriteOp.set(
        'craftsmen/${c.id}',
        const {},
        increments: {'dues': round2(c.dues - duesBefore), 'jobsDone': 1},
      ),
      for (final l in ledger.skip(ledgerBefore))
        WriteOp.set('ledger/${l.id}', ledgerToMap(l)),
    ]);
    notifyListeners();
  }

  void fileComplaint(String requestId, String text) {
    final req = request(requestId);
    final accepted = req.acceptedOfferId == null
        ? null
        : offer(req.acceptedOfferId!);
    complaints.add(
      Complaint(
        id: _id('k'),
        requestId: requestId,
        fromName: req.userName,
        aboutName: accepted == null
            ? '-'
            : craftsman(accepted.craftsmanId).name,
        text: text,
        createdAt: _now,
        fromUserId: userId,
      ),
    );
    _write([
      WriteOp.set(
        'complaints/${complaints.last.id}',
        complaintToMap(complaints.last),
      ),
    ]);
    notifyListeners();
  }

  // ------------------------------------------------------- craftsman flow

  /// Open requests that match the craftsman's specialties and areas.
  List<ServiceRequest> incomingRequests({String? specialtyId, String? areaId}) {
    final c = me;
    final list = requests.where((r) {
      if (r.status != RequestStatus.open) return false;
      if (!c.specialtyIds.contains(r.specialtyId)) return false;
      if (!c.areaIds.contains(r.areaId)) return false;
      if (specialtyId != null && r.specialtyId != specialtyId) return false;
      if (areaId != null && r.areaId != areaId) return false;
      return true;
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Offer sendOffer({
    required String requestId,
    required double price,
    required String note,
  }) {
    final req = request(requestId);
    final o = Offer(
      id: _id('o'),
      requestId: requestId,
      requestUserId: req.userId,
      craftsmanId: _craftsmanId,
      price: price,
      note: note,
      createdAt: _now,
    );
    offers.add(o);
    if (!req.offerCraftsmanIds.contains(_craftsmanId)) {
      req.offerCraftsmanIds.add(_craftsmanId);
    }
    _write([
      WriteOp.set('offers/${o.id}', offerToMap(o)),
      WriteOp.set(
        'requests/$requestId',
        const {},
        arrayUnions: {
          'offerCraftsmanIds': [_craftsmanId],
        },
      ),
    ]);
    notifyListeners();
    return o;
  }

  /// A craftsman withdraws his own offer before the customer picks. Offers
  /// are not editable: he can withdraw and send a new one.
  bool withdrawOffer(String offerId) {
    final o = offer(offerId);
    if (o.craftsmanId != currentCraftsmanId) return false;
    if (o.status != OfferStatus.pending) return false;
    if (request(o.requestId).status != RequestStatus.open) return false;
    o.status = OfferStatus.withdrawn;
    _write([
      WriteOp.set('offers/${o.id}', {'status': 'withdrawn'}),
    ]);
    notifyListeners();
    return true;
  }

  List<Offer> get myOffers =>
      offers
          .where(
            (o) =>
                o.craftsmanId == _craftsmanId &&
                o.status != OfferStatus.withdrawn &&
                _requests.any((r) => r.id == o.requestId),
          )
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<LedgerEntry> get myLedger =>
      ledger.where((l) => l.craftsmanId == _craftsmanId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  // ------------------------------------------------------------------ chat

  List<ChatMessage> thread(String offerId) =>
      messages.where((m) => m.offerId == offerId).toList()
        ..sort((a, b) => a.sentAt.compareTo(b.sentAt));

  void sendMessage(String offerId, String text) {
    final r = role;
    if (r == null || r == Role.admin) return;
    final o = offer(offerId);
    final m = ChatMessage(
      offerId: offerId,
      userId: o.requestUserId.isNotEmpty
          ? o.requestUserId
          : request(o.requestId).userId,
      craftsmanId: o.craftsmanId,
      fromRole: r,
      text: text,
      sentAt: _now,
    );
    messages.add(m);
    _write([
      WriteOp.set(
        'messages/${cloud ? backend.newId() : _id('m')}',
        messageToMap(m, uid ?? ''),
      ),
    ]);
    notifyListeners();
  }

  /// Offers that have at least one message and belong to the signed-in role.
  List<Offer> get myThreads {
    final ids = messages.map((m) => m.offerId).toSet();
    final list = offers.where((o) {
      if (!ids.contains(o.id)) return false;
      if (!_requests.any((r) => r.id == o.requestId)) return false;
      if (role == Role.craftsman) return o.craftsmanId == _craftsmanId;
      return request(o.requestId).userId == userId;
    }).toList();
    list.sort(
      (a, b) => thread(b.id).last.sentAt.compareTo(thread(a.id).last.sentAt),
    );
    return list;
  }

  // ------------------------------------------------- craftsman registration

  /// Creates the craftsman account of the signed-in phone, or updates it when
  /// a rejected craftsman resubmits. Either way the account goes to
  /// [CraftsmanStatus.pending] and the old rejection reason is cleared.
  /// The admin decides on the name, phone, specialties and areas. Returns
  /// false when the data is incomplete or the account cannot resubmit.
  bool submitRegistration({
    required String name,
    required List<String> specialtyIds,
    required List<String> areaIds,
  }) {
    if (role != Role.craftsman || phone == null) return false;
    if (name.trim().length < 3 || specialtyIds.isEmpty || areaIds.isEmpty) {
      return false;
    }
    final existing = currentCraftsman;
    if (existing != null && existing.status != CraftsmanStatus.rejected) {
      return false;
    }
    final id = existing?.id ?? (uid ?? _id('c'));
    if (existing == null) {
      final c = Craftsman(
        id: id,
        name: name.trim(),
        phone: phone!,
        specialtyIds: List.of(specialtyIds),
        areaIds: List.of(areaIds),
        status: CraftsmanStatus.pending,
      );
      craftsmen.add(c);
      currentCraftsmanId = c.id;
      _write([WriteOp.set('craftsmen/$id', craftsmanToMap(c))]);
    } else {
      existing
        ..name = name.trim()
        ..specialtyIds = List.of(specialtyIds)
        ..areaIds = List.of(areaIds)
        ..status = CraftsmanStatus.pending
        ..rejectionReason = null;
      // Only the form fields: dues and job count are never sent from here.
      _write([
        WriteOp.set('craftsmen/$id', {
          'name': existing.name,
          'specialtyIds': existing.specialtyIds,
          'areaIds': existing.areaIds,
          'status': 'pending',
          'rejectionReason': null,
        }),
      ]);
    }
    notifyListeners();
    return true;
  }

  // --------------------------------------------------------------- ratings

  /// Average stars and count of a craftsman, from the ratings customers gave.
  ({double average, int count}) craftsmanRating(String craftsmanId) {
    final list = ratings
        .where((r) => r.fromRole == Role.user && r.toId == craftsmanId)
        .toList();
    if (list.isEmpty) return (average: 0, count: 0);
    final sum = list.fold<int>(0, (s, r) => s + r.stars);
    return (average: sum / list.length, count: list.length);
  }

  /// The rating the given side wrote for a job, if any.
  Rating? ratingBy(String requestId, Role fromRole) => ratings
      .where((r) => r.requestId == requestId && r.fromRole == fromRole)
      .firstOrNull;

  /// After a finished job each side rates the other once: the customer rates
  /// the craftsman, the craftsman rates the customer. Returns false when the
  /// rating is not allowed (job not done, bad stars, already rated).
  bool rate(String requestId, int stars, String comment) {
    final r = role;
    if (r != Role.user && r != Role.craftsman) return false;
    if (stars < 1 || stars > 5) return false;
    final req = request(requestId);
    if (req.status != RequestStatus.done || req.acceptedOfferId == null) {
      return false;
    }
    if (ratingBy(requestId, r!) != null) return false;
    final accepted = offer(req.acceptedOfferId!);
    final rating = Rating(
      id: cloud ? '${requestId}_${r.name}' : _id('g'),
      requestId: requestId,
      fromUid: uid ?? '',
      fromRole: r,
      toId: r == Role.user ? accepted.craftsmanId : req.userId,
      stars: stars,
      comment: comment.trim(),
      createdAt: _now,
    );
    ratings.add(rating);
    _write([WriteOp.set('ratings/${rating.id}', ratingToMap(rating))]);
    notifyListeners();
    return true;
  }

  // ----------------------------------------------------------------- admin

  void setCraftsmanStatus(String id, CraftsmanStatus status) {
    final c = craftsman(id);
    c.status = status;
    if (status == CraftsmanStatus.approved) c.rejectionReason = null;
    _write([
      WriteOp.set('craftsmen/$id', {
        'status': status.name,
        if (status == CraftsmanStatus.approved) 'rejectionReason': null,
      }),
    ]);
    notifyListeners();
  }

  /// Admin rejects a registration. A reason is required; the craftsman sees it
  /// and can resubmit.
  bool rejectCraftsman(String id, String reason) {
    final text = reason.trim();
    if (text.isEmpty) return false;
    final c = craftsman(id);
    c.status = CraftsmanStatus.rejected;
    c.rejectionReason = text;
    _write([
      WriteOp.set('craftsmen/$id', {
        'status': 'rejected',
        'rejectionReason': text,
      }),
    ]);
    notifyListeners();
    return true;
  }

  void addSpecialty(String name) {
    final sp = Specialty(_id('s'), name);
    specialties.add(sp);
    _saveLists();
    notifyListeners();
  }

  void removeSpecialty(String id) {
    specialties.removeWhere((s) => s.id == id);
    _saveLists();
    notifyListeners();
  }

  void addArea(String name) {
    final ar = Area(_id('a'), name);
    areas.add(ar);
    _saveLists();
    notifyListeners();
  }

  void removeArea(String id) {
    areas.removeWhere((a) => a.id == id);
    _saveLists();
    notifyListeners();
  }

  /// Returns false when the value is outside 0..100.
  bool setCommission(double percent) {
    if (percent.isNaN || percent < 0 || percent > 100) return false;
    commissionPercent = percent;
    _write([
      WriteOp.set('config/app', {'commissionPercent': percent}),
    ]);
    notifyListeners();
    return true;
  }

  void resolveComplaint(String id) {
    complaints.firstWhere((c) => c.id == id).status = ComplaintStatus.resolved;
    _write([
      WriteOp.set('complaints/$id', {'status': 'resolved'}),
    ]);
    notifyListeners();
  }

  /// Admin records that a craftsman paid dues (cash handed to the platform).
  void settleDues(String craftsmanId, double amount) {
    final c = craftsman(craftsmanId);
    final paid = amount > c.dues ? c.dues : amount;
    if (paid <= 0) return;
    c.dues = round2(c.dues - paid);
    ledger.add(
      LedgerEntry(
        id: _id('l'),
        craftsmanId: c.id,
        requestId: null,
        type: LedgerType.dueSettled,
        amount: paid,
        createdAt: _now,
      ),
    );
    _write([
      WriteOp.set('craftsmen/${c.id}', const {}, increments: {'dues': -paid}),
      WriteOp.set('ledger/${ledger.last.id}', ledgerToMap(ledger.last)),
    ]);
    notifyListeners();
  }
}

/// Gives every screen access to [AppState] and rebuilds it on change.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope missing above this widget');
    return scope!.notifier!;
  }
}
