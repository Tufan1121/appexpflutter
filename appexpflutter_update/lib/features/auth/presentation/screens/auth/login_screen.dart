import 'package:flutter/material.dart';
import 'package:appexpflutter_update/features/auth/presentation/screens/auth/widgets/login_form.dart';
import 'package:appexpflutter_update/features/shared/widgets/geometrical_background.dart';

/// Inicio de sesión: una sola tarjeta centrada sobre el fondo oscuro, con el
/// logo chico dentro de la tarjeta (antes el logo ocupaba un tercio de la
/// pantalla y el formulario vivía en un segundo panel con su propio fondo).
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: const Scaffold(
        body: GeometricalBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: ClampingScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: LoginForm(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
