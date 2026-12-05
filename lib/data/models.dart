/// Plain data classes. `serialization.dart` converts them to and from the
/// maps stored in Firestore.
library;

enum Role { user, craftsman, admin }

enum RequestStatus { open, inProgress, done, cancelled, expired }

enum OfferStatus { pending, accepted, rejected, withdrawn }

enum CraftsmanStatus { pending, approved, rejected, suspended }

enum PaymentMethod { cash, online }

enum ComplaintStatus { open, resolved }

enum LedgerType {
  /// Cash job finished: commission is now owed by the craftsman.
  commissionDue,

  /// Dues taken from an online payment, or settled by the admin.
  dueSettled,

  /// Commission taken immediately from an online payment.
  onlineCommission,
}

class Specialty {
  const Specialty(this.id, this.name);
  final String id;
  final String name;
}

class Area {
  const Area(this.id, this.name);
  final String id;
  final String name;
}

class Craftsman {
  Craftsman({
    required this.id,
    required this.name,
    required this.phone,
    required this.specialtyIds,
    required this.areaIds,
    required this.status,
    this.jobsDone = 0,
    this.dues = 0,
    this.rejectionReason,
    this.documentUrls = const [],
  });

  final String id;
  String name;
  final String phone;
  List<String> specialtyIds;
  List<String> areaIds;
  CraftsmanStatus status;
  int jobsDone;

  /// Outstanding commission the craftsman owes the platform (cash jobs).
  double dues;

  /// Set by the admin when the registration is rejected.
  String? rejectionReason;

  /// Optional document links (for example an ID photo). Not used in version 1:
  /// the approval is on the name, phone, specialties and areas. Kept so the
  /// data can hold documents later without a migration.
  List<String> documentUrls;
}

/// A 1 to 5 star rating with an optional comment, given after a finished job.
class Rating {
  const Rating({
    required this.id,
    required this.requestId,
    required this.fromRole,
    required this.toId,
    required this.stars,
    required this.comment,
    required this.createdAt,
    this.fromUid = '',
  });

  final String id;
  final String requestId;

  /// Account id of the writer (empty in the local demo data).
  final String fromUid;

  /// Who wrote it: [Role.user] rates the craftsman, [Role.craftsman] rates the
  /// customer.
  final Role fromRole;

  /// Id of the rated craftsman or customer.
  final String toId;
  final int stars;
  final String comment;
  final DateTime createdAt;
}

class ServiceRequest {
  ServiceRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.specialtyId,
    required this.areaId,
    required this.description,
    required this.createdAt,
    this.status = RequestStatus.open,
    this.acceptedOfferId,
    this.paymentMethod,
    DateTime? openedAt,
    this.photoUrls = const [],
    List<String>? offerCraftsmanIds,
  }) : openedAt = openedAt ?? createdAt,
       offerCraftsmanIds = offerCraftsmanIds ?? [];

  final String id;
  final String userId;
  final String userName;
  final String specialtyId;
  final String areaId;
  final String description;

  /// Optional photo links. Not used in version 1 (requests are text only).
  final List<String> photoUrls;
  final DateTime createdAt;

  /// Craftsmen who sent an offer. Lets a craftsman keep reading the requests
  /// he offered on, whatever their status.
  final List<String> offerCraftsmanIds;

  /// When the request was last opened (posted or reopened). The 7-day expiry
  /// counts from here.
  DateTime openedAt;
  RequestStatus status;
  String? acceptedOfferId;
  PaymentMethod? paymentMethod;
}

class Offer {
  Offer({
    required this.id,
    required this.requestId,
    required this.craftsmanId,
    required this.price,
    required this.note,
    required this.createdAt,
    this.status = OfferStatus.pending,
    this.requestUserId = '',
  });

  final String id;
  final String requestId;

  /// The customer who owns the request (copied here for access rules).
  final String requestUserId;
  final String craftsmanId;
  final double price;
  final String note;
  final DateTime createdAt;
  OfferStatus status;
}

class ChatMessage {
  const ChatMessage({
    required this.offerId,
    required this.fromRole,
    required this.text,
    required this.sentAt,
    this.userId = '',
    this.craftsmanId = '',
  });

  /// The two accounts of the thread (copied here for access rules).
  final String userId;
  final String craftsmanId;

  /// A chat thread belongs to one offer (user and craftsman of that offer).
  final String offerId;
  final Role fromRole;
  final String text;
  final DateTime sentAt;
}

class Complaint {
  Complaint({
    required this.id,
    required this.requestId,
    required this.fromName,
    required this.aboutName,
    required this.text,
    required this.createdAt,
    this.status = ComplaintStatus.open,
    this.fromUserId = '',
  });

  final String fromUserId;

  final String id;
  final String requestId;
  final String fromName;
  final String aboutName;
  final String text;
  final DateTime createdAt;
  ComplaintStatus status;
}

class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.craftsmanId,
    required this.requestId,
    required this.type,
    required this.amount,
    required this.createdAt,
  });

  final String id;
  final String craftsmanId;
  final String? requestId;
  final LedgerType type;
  final double amount;
  final DateTime createdAt;
}
