import 'package:flutter/material.dart';

import 'app/app_root.dart';
import 'core/theme/app_theme.dart';
import 'data/auth_repository.dart';
import 'state/app_session.dart';

void main() => runApp(const FormaApp());

class FormaApp extends StatefulWidget {
  const FormaApp({super.key});

  @override
  State<FormaApp> createState() => _FormaAppState();
}

class _FormaAppState extends State<FormaApp> {
  // Swap FakeAuthRepository for the Spring-backed repository when the API is ready.
  late final AppSession _session = AppSession(FakeAuthRepository());

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Forma',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: AppRoot(session: _session),
    );
  }
}
