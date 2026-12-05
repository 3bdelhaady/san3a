import 'package:material_ui/material_ui.dart';

import 'ledger.dart';
import 'mock_data.dart';
import 'models.dart';

/// In-memory store for the whole app (mock data only, nothing is persisted).
/// This is the single seam to replace with Firebase repositories later; the
/// screens only talk to the public methods here.
class AppState extends ChangeNotifier {
  AppState({DateTime? now}) : _clock = now {
    final seed = MockData.build(now ?? DateTime.now());
    specialties = seed.specialties;
    areas = seed.areas;
    craftsmen = seed.craftsmen;
    requests = seed.requests;
    offers = seed.offers;
    messages = seed.messages;
    complaints = seed.complaints;
    ledger = seed.ledger;
  }

  final DateTime? _clock;
  DateTime get _now => _clock ?? DateTime.now();

  // Identities of the signed-in mock accounts.
  static const mockUserId = 'u1';
  static const mockUserName = 'طالب جامعة قنا';
  static const mockCraftsmanId = 'c1';

  Role? role;
  String? phone;

  late List<Specialty> specialties;
  late List<Area> areas;
  late List<Craftsman> craftsmen;
  late List<ServiceRequest> requests;
  late List<Offer> offers;
  late List<ChatMessage> messages;
  late List<Complaint> complaints;
  late List<LedgerEntry> ledger;

  /// Commission percentage, controlled by the admin. Starts at 0%.
  double commissionPercent = 0;

  int _seq = 1000;
  String _id(String p) => '$p${_seq++}';

  // ---------------------------------------------------------------- session

  void signIn(Role r, String phoneNumber) {
    role = r;
    phone = phoneNumber;
    notifyListeners();
  }

  void signOut() {
    role = null;
    phone = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------- lookups

  String specialtyName(String id) =>
      specialties.where((s) => s.id == id).firstOrNull?.name ?? '-';

  String areaName(String id) =>
      areas.where((a) => a.id == id).firstOrNull?.name ?? '-';

  Craftsman craftsman(String id) => craftsmen.firstWhere((c) => c.id == id);

  Craftsman get me => craftsman(mockCraftsmanId);

  ServiceRequest request(String id) => requests.firstWhere((r) => r.id == id);

  Offer offer(String id) => offers.firstWhere((o) => o.id == id);

  List<Offer> offersFor(String requestId) =>
      offers.where((o) => o.requestId == requestId).toList()
        ..sort((a, b) => a.price.compareTo(b.price));

  Offer? myOfferOn(String requestId) => offers
      .where((o) => o.requestId == requestId && o.craftsmanId == mockCraftsmanId)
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

  /// The user picks one offer. The other offers on the request are closed.
  void acceptOffer(String offerId) {
    final chosen = offer(offerId);
    final req = request(chosen.requestId);
    if (req.status != RequestStatus.open) return;
    for (final o in offers.where((o) => o.requestId == req.id)) {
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
      craftsmanId: mockCraftsmanId,
      price: price,
      note: note,
      createdAt: _now,
    );
    offers.add(o);
    notifyListeners();
    return o;
  }

  List<Offer> get myOffers => offers
      .where((o) => o.craftsmanId == mockCraftsmanId)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<LedgerEntry> get myLedger => ledger
      .where((l) => l.craftsmanId == mockCraftsmanId)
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
      if (role == Role.craftsman) return o.craftsmanId == mockCraftsmanId;
      return request(o.requestId).userId == mockUserId;
    }).toList();
    list.sort((a, b) =>
        thread(b.id).last.sentAt.compareTo(thread(a.id).last.sentAt));
    return list;
  }

  // ----------------------------------------------------------------- admin

  void setCraftsmanStatus(String id, CraftsmanStatus status) {
    craftsman(id).status = status;
    notifyListeners();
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
