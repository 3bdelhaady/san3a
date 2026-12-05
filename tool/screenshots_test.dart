// Generates docs/screenshots/*.png from the mock data.
// Run: flutter test tool/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:san3a/data/models.dart';
import 'package:material_ui/material_ui.dart';
import 'package:san3a/app.dart';
import 'package:san3a/data/app_state.dart';

final _boundary = GlobalKey();

Future<void> shot(WidgetTester t, String name) async {
  await t.pumpAndSettle();
  await t.runAsync(() async {
    final ro =
        _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await ro.toImage(pixelRatio: 1);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('docs/screenshots/$name.png')
        .writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> login(
  WidgetTester t,
  String key, {
  String phone = '01012345678',
}) async {
  await t.tap(find.byKey(Key(key)));
  await t.pumpAndSettle();
  await t.enterText(find.byKey(const Key('phone-field')), phone);
  await t.tap(find.byKey(const Key('send-code')));
  await t.pumpAndSettle();
  await t.enterText(find.byKey(const Key('otp-field')), '123456');
  await t.tap(find.byKey(const Key('verify-code')));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('screenshots', (t) async {
    final font = FontLoader('Cairo')
      ..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await font.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(
        Future.value(
          File(
            '${Platform.environment['HOME']}/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
          ).readAsBytesSync().buffer.asByteData(),
        ),
      );
    await icons.load();

    t.view.physicalSize = const Size(390, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = AppState();
    await t.pumpWidget(
      RepaintBoundary(
        key: _boundary,
        child: San3aApp(state: s),
      ),
    );
    await t.pumpAndSettle();
    await shot(t, '01-welcome');
    await t.tap(find.byKey(const Key('enter-user')));
    await t.pumpAndSettle();
    await shot(t, '02-phone');
    await t.tap(find.byType(BackButton).first);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('enter-user')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('phone-field')), '01012345678');
    await t.tap(find.byKey(const Key('send-code')));
    await t.pumpAndSettle();
    await shot(t, '03-otp');
    await t.enterText(find.byKey(const Key('otp-field')), '123456');
    await t.tap(find.byKey(const Key('verify-code')));
    await shot(t, '04-user-requests');
    await t.tap(find.byKey(const Key('request-card-r1')));
    await shot(t, '05-user-offers');
    await t.tap(find.byKey(const Key('chat-o2')));
    await shot(t, '06-chat');
    await t.tap(find.byType(BackButton).first);
    await t.pumpAndSettle();
    s.signOut();
    await t.pumpAndSettle();
    await login(t, 'enter-craftsman', phone: '01000000001');
    await shot(t, '07-craftsman-incoming');
    await t.tap(find.byKey(const Key('incoming-r4')));
    await shot(t, '08-craftsman-offer');
    await t.tap(find.byType(BackButton).first);
    await t.pumpAndSettle();
    await t.tap(find.text('عملي').last);
    await shot(t, '09-craftsman-work');
    s.signOut();
    await t.pumpAndSettle();
    s.signIn(Role.admin, '01000000009');
    await t.pumpAndSettle();
    await shot(t, '10-admin-dashboard');
    await t.tap(find.text('الصنايعية').last);
    await shot(t, '11-admin-craftsmen');
    await t.tap(find.text('الإعدادات').last);
    await shot(t, '12-admin-settings');

    // Craftsman registration, rejection and rating.
    s.signOut();
    await t.pumpAndSettle();
    await login(t, 'enter-craftsman', phone: '01199999999');
    await t.enterText(find.byKey(const Key('signup-name')), 'سامي محمود');
    await t.tap(find.byKey(const Key('signup-specialty-s3')));
    await t.tap(find.byKey(const Key('signup-specialty-s4')));
    await t.tap(find.byKey(const Key('signup-area-a1')));
    await shot(t, '13-craftsman-signup');
    s.signOut();
    await t.pumpAndSettle();
    await login(t, 'enter-craftsman', phone: '01000000005');
    await shot(t, '14-craftsman-rejected');
    s.signOut();
    await t.pumpAndSettle();
    await login(t, 'enter-user');
    await t.tap(find.byKey(const Key('request-card-r3')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('rate-craftsman')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('star-4')));
    await t.enterText(
      find.byKey(const Key('rating-comment')),
      'شغل نضيف وملتزم بالميعاد',
    );
    await shot(t, '15-rating');
    await t.tap(find.byKey(const Key('rating-submit')));
    await t.pumpAndSettle();
    await t.tap(find.byType(BackButton).first);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('request-card-r8')));
    await shot(t, '16-request-expired');
  });
}
