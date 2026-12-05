/// Plain data classes for the mock data layer. When Firebase is added these
/// get `fromMap` / `toMap` and the in-memory store is replaced by repositories.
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
    this.idPhotoUploaded = true,
    this.personalPhotoUploaded = true,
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

  /// Registration photos. Mock flags until Firebase Storage is added.
  bool idPhotoUploaded;
  bool personalPhotoUploaded;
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
  });

  final String id;
  final String requestId;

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
    required this.photoCount,
    required this.createdAt,
    this.status = RequestStatus.open,
    this.acceptedOfferId,
    this.paymentMethod,
    DateTime? openedAt,
  }) : openedAt = openedAt ?? createdAt;

  final String id;
  final String userId;
  final String userName;
  final String specialtyId;
  final String areaId;
  final String description;
  final int photoCount;
  final DateTime createdAt;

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
  });

  final String id;
  final String requestId;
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
  });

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
  });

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
