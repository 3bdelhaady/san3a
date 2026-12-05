import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:san3a/app.dart';
import 'package:san3a/core/router/app_router.dart';
import 'package:san3a/data/app_state.dart';
import 'package:san3a/data/models.dart';

/// Opens every screen of every account type at several phone and tablet
/// widths and text scales, with short and very long names and amounts, and
/// fails on any layout overflow.
const _sizes = <String, Size>{
  'small phone 320x568': Size(320, 568),
  'phone 360x740': Size(360, 740),
  'large phone 430x932': Size(430, 932),
  'tablet 800x1280': Size(800, 1280),
};
const _scales = [1.0, 1.3, 2.0, 3.0];

const _longName =
    'عبد الرحمن محمد علي أحمد حسن إبراهيم الصعيدي القناوي الكبير جدا';
const _longText =
    'تسريب مياه تحت حوض المطبخ والحمام ومحتاج حد يعاين ويصلح كل حاجة في أقرب وقت ممكن لأن الوضع بقى صعب جدا ومش قادر أستحمل أكتر من كده';

AppState _data() {
  final s = AppState();
  s.craftsmen.firstWhere((c) => c.id == 'c1').name = _longName;
  s.craftsmen.firstWhere((c) => c.id == 'c1').dues = 123456789.75;
  s.craftsmen.firstWhere((c) => c.id == 'c2').name = 'علي';
  s.specialties.add(const Specialty('sx', 'تخصص اسمه طويل جدا جدا جدا جدا'));
  s.areas.add(const Area('ax', 'منطقة اسمها طويل جدا جدا جدا جدا جدا جدا'));
  s.requests.add(
    ServiceRequest(
      id: 'rx',
      userId: 'u1',
      userName: _longName,
      specialtyId: 'sx',
      areaId: 'ax',
      description: _longText,
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
    ),
  );
  s.offers.add(
    Offer(
      id: 'ox',
      requestId: 'rx',
      craftsmanId: 'c1',
      price: 123456789.5,
      note: _longText,
      createdAt: DateTime.now(),
    ),
  );
  s.offers.add(
    Offer(
      id: 'oy',
      requestId: 'rx',
      craftsmanId: 'c2',
      price: 5,
      note: 'تمام',
      createdAt: DateTime.now(),
    ),
  );
  s.complaints.add(
    Complaint(
      id: 'kx',
      requestId: 'rx',
      fromName: _longName,
      aboutName: _longName,
      text: _longText,
      createdAt: DateTime.now(),
    ),
  );
  return s;
}

List<String> _routes(Role r) {
  switch (r) {
    case Role.user:
      return [
        Routes.userHome,
        Routes.userNewRequest,
        Routes.userRequest('r1'),
        Routes.userRequest('rx'),
        Routes.userRequest('r2'),
        Routes.userRequest('r3'),
        Routes.userChats,
        Routes.userProfile,
        Routes.chat('o2'),
        Routes.chat('ox'),
        Routes.rate('r3'),
      ];
    case Role.craftsman:
      return [
        Routes.craftsmanHome,
        Routes.craftsmanRequest('r1'),
        Routes.craftsmanRequest('rx'),
        Routes.craftsmanWork,
        Routes.craftsmanChats,
        Routes.craftsmanProfile,
        Routes.chat('o2'),
        Routes.rate('r3'),
      ];
    case Role.admin:
      return [
        Routes.adminHome,
        Routes.adminCraftsmen,
        Routes.adminRequests,
        Routes.adminComplaints,
        Routes.adminSettings,
        Routes.adminSpecialties,
        Routes.adminAreas,
      ];
  }
}

void main() {
  for (final size in _sizes.entries) {
    testWidgets('no overflow: ${size.key}', (t) async {
      final problems = <String>{};
      var cur = '';
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        // Tearing the old app down rebuilds its last screen without an account.
        if (cur == 'swap') return;
        final text = d.toString();
        final m = RegExp(r'overflowed by [\d.]+ pixels on the \w+')
            .firstMatch(text);
        final w = RegExp(r'(\w+\.dart:\d+:\d+)').firstMatch(text);
        problems.add(
          '${m?.group(0) ?? d.exceptionAsString().split('\n').first} @ ${w?.group(1)} [$cur]',
        );
      };
      t.view.physicalSize = size.value * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);

      try {
        for (final scale in _scales) {
          t.platformDispatcher.textScaleFactorTestValue = scale;
          for (final role in Role.values) {
            final s = _data();
            await t.pumpWidget(San3aApp(key: UniqueKey(), state: s));
            await t.pumpAndSettle();
            if (role == Role.user) {
              // welcome and login screens
              cur = '$scale welcome';
              await _check(t, '${size.key} x$scale welcome', problems);
              await t.ensureVisible(find.byKey(const Key('enter-user')));
              await t.pumpAndSettle();
              await t.tap(find.byKey(const Key('enter-user')));
              await t.pumpAndSettle();
              cur = '$scale login';
              await _check(t, '${size.key} x$scale login', problems);
            }
            s.signIn(
              role,
              role == Role.craftsman ? '01000000001' : '01012345678',
            );
            await t.pumpAndSettle();
            for (final path in _routes(role)) {
              cur = '$scale ${role.name} $path';
              GoRouter.of(t.element(find.byType(Scaffold).first)).go(path);
              await t.pumpAndSettle();
              final tag = '${size.key} x$scale ${role.name} $path';
              await _check(t, tag, problems);
            }
          }
        }
        // Craftsman states without an approved record.
        for (final scale in _scales) {
          t.platformDispatcher.textScaleFactorTestValue = scale;
          for (final phone in ['01199999999', '01000000004', '01000000005']) {
            final s = _data();
            await t.pumpWidget(San3aApp(key: UniqueKey(), state: s));
            await t.pumpAndSettle();
            s.signIn(Role.craftsman, phone);
            await t.pumpAndSettle();
            await _check(t, '${size.key} x$scale craftsman $phone', problems);
          }
        }
      } catch (e, st) {
        problems.add(
          'CRASH [$cur] $e ${st.toString().split("\n").take(9).join(" | ")}',
        );
      }
      FlutterError.onError = old;
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}

Future<void> _check(WidgetTester t, String tag, Set<String> problems) async {
  // Scroll to the end so lazy lists build everything.
  for (var i = 0; i < 4; i++) {
    final lists = find.byType(Scrollable);
    if (lists.evaluate().isEmpty) break;
    await t.drag(lists.first, const Offset(0, -400), warnIfMissed: false);
    await t.pumpAndSettle();
  }
  // Back to the top so the next step finds its buttons.
  for (var i = 0; i < 4; i++) {
    final lists = find.byType(Scrollable);
    if (lists.evaluate().isEmpty) break;
    await t.drag(lists.first, const Offset(0, 400), warnIfMissed: false);
    await t.pumpAndSettle();
  }
  final e = t.takeException();
  if (e != null) problems.add('$tag: ${e.toString().split('\n').first}');
}
