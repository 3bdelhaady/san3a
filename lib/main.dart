import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/app_state.dart';
import 'data/firebase_backend.dart';

/// Run with `--dart-define=SAN3A_DEMO=true` for the offline demo (mock data,
/// any phone code works, nothing is stored).
const _demo = bool.fromEnvironment('SAN3A_DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_demo) {
    runApp(const San3aApp());
    return;
  }
  // Reads android/app/google-services.json (Android). iOS needs its own
  // GoogleService-Info.plist, see docs/firebase-setup.md.
  await Firebase.initializeApp();
  runApp(San3aApp(state: AppState(backend: FirebaseBackend())));
}
