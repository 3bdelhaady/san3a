import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:san3a/app.dart';
import 'package:san3a/data/app_state.dart';
import 'package:san3a/data/models.dart';

Future<void> signIn(WidgetTester t, String enterKey) async {
  await t.tap(find.byKey(Key(enterKey)));
  await t.pumpAndSettle();
  await t.enterText(find.byKey(const Key('phone-field')), '01012345678');
  await t.tap(find.byKey(const Key('send-code')));
  await t.pumpAndSettle();
  await t.enterText(find.byKey(const Key('otp-field')), '123456');
  await t.tap(find.byKey(const Key('verify-code')));
  await t.pumpAndSettle();
}

Widget app(AppState s) => San3aApp(state: s);

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('app is Arabic and RTL', (t) async {
    t.view.physicalSize = const Size(900, 1800);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(app(AppState()));
    await t.pumpAndSettle();
    final ctx = t.element(find.text('صنعة'));
    expect(Directionality.of(ctx), TextDirection.rtl);
    expect(Localizations.localeOf(ctx).languageCode, 'ar');
  });

  testWidgets('phone screen rejects an invalid number', (t) async {
    t.view.physicalSize = const Size(900, 1800);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(app(AppState()));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('enter-user')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('phone-field')), '123');
    await t.tap(find.byKey(const Key('send-code')));
    await t.pumpAndSettle();
    expect(find.textContaining('رقم موبايل مصري صحيح'), findsOneWidget);
    expect(find.byKey(const Key('otp-field')), findsNothing);
  });

  testWidgets('user: sign in, pick an offer, payment online is disabled',
      (t) async {
    t.view.physicalSize = const Size(900, 1800);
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
    t.view.physicalSize = const Size(900, 2400);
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
    await t.enterText(find.byKey(const Key('description-field')),
        'باب الغرفة مش بيقفل كويس');
    await t.tap(find.byKey(const Key('add-photo')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('submit-request')));
    await t.pumpAndSettle();

    expect(s.requests.length, before + 1);
    final r = s.myRequests.first;
    expect(r.specialtyId, 's3');
    expect(r.areaId, 'a1');
    expect(r.photoCount, 1);
  });

  testWidgets('craftsman: incoming list is filtered, send an offer', (t) async {
    t.view.physicalSize = const Size(900, 2000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-craftsman');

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
    t.view.physicalSize = const Size(900, 2000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    s.me.dues = 35;
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-craftsman');
    await t.tap(find.text('عملي').last);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('dues-card')), findsOneWidget);
    expect(find.text('35 ج.م'), findsOneWidget);
  });

  testWidgets('admin: approve a craftsman and change the commission',
      (t) async {
    t.view.physicalSize = const Size(900, 2000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(app(s));
    await t.pumpAndSettle();
    await signIn(t, 'enter-admin');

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
    t.view.physicalSize = const Size(900, 1800);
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
}
