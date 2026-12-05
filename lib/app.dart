import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/strings.dart';
import 'core/theme/app_theme.dart';
import 'data/app_state.dart';

class San3aApp extends StatefulWidget {
  const San3aApp({super.key, this.state});

  /// Lets tests pass their own state.
  final AppState? state;

  @override
  State<San3aApp> createState() => _San3aAppState();
}

class _San3aAppState extends State<San3aApp> {
  late final AppState _state = widget.state ?? AppState();
  late final GoRouter _router = buildRouter(_state);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: MaterialApp.router(
        title: S.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        // Arabic only. The locale is fixed, so the whole app is RTL.
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: _router,
      ),
    );
  }
}
