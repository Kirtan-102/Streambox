import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../repositories/auth_repository.dart';
import '../viewmodels/movie_viewmodel.dart';
import '../viewmodels/user_viewmodel.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'splash_screen.dart';

/// Decides the first screen: logged in -> Home, logged out -> Login.
/// Firebase keeps the session, so this also works after an app restart.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthRepository().authChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        final user = snapshot.data;
        if (user == null) return const LoginScreen();

        // These view models only exist while someone is logged in.
        return MultiProvider(
          key: ValueKey(user.uid),
          providers: [
            ChangeNotifierProvider(create: (_) => UserViewModel(user.uid)),
            ChangeNotifierProvider(create: (_) => MovieViewModel()),
          ],
          child: const HomeScreen(),
        );
      },
    );
  }
}
