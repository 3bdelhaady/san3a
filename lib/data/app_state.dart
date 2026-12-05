import 'package:material_ui/material_ui.dart';

import 'ledger.dart';
import 'mock_data.dart';
import 'models.dart';

/// In-memory store for the whole app (mock data only, nothing is persisted).
/// This is the single seam to replace with Firebase repositories later; the
/// screens only talk to the public methods here.
class AppState extends ChangeNotifier {
  AppState({DateTime? now}) : _fixedNow = now {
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

  /// A request that nobody picked expires after this long.
  static const requestLifetime = Duration(days: 7);

  DateTime? _fixedNow;
  DateTime get _now => _fixedNow ?? DateTime.now();

  /// Tests move the clock with this.
  set debugNow(DateTime v) => _fixedNow = v;

  // Identity of the signed-in mock customer.
  static const mockUserId = 'u1';
  static const mockUserName = 'طالب جامعة قنا';

  Role? role;
  String? phone;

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

  /// Commission percentage, controlled by the admin. Starts at 0%.
  double commissionPercent = 0;

  int _seq = 1000;
  String _id(String p) => '$p${_seq++}';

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

  void signIn(Role r, String phoneNumber) {
    role = r;
    phone = phoneNumber;
    currentCraftsmanId = r == Role.craftsman
        ? craftsmen.where((c) => c.phone == phoneNumber).firstOrNull?.id
        : null;
    notifyListeners();
  }

  void signOut() {
    role = null;
    phone = null;
    currentCraftsmanId = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------- lookups

  String specialtyName(String id) =>
      specialties.where((s) => s.id == id).firstOrNull?.name ?? '-';

  String areaName(String id) =>
      areas.where((a) => a.id == id).firstOrNull?.name ?? '-';

  Craftsman craftsman(String id) => craftsmen.firstWhere((c) => c.id == id);

  Craftsman? get currentCraftsman =>
      currentCraftsmanId == null ? null : craftsman(currentCraftsmanId!);

  /// The signed-in craftsman. Only valid after registration.
  Craftsman get me => currentCraftsman!;

  String get _craftsmanId => currentCraftsmanId!;

  ServiceRequest request(String id) => requests.firstWhere((r) => r.id == id);

  Offer offer(String id) => offers.firstWhere((o) => o.id == id);

  /// Offers on a request, cheapest first. Withdrawn offers are left out.
  List<Offer> offersFor(String requestId) => offers
      .where((o) =>
          o.requestId == requestId && o.status != OfferStatus.withdrawn)
      .toList()
    ..sort((a, b) => a.price.compareTo(b.price));

  /// The signed-in craftsman's live offer on a request (not withdrawn).
  Offer? myOfferOn(String requestId) => offers
      .where((o) =>
          o.requestId == requestId &&
          o.craftsmanId == currentCraftsmanId &&
          o.status != OfferStatus.withdrawn)
      .firstOrNull;

  // ------------------------------------------------------------ user flow

  List<ServiceRequest> get myRequests {
    final list = requests.where((r) => r.userId == mockUserId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  ServiceRequest postRequest({
    required String specialtyId,
    required String areaId,
    required String description,
    required int photoCount,
  }) {
    final r = ServiceRequest(
      id: _id('r'),
      userId: mockUserId,
      userName: mockUserName,
      specialtyId: specialtyId,
      areaId: areaId,
      description: description,
      photoCount: photoCount,
      createdAt: _now,
    );
    requests.add(r);
    notifyListeners();
    return r;
  }

  void cancelRequest(String requestId) {
    request(requestId).status = RequestStatus.cancelled;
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
    notifyListeners();
  }

  /// The user picks one offer. The other offers on the request are closed.
  void acceptOffer(String offerId) {
    final chosen = offer(offerId);
    final req = request(chosen.requestId);
    if (req.status != RequestStatus.open) return;
    if (chosen.status != OfferStatus.pending) return;
    for (final o in offers.where(
        (o) => o.requestId == req.id && o.status != OfferStatus.withdrawn)) {
      o.status = o.id == offerId ? OfferStatus.accepted : OfferStatus.rejected;
    }
    req.acceptedOfferId = offerId;
    req.status = RequestStatus.inProgress;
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

    if (method == PaymentMethod.cash) {
      final due = commissionFor(price, commissionPercent);
      if (due > 0) {
        c.dues = round2(c.dues + due);
        ledger.add(LedgerEntry(
          id: _id('l'),
          craftsmanId: c.id,
          requestId: req.id,
          type: LedgerType.commissionDue,
          amount: due,
          createdAt: _now,
        ));
      }
    } else {
      final split = splitOnlinePayment(
        price: price,
        ratePercent: commissionPercent,
        outstandingDues: c.dues,
      );
      if (split.duesCleared > 0) {
        ledger.add(LedgerEntry(
          id: _id('l'),
          craftsmanId: c.id,
          requestId: req.id,
          type: LedgerType.dueSettled,
          amount: split.duesCleared,
          createdAt: _now,
        ));
      }
      if (split.commissionTaken > 0) {
        ledger.add(LedgerEntry(
          id: _id('l'),
          craftsmanId: c.id,
          requestId: req.id,
          type: LedgerType.onlineCommission,
          amount: split.commissionTaken,
          createdAt: _now,
        ));
      }
      if (split.commissionLeftAsDue > 0) {
        ledger.add(LedgerEntry(
          id: _id('l'),
          craftsmanId: c.id,
          requestId: req.id,
          type: LedgerType.commissionDue,
          amount: split.commissionLeftAsDue,
          createdAt: _now,
        ));
      }
      c.dues = round2(c.dues - split.duesCleared + split.commissionLeftAsDue);
    }

    req.paymentMethod = method;
    req.status = RequestStatus.done;
    c.jobsDone += 1;
    notifyListeners();
  }

  void fileComplaint(String requestId, String text) {
    final req = request(requestId);
    final accepted =
        req.acceptedOfferId == null ? null : offer(req.acceptedOfferId!);
    complaints.add(Complaint(
      id: _id('k'),
      requestId: requestId,
      fromName: req.userName,
      aboutName: accepted == null ? '-' : craftsman(accepted.craftsmanId).name,
      text: text,
      createdAt: _now,
    ));
    notifyListeners();
  }

  // ------------------------------------------------------- craftsman flow

  /// Open requests that match the craftsman's specialties and areas.
  List<ServiceRequest> incomingRequests(
      {String? specialtyId, String? areaId}) {
    final c = me;
    final list = requests.where((r) {
      if (r.status != RequestStatus.open) return false;
      if (!c.specialtyIds.contains(r.specialtyId)) return false;
      if (!c.areaIds.contains(r.areaId)) return false;
      if (specialtyId != null && r.specialtyId != specialtyId) return false;
      if (areaId != null && r.areaId != areaId) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Offer sendOffer({
    required String requestId,
    required double price,
    required String note,
  }) {
    final o = Offer(
      id: _id('o'),
      requestId: requestId,
      craftsmanId: _craftsmanId,
      price: price,
      note: note,
      createdAt: _now,
    );
    offers.add(o);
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
    notifyListeners();
    return true;
  }

  List<Offer> get myOffers => offers
      .where((o) =>
          o.craftsmanId == _craftsmanId && o.status != OfferStatus.withdrawn)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<LedgerEntry> get myLedger => ledger
      .where((l) => l.craftsmanId == _craftsmanId)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  // ------------------------------------------------------------------ chat

  List<ChatMessage> thread(String offerId) =>
      messages.where((m) => m.offerId == offerId).toList()
        ..sort((a, b) => a.sentAt.compareTo(b.sentAt));

  void sendMessage(String offerId, String text) {
    final r = role;
    if (r == null || r == Role.admin) return;
    messages.add(ChatMessage(
      offerId: offerId,
      fromRole: r,
      text: text,
      sentAt: _now,
    ));
    notifyListeners();
  }

  /// Offers that have at least one message and belong to the signed-in role.
  List<Offer> get myThreads {
    final ids = messages.map((m) => m.offerId).toSet();
    final list = offers.where((o) {
      if (!ids.contains(o.id)) return false;
      if (role == Role.craftsman) return o.craftsmanId == _craftsmanId;
      return request(o.requestId).userId == mockUserId;
    }).toList();
    list.sort((a, b) =>
        thread(b.id).last.sentAt.compareTo(thread(a.id).last.sentAt));
    return list;
  }

  // ------------------------------------------------- craftsman registration

  /// Creates the craftsman account of the signed-in phone, or updates it when
  /// a rejected craftsman resubmits. Either way the account goes to
  /// [CraftsmanStatus.pending] and the old rejection reason is cleared.
  /// Returns false when the data is incomplete or the account cannot resubmit.
  bool submitRegistration({
    required String name,
    required List<String> specialtyIds,
    required List<String> areaIds,
    required bool idPhoto,
    required bool personalPhoto,
  }) {
    if (role != Role.craftsman || phone == null) return false;
    if (name.trim().length < 3 ||
        specialtyIds.isEmpty ||
        areaIds.isEmpty ||
        !idPhoto ||
        !personalPhoto) {
      return false;
    }
    final existing = currentCraftsman;
    if (existing != null && existing.status != CraftsmanStatus.rejected) {
      return false;
    }
    if (existing == null) {
      final c = Craftsman(
        id: _id('c'),
        name: name.trim(),
        phone: phone!,
        specialtyIds: List.of(specialtyIds),
        areaIds: List.of(areaIds),
        status: CraftsmanStatus.pending,
        idPhotoUploaded: idPhoto,
        personalPhotoUploaded: personalPhoto,
      );
      craftsmen.add(c);
      currentCraftsmanId = c.id;
    } else {
      existing
        ..name = name.trim()
        ..specialtyIds = List.of(specialtyIds)
        ..areaIds = List.of(areaIds)
        ..idPhotoUploaded = idPhoto
        ..personalPhotoUploaded = personalPhoto
        ..status = CraftsmanStatus.pending
        ..rejectionReason = null;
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
    ratings.add(Rating(
      id: _id('g'),
      requestId: requestId,
      fromRole: r,
      toId: r == Role.user ? accepted.craftsmanId : req.userId,
      stars: stars,
      comment: comment.trim(),
      createdAt: _now,
    ));
    notifyListeners();
    return true;
  }

  // ----------------------------------------------------------------- admin

  void setCraftsmanStatus(String id, CraftsmanStatus status) {
    final c = craftsman(id);
    c.status = status;
    if (status == CraftsmanStatus.approved) c.rejectionReason = null;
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
    notifyListeners();
    return true;
  }

  void addSpecialty(String name) {
    specialties.add(Specialty(_id('s'), name));
    notifyListeners();
  }

  void removeSpecialty(String id) {
    specialties.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  void addArea(String name) {
    areas.add(Area(_id('a'), name));
    notifyListeners();
  }

  void removeArea(String id) {
    areas.removeWhere((a) => a.id == id);
    notifyListeners();
  }

  /// Returns false when the value is outside 0..100.
  bool setCommission(double percent) {
    if (percent.isNaN || percent < 0 || percent > 100) return false;
    commissionPercent = percent;
    notifyListeners();
    return true;
  }

  void resolveComplaint(String id) {
    complaints.firstWhere((c) => c.id == id).status = ComplaintStatus.resolved;
    notifyListeners();
  }

  /// Admin records that a craftsman paid dues (cash handed to the platform).
  void settleDues(String craftsmanId, double amount) {
    final c = craftsman(craftsmanId);
    final paid = amount > c.dues ? c.dues : amount;
    if (paid <= 0) return;
    c.dues = round2(c.dues - paid);
    ledger.add(LedgerEntry(
      id: _id('l'),
      craftsmanId: c.id,
      requestId: null,
      type: LedgerType.dueSettled,
      amount: paid,
      createdAt: _now,
    ));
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
