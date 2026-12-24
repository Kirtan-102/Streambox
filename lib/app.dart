import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_config.dart';
import 'core/theme/app_theme.dart';
import 'repositories/auth_repository.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'views/auth_gate.dart';

/// Lets you drag the movie rows with a mouse on web/desktop too.
class _AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

class StreamBoxApp extends StatelessWidget {
  const StreamBoxApp({super.key});

  @override
  Widget build(BuildContext context) {
    // AuthViewModel is shared by login, register and logout.
    return ChangeNotifierProvider(
      create: (_) => AuthViewModel(AuthRepository()),
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        scrollBehavior: _AppScrollBehavior(),
        home: const AuthGate(),
      ),
    );
  }
}
