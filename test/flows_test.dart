import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:san3a/app.dart';
import 'package:san3a/core/widgets/widgets.dart';
import 'package:san3a/data/app_state.dart';
import 'package:san3a/data/models.dart';

Future<void> signIn(
  WidgetTester t,
  String enterKey, {
  String phone = '01012345678',
}) async {
  await t.tap(find.byKey(Key(enterKey)));
  await t.pumpAndSettle();
  await t.enterText(find.byKey(const Key('phone-field')), phone);
  await t.tap(find.byKey(const Key('submit-auth')));
  await t.pumpAndSettle();
}

const craftsmanPhone = '01000000001';

Widget app(AppState s) => San3aApp(state: s);

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('app is Arabic and RTL', (t) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(app(AppState()));
    await t.pumpAndSettle();
    final ctx = t.element(find.text('صنعة'));
    expect(Directionality.of(ctx), TextDirection.rtl);
    expect(Localizations.localeOf(ctx).languageCode, 'ar');
  });

  testWidgets('phone screen rejects an invalid number', (t) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(app(AppState()));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('enter-user')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('phone-field')), '123');
    await t.tap(find.byKey(const Key('submit-auth')));
    await t.pumpAndSettle();
    expect(find.textContaining('رقم موبايل مصري صحيح'), findsOneWidget);
    expect(find.byKey(const Key('submit-auth')), findsOneWidget);
  });

  testWidgets('user: sign in, pick an offer, payment online is disabled', (
    t,
  ) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-user');
    expect(find.text('طلباتي'), findsWidgets);

    await t.tap(find.byKey(const Key('request-card-r1')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('offer-card-o1')), findsOneWidget);
    await t.tap(find.byKey(const Key('pick-o2')));
    await t.pumpAndSettle();
    await t.tap(find.text('اختيار'));
    await t.pumpAndSettle();
    expect(s.request('r1').status, RequestStatus.inProgress);

    final online = t.widget<FilledButton>(find.byKey(const Key('pay-online')));
    expect(online.onPressed, isNull);
  });

  testWidgets('user: post a new request', (t) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-user');
    await t.tap(find.byKey(const Key('new-request')));
    await t.pumpAndSettle();

    // Submitting empty shows validation and posts nothing.
    final before = s.requests.length;
    await t.tap(find.byKey(const Key('submit-request')));
    await t.pumpAndSettle();
    expect(s.requests.length, before);

    await t.tap(find.byKey(const Key('specialty-field')));
    await t.pumpAndSettle();
    await t.tap(find.text('نجارة').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('area-field')));
    await t.pumpAndSettle();
    await t.tap(find.text('وسط البلد').last);
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const Key('description-field')),
      'باب الغرفة مش بيقفل كويس',
    );
    await t.tap(find.byKey(const Key('submit-request')));
    await t.pumpAndSettle();

    expect(s.requests.length, before + 1);
    final r = s.myRequests.first;
    expect(r.specialtyId, 's3');
    expect(r.areaId, 'a1');
  });

  testWidgets('craftsman: incoming list is filtered, send an offer', (t) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-craftsman', phone: craftsmanPhone);

    expect(find.byKey(const Key('incoming-r4')), findsOneWidget);
    expect(find.byKey(const Key('incoming-r6')), findsNothing);

    await t.tap(find.byKey(const Key('incoming-r4')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('offer-price')), '90');
    await t.tap(find.byKey(const Key('send-offer')));
    await t.pumpAndSettle();
    final o = s.myOfferOn('r4');
    expect(o, isNotNull);
    expect(o!.price, 90);
    expect(find.byKey(const Key('my-offer')), findsOneWidget);
  });

  testWidgets('craftsman: my work shows the dues balance', (t) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    s.craftsman('c1').dues = 35;
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-craftsman', phone: craftsmanPhone);
    await t.tap(find.text('عملي').last);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('dues-card')), findsOneWidget);
    expect(find.text('35 ج.م'), findsOneWidget);
  });

  testWidgets('admin: approve a craftsman and change the commission', (
    t,
  ) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    s.signIn(Role.admin, '01000000009');
    await t.pumpAndSettle();

    await t.tap(find.text('الصنايعية').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('approve-c4')));
    await t.pumpAndSettle();
    expect(s.craftsman('c4').status, CraftsmanStatus.approved);

    await t.tap(find.text('الإعدادات').last);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('commission-field')), '150');
    await t.tap(find.byKey(const Key('save-commission')));
    await t.pumpAndSettle();
    expect(s.commissionPercent, 0);
    expect(find.text('اكتب نسبة من 0 إلى 100'), findsOneWidget);

    await t.enterText(find.byKey(const Key('commission-field')), '8');
    await t.tap(find.byKey(const Key('save-commission')));
    await t.pumpAndSettle();
    expect(s.commissionPercent, 8);
  });

  testWidgets('sign out returns to the welcome screen', (t) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-user');
    // Sign out returns to the welcome screen.
    await t.tap(find.text('حسابي').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('logout')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('enter-user')), findsOneWidget);
  });

  testWidgets('craftsman signup: new number registers and waits for approval', (
    t,
  ) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-craftsman', phone: '01199999999');
    expect(find.byKey(const Key('signup-submit')), findsOneWidget);

    // Incomplete form: nothing is created.
    final before = s.craftsmen.length;
    await t.tap(find.byKey(const Key('signup-submit')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('signup-error')), findsOneWidget);
    expect(s.craftsmen.length, before);

    await t.enterText(find.byKey(const Key('signup-name')), 'سامي محمود');
    await t.tap(find.byKey(const Key('signup-specialty-s3')));
    await t.tap(find.byKey(const Key('signup-area-a1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('signup-submit')));
    await t.pumpAndSettle();

    expect(s.craftsmen.length, before + 1);
    expect(s.currentCraftsman!.status, CraftsmanStatus.pending);
    expect(find.byKey(const Key('status-title')), findsOneWidget);
    // A pending craftsman cannot reach the requests.
    expect(find.byKey(const Key('incoming-r4')), findsNothing);
  });

  testWidgets('rejected craftsman sees the reason and can resubmit', (t) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-craftsman', phone: '01000000005'); // c5 rejected
    expect(find.byKey(const Key('rejection-reason')), findsOneWidget);
    expect(find.textContaining('صورة البطاقة غير واضحة'), findsOneWidget);

    await t.tap(find.byKey(const Key('resubmit')));
    await t.pumpAndSettle();
    // Prefilled from the earlier submission.
    expect(find.text('إبراهيم فتحي'), findsOneWidget);
    await t.tap(find.byKey(const Key('signup-submit')));
    await t.pumpAndSettle();
    expect(s.craftsman('c5').status, CraftsmanStatus.pending);
    expect(s.craftsman('c5').rejectionReason, isNull);
    expect(find.byKey(const Key('status-title')), findsOneWidget);
  });

  testWidgets('admin rejects a registration only with a reason', (t) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    s.signIn(Role.admin, '01000000009');
    await t.pumpAndSettle();
    await t.tap(find.text('الصنايعية').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('reject-c4')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('reject-confirm')));
    await t.pumpAndSettle();
    expect(s.craftsman('c4').status, CraftsmanStatus.pending);
    await t.enterText(find.byKey(const Key('reject-reason')), 'البيانات ناقصة');
    await t.tap(find.byKey(const Key('reject-confirm')));
    await t.pumpAndSettle();
    expect(s.craftsman('c4').status, CraftsmanStatus.rejected);
    expect(s.craftsman('c4').rejectionReason, 'البيانات ناقصة');
  });

  testWidgets('customer rates the craftsman after a finished job', (t) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-user');
    await t.tap(find.byKey(const Key('request-card-r3'))); // done job, c3
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('rate-craftsman')));
    await t.pumpAndSettle();

    // No stars chosen: not saved.
    await t.tap(find.byKey(const Key('rating-submit')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('rating-error')), findsOneWidget);
    expect(s.ratingBy('r3', Role.user), isNull);

    await t.tap(find.byKey(const Key('star-4')));
    await t.enterText(find.byKey(const Key('rating-comment')), 'شغل كويس');
    await t.tap(find.byKey(const Key('rating-submit')));
    await t.pumpAndSettle();
    final given = s.ratingBy('r3', Role.user)!;
    expect(given.stars, 4);
    expect(given.comment, 'شغل كويس');
    expect(find.byKey(const Key('my-rating')), findsOneWidget);
  });

  testWidgets('offer card shows the craftsman average and count', (t) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-user');
    await t.tap(find.byKey(const Key('request-card-r1')));
    await t.pumpAndSettle();
    // c2: 5, 5, 4 -> 4.7 with 3 ratings.
    expect(find.text('4.7'), findsOneWidget);
    expect(find.text('(3 تقييم)'), findsOneWidget);
  });

  testWidgets('craftsman withdraws his offer before selection', (t) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-craftsman', phone: craftsmanPhone);
    await t.tap(find.byKey(const Key('incoming-r1'))); // c1 already offered
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('withdraw-offer')));
    await t.pumpAndSettle();
    await t.tap(find.text('سحب العرض').last);
    await t.pumpAndSettle();
    expect(s.offer('o2').status, OfferStatus.withdrawn);
    // The offer form is back, so he can send a new one.
    expect(find.byKey(const Key('send-offer')), findsOneWidget);
  });

  testWidgets('expired request shows a badge and reopens with one tap', (
    t,
  ) async {
    t.view.physicalSize = const Size(900, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-user');
    await t.tap(find.byKey(const Key('request-card-r8'))); // 9 days old
    await t.pumpAndSettle();
    expect(find.text('منتهي الصلاحية'), findsWidgets);
    await t.tap(find.byKey(const Key('reopen-request')));
    await t.pumpAndSettle();
    expect(s.request('r8').status, RequestStatus.open);
    expect(find.byKey(const Key('reopen-request')), findsNothing);
  });

  for (final scale in [1.0, 1.5, 2.0, 3.0]) {
    testWidgets('dashboards do not overflow at text scale $scale', (t) async {
      t.view.physicalSize = const Size(720, 1600); // 360 dp wide
      t.view.devicePixelRatio = 2;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      final s = AppState();
      // A long amount and a three-digit count.
      s.craftsman('c1').dues = 123456789.5;
      await t.pumpWidget(app(s));
      await t.pumpAndSettle();
      s.signIn(Role.admin, '01000000009');
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(StatTile), findsNWidgets(4));
      s.signOut();
      await t.pumpAndSettle();
      s.signIn(Role.craftsman, '01000000001');
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.work_outline));
      await t.pumpAndSettle();
      for (var i = 0; i < 6; i++) {
        await t.drag(find.byType(ListView).first, const Offset(0, -300));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }
      expect(t.takeException(), isNull);
    });
  }
}
