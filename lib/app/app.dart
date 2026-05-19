import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/servers/screens/server_list_screen.dart';

/// Main app wrapper that handles authentication state routing
class AppWrapper extends StatelessWidget {
  const AppWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      // Rebuild only on meaningful navigation-level state changes
      buildWhen: (prev, curr) =>
          curr is AuthInitial ||
          curr is Authenticated ||
          curr is Unauthenticated ||
          curr is RegisterAwaitingEmail ||
          curr is RegisterOtpSent ||
          curr is RegisterOtpVerified,
      builder: (context, state) {
        if (state is AuthInitial) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (state is Authenticated) {
          return const ServerListScreen();
        }

        // All other states (Unauthenticated, Register steps, AuthError) →
        // LoginScreen handles them internally via its own BlocConsumer/BlocBuilder
        return const LoginScreen();
      },
    );
  }
}
