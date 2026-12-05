import 'package:flutter_test/flutter_test.dart';
import 'package:san3a/data/app_state.dart';
import 'package:san3a/data/backend.dart';
import 'package:san3a/data/models.dart';
import 'package:san3a/data/serialization.dart';

/// The cloud layer against [InMemoryBackend]: several [AppState]s on one
/// shared database act like several phones.
void main() {
  late InMemoryBackend db;

  setUp(() {
    db = InMemoryBackend();
  });

  // Accounts are email + password; the phone is a typed profile field.
  Future<AppState> phoneApp(String phone, Role pick) async {
    final s = AppState(backend: db.session());
    await pumpEventQueue();
    expect(
      await s.signUp(
        pick,
        email: '$phone@test.com',
        password: 'secret1',
        phone: phone,
      ),
      isNull,
    );
    await pumpEventQueue();
    return s;
  }

  Future<AppState> adminApp() async {
    final s = AppState(backend: db.session());
    await pumpEventQueue();
    await s.signUp(
      Role.user,
      email: 'admin@test.com',
      password: 'secret1',
      phone: '01000000009',
    );
    await pumpEventQueue();
    // What the console does: set the role of the record.
    db.seed('users/${db.uidOf('admin@test.com')}', {'role': 'admin'});
    await s.signOut();
    await pumpEventQueue();
    expect(await s.logIn('admin@test.com', 'secret1'), isNull);
    await pumpEventQueue();
    return s;
  }

  Future<AppState> approvedCraftsman(
    String phone, {
    List<String> sp = const ['s1'],
    List<String> ar = const ['a1'],
  }) async {
    final c = await phoneApp(phone, Role.craftsman);
    expect(
      c.submitRegistration(
        name: 'صنايعي تجريبي',
        specialtyIds: sp,
        areaIds: ar,
      ),
      isTrue,
    );
    await pumpEventQueue();
    return c;
  }

  test('serialization round trips every model', () {
    final r = ServiceRequest(
      id: 'r',
      userId: 'u',
      userName: 'n',
      specialtyId: 's1',
      areaId: 'a1',
      description: 'd',
      photoUrls: ['p.jpg'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(1000),
      status: RequestStatus.inProgress,
      acceptedOfferId: 'o',
      paymentMethod: PaymentMethod.online,
      offerCraftsmanIds: ['c'],
    );
    final back = requestFromMap({...requestToMap(r), 'id': 'r'});
    expect(back.status, RequestStatus.inProgress);
    expect(back.paymentMethod, PaymentMethod.online);
    expect(back.photoUrls, ['p.jpg']);
    expect(back.offerCraftsmanIds, ['c']);
    expect(back.openedAt, r.openedAt);

    final l = LedgerEntry(
      id: 'l',
      craftsmanId: 'c',
      requestId: null,
      type: LedgerType.onlineCommission,
      amount: 12.5,
      createdAt: DateTime.fromMillisecondsSinceEpoch(5),
    );
    final lb = ledgerFromMap({...ledgerToMap(l), 'id': 'l'});
    expect(lb.type, LedgerType.onlineCommission);
    expect(lb.amount, 12.5);
    expect(lb.requestId, isNull);
  });

  group('sign-in and roles', () {
    test('a wrong password is refused with a message', () async {
      await phoneApp('01012345678', Role.user);
      final s = AppState(backend: db.session());
      final problem = await s.logIn('01012345678@test.com', 'nope');
      expect(problem, isNotNull);
      expect(s.role, isNull);
    });

    test(
      'a first sign-in creates the user record with the chosen role',
      () async {
        final u = await phoneApp('01012345678', Role.user);
        expect(u.role, Role.user);
        expect(db.docs['users/${u.uid}']!['role'], 'user');
        final c = await phoneApp('01112345678', Role.craftsman);
        expect(c.role, Role.craftsman);
        expect(c.currentCraftsman, isNull); // must register
      },
    );

    test(
      'the role comes from the record, not from the button pressed',
      () async {
        final c = await phoneApp('01112345678', Role.craftsman);
        await c.signOut();
        await pumpEventQueue();
        expect(c.role, isNull);
        // Signs in through the customer button: still a craftsman.
        expect(await c.logIn('01112345678@test.com', 'secret1'), isNull);
        await pumpEventQueue();
        expect(c.role, Role.craftsman);
      },
    );

    test('nobody can become admin from the app', () async {
      final a = await phoneApp('01234567890', Role.admin);
      expect(a.role, Role.user);
      expect(db.docs['users/${a.uid}']!['role'], 'user');
    });

    test(
      'the first person to open the app seeds the lists, whatever the role',
      () async {
        final c = await phoneApp('01112345678', Role.craftsman);
        expect(c.specialties, isNotEmpty);
        expect(c.areas, isNotEmpty);
        expect(db.docs['config/app']!['commissionPercent'], 0);
        final before = (db.docs['config/app']!['specialties'] as List).length;
        // A second person does not write it again.
        final u = await phoneApp('01012345678', Role.user);
        expect(u.specialties.length, before);
      },
    );

    test('an admin record opens the admin and can edit the lists', () async {
      final a = await adminApp();
      expect(a.role, Role.admin);
      expect(a.specialties, isNotEmpty);
      a.removeSpecialty(a.specialties.first.id);
      a.addArea('منطقة جديدة');
      await pumpEventQueue();
      final count = a.specialties.length;
      await a.signOut();
      await pumpEventQueue();
      // Deleting a specialty is not undone by the next session.
      final u = await phoneApp('01012345678', Role.user);
      expect(u.specialties.length, count);
      expect(u.areas.map((x) => x.name), contains('منطقة جديدة'));
    });
  });

  group('registration and approval', () {
    test('registration is pending until the admin decides', () async {
      final c = await approvedCraftsman('01112345678');
      expect(c.currentCraftsman!.status, CraftsmanStatus.pending);
      expect(db.docs['craftsmen/${c.uid}']!['phone'], '01112345678');
    });

    test(
      'admin rejects with a reason, the craftsman sees it and resubmits',
      () async {
        final admin = await adminApp();
        final c = await approvedCraftsman('01112345678');
        await pumpEventQueue();
        expect(admin.craftsmen.map((x) => x.id), contains(c.uid));
        expect(admin.rejectCraftsman(c.uid!, '  '), isFalse);
        expect(admin.rejectCraftsman(c.uid!, 'الصورة مش واضحة'), isTrue);
        await pumpEventQueue();
        expect(c.currentCraftsman!.status, CraftsmanStatus.rejected);
        expect(c.currentCraftsman!.rejectionReason, 'الصورة مش واضحة');
        expect(
          c.submitRegistration(
            name: 'صنايعي تجريبي',
            specialtyIds: ['s1'],
            areaIds: ['a1'],
          ),
          isTrue,
        );
        await pumpEventQueue();
        expect(admin.craftsman(c.uid!).status, CraftsmanStatus.pending);
        expect(admin.craftsman(c.uid!).rejectionReason, isNull);
      },
    );
  });

  group('a job from request to payment', () {
    late AppState admin, user, plumber, painter;
    late ServiceRequest req;

    setUp(() async {
      admin = await adminApp();
      admin.setCommission(10);
      plumber = await approvedCraftsman('01100000001');
      painter = await approvedCraftsman('01100000002', sp: ['s4'], ar: ['a1']);
      admin.setCraftsmanStatus(plumber.uid!, CraftsmanStatus.approved);
      admin.setCraftsmanStatus(painter.uid!, CraftsmanStatus.approved);
      user = await phoneApp('01012345678', Role.user);
      req = user.postRequest(
        specialtyId: 's1',
        areaId: 'a1',
        description: 'تسريب في الحوض',
      );
      await pumpEventQueue();
    });

    test('only a matching craftsman sees the open request', () async {
      expect(plumber.incomingRequests().map((r) => r.id), contains(req.id));
      expect(painter.incomingRequests(), isEmpty);
    });

    test('offer, pick, cash job, dues and ratings', () async {
      final offer = plumber.sendOffer(
        requestId: req.id,
        price: 200,
        note: 'بكرة الصبح',
      );
      await pumpEventQueue();
      expect(user.offersFor(req.id), hasLength(1));
      expect(user.craftsmanRating(plumber.uid!).count, 0);

      user.acceptOffer(offer.id);
      await pumpEventQueue();
      expect(plumber.offer(offer.id).status, OfferStatus.accepted);
      expect(plumber.request(req.id).status, RequestStatus.inProgress);

      user.completeJob(req.id, PaymentMethod.cash);
      await pumpEventQueue();
      // 10% of 200 is owed by the craftsman; the ledger has the entry.
      expect(plumber.me.dues, 20);
      expect(plumber.me.jobsDone, 1);
      expect(plumber.myLedger.single.type, LedgerType.commissionDue);
      expect(admin.craftsman(plumber.uid!).dues, 20);
      expect(plumber.request(req.id).status, RequestStatus.done);

      expect(user.rate(req.id, 5, 'ممتاز'), isTrue);
      expect(user.rate(req.id, 4, ''), isFalse); // once per side
      expect(plumber.rate(req.id, 4, ''), isTrue);
      await pumpEventQueue();
      expect(plumber.craftsmanRating(plumber.uid!).average, 5);
      expect(plumber.ratingBy(req.id, Role.craftsman), isNotNull);
      expect(db.docs.keys, contains('ratings/${req.id}_user'));

      // Admin settles part of the dues.
      admin.settleDues(plumber.uid!, 15);
      await pumpEventQueue();
      expect(plumber.me.dues, 5);
    });

    test('withdrawing, cancelling and reopening are stored', () async {
      final offer = plumber.sendOffer(requestId: req.id, price: 100, note: '');
      await pumpEventQueue();
      expect(plumber.withdrawOffer(offer.id), isTrue);
      await pumpEventQueue();
      expect(user.offersFor(req.id), isEmpty);
      user.cancelRequest(req.id);
      await pumpEventQueue();
      expect(db.docs['requests/${req.id}']!['status'], 'cancelled');
      // The craftsman still reads the request he offered on.
      expect(plumber.request(req.id).status, RequestStatus.cancelled);
    });

    test('chat reaches only the two sides of the offer', () async {
      final offer = plumber.sendOffer(requestId: req.id, price: 100, note: '');
      await pumpEventQueue();
      user.sendMessage(offer.id, 'ممكن النهاردة؟');
      await pumpEventQueue();
      expect(plumber.thread(offer.id), hasLength(1));
      expect(painter.messages, isEmpty);
    });
  });

  group('sign-in failures are told apart', () {
    test('account not created shows the code', () async {
      db.failSignUp = BackendException(
        'تعذّر إنشاء الحساب.',
        code: 'auth/operation-not-allowed',
      );
      final s = AppState(backend: db);
      await pumpEventQueue();
      final m = await s.signUp(
        Role.user,
        email: 'a@b.com',
        password: 'secret1',
        phone: '01000000001',
      );
      expect(m, contains('تعذّر إنشاء'));
      expect(m, contains('auth/operation-not-allowed'));
    });

    test('refused password shows the code', () async {
      final s = AppState(backend: db);
      await pumpEventQueue();
      final m = await s.logIn('nobody@b.com', 'secret1');
      expect(m, contains('الباسورد'));
      expect(m, contains('auth/invalid-credential'));
    });

    test('user record failure is its own message', () async {
      final s = AppState(backend: db);
      await pumpEventQueue();
      db.failGetDoc = BackendException('', code: 'firestore/permission-denied');
      await s.signUp(
        Role.user,
        email: 'a@b.com',
        password: 'secret1',
        phone: '01000000001',
      );
      await pumpEventQueue();
      expect(s.notice, contains('تعذّر فتح حسابك'));
      expect(s.notice, contains('firestore/permission-denied'));
      expect(db.currentUid, isNull);
    });

    test('password reset sends the email', () async {
      final s = AppState(backend: db);
      expect(await s.resetPassword(' A@B.com '), isNull);
      expect(db.resetsSent, ['a@b.com']);
    });

    test('the typed phone is kept on the user and craftsman records', () async {
      final c = await phoneApp('01112345678', Role.craftsman);
      expect(db.docs['users/${c.uid}']!['phone'], '01112345678');
      c.submitRegistration(
        name: 'Ahmed Ali',
        specialtyIds: [c.specialties.first.id],
        areaIds: [c.areas.first.id],
      );
      await pumpEventQueue();
      expect(db.docs['craftsmen/${c.uid}']!['phone'], '01112345678');
      expect(db.docs['craftsmen/${c.uid}']!['status'], 'pending');
    });
  });
}
