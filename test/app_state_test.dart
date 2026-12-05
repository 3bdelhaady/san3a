import 'package:flutter_test/flutter_test.dart';
import 'package:san3a/data/app_state.dart';
import 'package:san3a/data/models.dart';

void main() {
  late AppState s;
  final start = DateTime(2026, 12, 5, 12);
  setUp(() {
    s = AppState(now: start);
    s.signIn(Role.craftsman, '01000000001'); // mock craftsman c1
  });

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

  group('registration', () {
    test('a new phone has no craftsman account until it registers', () {
      s.signIn(Role.craftsman, '01199999999');
      expect(s.currentCraftsman, isNull);
      final ok = s.submitRegistration(
          name: 'سامي محمود',
          specialtyIds: ['s3'],
          areaIds: ['a1'],
          idPhoto: true,
          personalPhoto: true);
      expect(ok, isTrue);
      expect(s.currentCraftsman!.status, CraftsmanStatus.pending);
    });

    test('incomplete registration is refused', () {
      s.signIn(Role.craftsman, '01199999999');
      bool go({String name = 'سامي محمود', bool id = true, bool me = true,
              List<String> sp = const ['s3'], List<String> ar = const ['a1']}) =>
          s.submitRegistration(
              name: name,
              specialtyIds: sp,
              areaIds: ar,
              idPhoto: id,
              personalPhoto: me);
      expect(go(name: 'ab'), isFalse);
      expect(go(id: false), isFalse);
      expect(go(me: false), isFalse);
      expect(go(sp: []), isFalse);
      expect(go(ar: []), isFalse);
      expect(s.currentCraftsman, isNull);
    });

    test('only a rejected craftsman can resubmit', () {
      // c1 is approved: refused.
      expect(
          s.submitRegistration(
              name: 'أحمد علي',
              specialtyIds: ['s1'],
              areaIds: ['a1'],
              idPhoto: true,
              personalPhoto: true),
          isFalse);
      s.signIn(Role.craftsman, '01000000005'); // c5 rejected
      expect(s.currentCraftsman!.status, CraftsmanStatus.rejected);
      expect(
          s.submitRegistration(
              name: 'إبراهيم فتحي',
              specialtyIds: ['s4'],
              areaIds: ['a3'],
              idPhoto: true,
              personalPhoto: true),
          isTrue);
      expect(s.craftsman('c5').status, CraftsmanStatus.pending);
      expect(s.craftsman('c5').rejectionReason, isNull);
    });

    test('rejecting needs a reason', () {
      expect(s.rejectCraftsman('c4', '  '), isFalse);
      expect(s.craftsman('c4').status, CraftsmanStatus.pending);
      expect(s.rejectCraftsman('c4', 'صورة ناقصة'), isTrue);
      expect(s.craftsman('c4').rejectionReason, 'صورة ناقصة');
    });

    test('approving clears the old reason', () {
      s.setCraftsmanStatus('c5', CraftsmanStatus.approved);
      expect(s.craftsman('c5').rejectionReason, isNull);
    });
  });

  group('ratings', () {
    test('average and count come from customer ratings', () {
      final r = s.craftsmanRating('c2'); // 5, 5, 4
      expect(r.count, 3);
      expect(r.average, closeTo(4.667, 0.001));
      expect(s.craftsmanRating('c4').count, 0);
    });

    test('rating needs a finished job, 1 to 5 stars, once per side', () {
      s.signIn(Role.user, '01012345678');
      expect(s.rate('r1', 5, ''), isFalse); // open, not done
      expect(s.rate('r3', 0, ''), isFalse);
      expect(s.rate('r3', 6, ''), isFalse);
      expect(s.rate('r3', 5, ' ممتاز '), isTrue);
      expect(s.ratingBy('r3', Role.user)!.comment, 'ممتاز');
      expect(s.rate('r3', 1, ''), isFalse); // already rated
      expect(s.craftsmanRating('c3').count, 2);
    });

    test('the craftsman rates the customer, not himself', () {
      s.acceptOffer('o2');
      s.completeJob('r1', PaymentMethod.cash);
      expect(s.rate('r1', 4, ''), isTrue);
      final g = s.ratingBy('r1', Role.craftsman)!;
      expect(g.toId, AppState.mockUserId);
      // It does not change any craftsman average.
      expect(s.craftsmanRating('c1').count, 2);
    });
  });

  group('offers', () {
    test('a pending offer can be withdrawn and leaves the list', () {
      expect(s.withdrawOffer('o2'), isTrue);
      expect(s.offer('o2').status, OfferStatus.withdrawn);
      expect(s.offersFor('r1').map((o) => o.id), ['o1']);
      expect(s.myOfferOn('r1'), isNull);
    });

    test('another craftsman cannot withdraw it', () {
      expect(s.withdrawOffer('o1'), isFalse); // o1 belongs to c2
      expect(s.offer('o1').status, OfferStatus.pending);
    });

    test('no withdrawing after selection', () {
      s.acceptOffer('o2');
      expect(s.withdrawOffer('o2'), isFalse);
    });

    test('a withdrawn offer cannot be picked and stays withdrawn', () {
      s.withdrawOffer('o2');
      s.acceptOffer('o2');
      expect(s.request('r1').status, RequestStatus.open);
      s.acceptOffer('o1');
      expect(s.offer('o2').status, OfferStatus.withdrawn);
    });

    test('a new offer is possible after withdrawing', () {
      s.withdrawOffer('o2');
      final n = s.sendOffer(requestId: 'r1', price: 100, note: '');
      expect(s.myOfferOn('r1')!.id, n.id);
    });
  });

  group('expiry', () {
    test('seed request older than 7 days is already expired', () {
      expect(s.request('r8').status, RequestStatus.expired);
      expect(s.request('r1').status, RequestStatus.open);
    });

    test('an open request expires after 7 days, not before', () {
      s.debugNow = start.add(const Duration(days: 6, hours: 20));
      expect(s.request('r1').status, RequestStatus.open);
      s.debugNow = start.add(const Duration(days: 6, hours: 21, minutes: 1));
      // r1 was created 3 hours before start, so its 7 days are over now.
      expect(s.request('r1').status, RequestStatus.expired);
    });

    test('expired requests are hidden from craftsmen', () {
      s.debugNow = start.add(const Duration(days: 8));
      expect(s.incomingRequests(), isEmpty);
    });

    test('a picked request does not expire', () {
      s.acceptOffer('o2');
      s.debugNow = start.add(const Duration(days: 30));
      expect(s.request('r1').status, RequestStatus.inProgress);
    });

    test('reopening starts a new 7 days and keeps the offers', () {
      s.reopenRequest('r8');
      expect(s.request('r8').status, RequestStatus.open);
      expect(s.daysLeft(s.request('r8')), 7);
      s.debugNow = start.add(const Duration(days: 6));
      expect(s.request('r8').status, RequestStatus.open);
      s.debugNow = start.add(const Duration(days: 7, minutes: 1));
      expect(s.request('r8').status, RequestStatus.expired);
    });

    test('reopen does nothing on a request that is not expired', () {
      s.reopenRequest('r1');
      expect(s.request('r1').status, RequestStatus.open);
    });
  });
}
