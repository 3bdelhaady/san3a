/// Conversion between the models and the maps stored in Firestore. Dates are
/// milliseconds since the epoch, enums are their names.
library;

import 'models.dart';

DateTime _date(Object? v) =>
    DateTime.fromMillisecondsSinceEpoch((v as num?)?.toInt() ?? 0);
int _ms(DateTime d) => d.millisecondsSinceEpoch;
List<String> _strings(Object? v) => [
  for (final x in (v as List?) ?? const []) x as String,
];
T _enum<T extends Enum>(List<T> values, Object? name, T fallback) =>
    values.where((e) => e.name == name).firstOrNull ?? fallback;

Map<String, dynamic> specialtyToMap(Specialty s) => {'name': s.name};
Specialty specialtyFromMap(Map<String, dynamic> m) =>
    Specialty(m['id'] as String, (m['name'] as String?) ?? '');

Map<String, dynamic> areaToMap(Area a) => {'name': a.name};
Area areaFromMap(Map<String, dynamic> m) =>
    Area(m['id'] as String, (m['name'] as String?) ?? '');

/// A new craftsman account (status pending, nothing owed).
Map<String, dynamic> craftsmanToMap(Craftsman c) => {
  'name': c.name,
  'phone': c.phone,
  'specialtyIds': c.specialtyIds,
  'areaIds': c.areaIds,
  'status': c.status.name,
  'jobsDone': c.jobsDone,
  'dues': c.dues,
  'rejectionReason': c.rejectionReason,
  'documentUrls': c.documentUrls,
};

Craftsman craftsmanFromMap(Map<String, dynamic> m) {
  return Craftsman(
    id: m['id'] as String,
    name: (m['name'] as String?) ?? '',
    phone: (m['phone'] as String?) ?? '',
    specialtyIds: _strings(m['specialtyIds']),
    areaIds: _strings(m['areaIds']),
    status: _enum(CraftsmanStatus.values, m['status'], CraftsmanStatus.pending),
    jobsDone: (m['jobsDone'] as num?)?.toInt() ?? 0,
    dues: (m['dues'] as num?)?.toDouble() ?? 0,
    rejectionReason: m['rejectionReason'] as String?,
    documentUrls: _strings(m['documentUrls']),
  );
}

Map<String, dynamic> requestToMap(ServiceRequest r) => {
  'userId': r.userId,
  'userName': r.userName,
  'specialtyId': r.specialtyId,
  'areaId': r.areaId,
  'description': r.description,
  'photoUrls': r.photoUrls,
  'createdAt': _ms(r.createdAt),
  'openedAt': _ms(r.openedAt),
  'status': r.status.name,
  'acceptedOfferId': r.acceptedOfferId,
  'paymentMethod': r.paymentMethod?.name,
  'offerCraftsmanIds': r.offerCraftsmanIds,
};

ServiceRequest requestFromMap(Map<String, dynamic> m) => ServiceRequest(
  id: m['id'] as String,
  userId: (m['userId'] as String?) ?? '',
  userName: (m['userName'] as String?) ?? '',
  specialtyId: (m['specialtyId'] as String?) ?? '',
  areaId: (m['areaId'] as String?) ?? '',
  description: (m['description'] as String?) ?? '',
  photoUrls: _strings(m['photoUrls']),
  createdAt: _date(m['createdAt']),
  openedAt: _date(m['openedAt']),
  status: _enum(RequestStatus.values, m['status'], RequestStatus.open),
  acceptedOfferId: m['acceptedOfferId'] as String?,
  paymentMethod: m['paymentMethod'] == null
      ? null
      : _enum(PaymentMethod.values, m['paymentMethod'], PaymentMethod.cash),
  offerCraftsmanIds: _strings(m['offerCraftsmanIds']),
);

Map<String, dynamic> offerToMap(Offer o) => {
  'requestId': o.requestId,
  'requestUserId': o.requestUserId,
  'craftsmanId': o.craftsmanId,
  'price': o.price,
  'note': o.note,
  'createdAt': _ms(o.createdAt),
  'status': o.status.name,
};

Offer offerFromMap(Map<String, dynamic> m) => Offer(
  id: m['id'] as String,
  requestId: (m['requestId'] as String?) ?? '',
  requestUserId: (m['requestUserId'] as String?) ?? '',
  craftsmanId: (m['craftsmanId'] as String?) ?? '',
  price: (m['price'] as num?)?.toDouble() ?? 0,
  note: (m['note'] as String?) ?? '',
  createdAt: _date(m['createdAt']),
  status: _enum(OfferStatus.values, m['status'], OfferStatus.pending),
);

Map<String, dynamic> messageToMap(ChatMessage c, String fromUid) => {
  'offerId': c.offerId,
  'userId': c.userId,
  'craftsmanId': c.craftsmanId,
  'fromUid': fromUid,
  'fromRole': c.fromRole.name,
  'text': c.text,
  'sentAt': _ms(c.sentAt),
};

ChatMessage messageFromMap(Map<String, dynamic> m) => ChatMessage(
  offerId: (m['offerId'] as String?) ?? '',
  userId: (m['userId'] as String?) ?? '',
  craftsmanId: (m['craftsmanId'] as String?) ?? '',
  fromRole: _enum(Role.values, m['fromRole'], Role.user),
  text: (m['text'] as String?) ?? '',
  sentAt: _date(m['sentAt']),
);

Map<String, dynamic> complaintToMap(Complaint c) => {
  'requestId': c.requestId,
  'fromUserId': c.fromUserId,
  'fromName': c.fromName,
  'aboutName': c.aboutName,
  'text': c.text,
  'createdAt': _ms(c.createdAt),
  'status': c.status.name,
};

Complaint complaintFromMap(Map<String, dynamic> m) => Complaint(
  id: m['id'] as String,
  requestId: (m['requestId'] as String?) ?? '',
  fromUserId: (m['fromUserId'] as String?) ?? '',
  fromName: (m['fromName'] as String?) ?? '',
  aboutName: (m['aboutName'] as String?) ?? '',
  text: (m['text'] as String?) ?? '',
  createdAt: _date(m['createdAt']),
  status: _enum(ComplaintStatus.values, m['status'], ComplaintStatus.open),
);

Map<String, dynamic> ledgerToMap(LedgerEntry l) => {
  'craftsmanId': l.craftsmanId,
  'requestId': l.requestId,
  'type': l.type.name,
  'amount': l.amount,
  'createdAt': _ms(l.createdAt),
};

LedgerEntry ledgerFromMap(Map<String, dynamic> m) => LedgerEntry(
  id: m['id'] as String,
  craftsmanId: (m['craftsmanId'] as String?) ?? '',
  requestId: m['requestId'] as String?,
  type: _enum(LedgerType.values, m['type'], LedgerType.commissionDue),
  amount: (m['amount'] as num?)?.toDouble() ?? 0,
  createdAt: _date(m['createdAt']),
);

Map<String, dynamic> ratingToMap(Rating r) => {
  'requestId': r.requestId,
  'fromRole': r.fromRole.name,
  'fromUid': r.fromUid,
  'toId': r.toId,
  'stars': r.stars,
  'comment': r.comment,
  'createdAt': _ms(r.createdAt),
};

Rating ratingFromMap(Map<String, dynamic> m) => Rating(
  id: m['id'] as String,
  requestId: (m['requestId'] as String?) ?? '',
  fromRole: _enum(Role.values, m['fromRole'], Role.user),
  fromUid: (m['fromUid'] as String?) ?? '',
  toId: (m['toId'] as String?) ?? '',
  stars: (m['stars'] as num?)?.toInt() ?? 1,
  comment: (m['comment'] as String?) ?? '',
  createdAt: _date(m['createdAt']),
);
