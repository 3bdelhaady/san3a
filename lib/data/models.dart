/// Plain data classes for the mock data layer. When Firebase is added these
/// get `fromMap` / `toMap` and the in-memory store is replaced by repositories.
library;

enum Role { user, craftsman, admin }

enum RequestStatus { open, inProgress, done, cancelled }

enum OfferStatus { pending, accepted, rejected }

enum CraftsmanStatus { pending, approved, suspended }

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
  });

  final String id;
  final String name;
  final String phone;
  final List<String> specialtyIds;
  final List<String> areaIds;
  CraftsmanStatus status;
  int jobsDone;

  /// Outstanding commission the craftsman owes the platform (cash jobs).
  double dues;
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
  });

  final String id;
  final String userId;
  final String userName;
  final String specialtyId;
  final String areaId;
  final String description;
  final int photoCount;
  final DateTime createdAt;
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
