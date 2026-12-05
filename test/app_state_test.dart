import 'package:flutter_test/flutter_test.dart';
import 'package:san3a/data/app_state.dart';
import 'package:san3a/data/models.dart';

void main() {
  late AppState s;
  setUp(() => s = AppState(now: DateTime(2026, 12, 5, 12)));

  test('commission starts at 0%', () {
    expect(s.commissionPercent, 0);
  });

  test('commission rejects values outside 0..100', () {
    expect(s.setCommission(-1), isFalse);
    expect(s.setCommission(101), isFalse);
    expect(s.commissionPercent, 0);
    expect(s.setCommission(12.5), isTrue);
    expect(s.commissionPercent, 12.5);
  });

  test('picking an offer closes the others and starts the job', () {
    // r1 has offers o1 (c2) and o2 (c1).
    s.acceptOffer('o1');
    expect(s.offer('o1').status, OfferStatus.accepted);
    expect(s.offer('o2').status, OfferStatus.rejected);
    expect(s.request('r1').status, RequestStatus.inProgress);
    expect(s.request('r1').acceptedOfferId, 'o1');
  });

  test('cash job at 0% records no due', () {
    s.acceptOffer('o2'); // c1 at 120
    s.completeJob('r1', PaymentMethod.cash);
    expect(s.craftsman('c1').dues, 0);
    expect(s.request('r1').status, RequestStatus.done);
    expect(s.craftsman('c1').jobsDone, 13);
  });

  test('cash job records the commission as a due', () {
    s.setCommission(10);
    s.acceptOffer('o2'); // c1 at 120
    s.completeJob('r1', PaymentMethod.cash);
    expect(s.craftsman('c1').dues, 12);
    expect(s.myLedger.single.amount, 12);
  });

  test('online job clears dues first, then takes the commission', () {
    s.setCommission(10);
    s.craftsman('c1').dues = 50;
    s.acceptOffer('o2'); // 120
    s.completeJob('r1', PaymentMethod.online);
    expect(s.craftsman('c1').dues, 0);
    final types = s.myLedger.map((e) => e.type).toSet();
    expect(types, {LedgerType.dueSettled, LedgerType.onlineCommission});
  });

  test('admin can settle dues', () {
    s.craftsman('c1').dues = 40;
    s.settleDues('c1', 40);
    expect(s.craftsman('c1').dues, 0);
  });

  test('craftsman sees only matching open requests', () {
    // c1: plumbing + electrical in a1, a2, a3.
    final ids = s.incomingRequests().map((r) => r.id).toSet();
    // r4 (plumbing, a1) and r5 (electrical, a2) match.
    expect(ids, containsAll(['r4', 'r5']));
    // r6 is carpentry, r7 is area a5: neither matches.
    expect(ids.contains('r6'), isFalse);
    expect(ids.contains('r7'), isFalse);
    // The user's own r1 (plumbing, a3, open) is also visible to c1.
    expect(s.incomingRequests(specialtyId: 's2').map((r) => r.id), ['r5']);
  });

  test('posting a request makes it the first of my requests', () {
    final r = s.postRequest(
        specialtyId: 's3', areaId: 'a1', description: 'باب مكسور', photoCount: 1);
    expect(s.myRequests.first.id, r.id);
    expect(r.status, RequestStatus.open);
  });
}
