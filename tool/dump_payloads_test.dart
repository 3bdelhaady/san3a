// Writes the documents the sign-in and registration path creates, as JSON,
// for tool/rules_test (the Firestore emulator test).
// Run: flutter test tool/dump_payloads_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:san3a/data/app_state.dart';
import 'package:san3a/data/backend.dart';
import 'package:san3a/data/models.dart';

void main() {
  test('dump payloads', () async {
    final db = InMemoryBackend();
    final out = <String, Object?>{};
    for (final entry in {
      'craftsman': Role.craftsman,
      'user': Role.user,
    }.entries) {
      final b = db.session();
      final s = AppState(backend: b);
      await pumpEventQueue();
      final phone = entry.key == 'user' ? '01000000001' : '01000000002';
      await s.sendCode(entry.value, phone);
      await s.verifyCode(
        InMemoryBackend.validCode,
        role: entry.value,
        phone: phone,
      );
      await pumpEventQueue();
      if (entry.value == Role.craftsman) {
        s.submitRegistration(
          name: 'Ahmed Ali',
          specialtyIds: [s.specialties.first.id],
          areaIds: [s.areas.first.id],
        );
        await pumpEventQueue();
      }
    }
    out['docs'] = db.docs;
    File('/tmp/payloads.json').writeAsStringSync(jsonEncode(out));
  });
}
