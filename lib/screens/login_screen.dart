import 'package:app_chicho/main_menu.dart';
import 'package:app_chicho/main_menu_admin.dart';
import 'package:app_chicho/main_menu_colab.dart';
import 'package:flutter/material.dart';
import '../utils/colors.dart';
import '../firebase_helper.dart';
import 'register_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'forgot_password_screen.dart';
import '../services/notification_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController correoController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    correoController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 🔹 Imagen de fondo con opacidad 50%
          Opacity(
            opacity: 0.5,
            child: Image.asset('assets/Fondo.png', fit: BoxFit.cover),
          ),

          // 🔹 Contenido principal con scroll
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/Logo.png', height: 180),
                  const SizedBox(height: 32),
                  const Text(
                    'Bienvenido',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.azulletras,
                      fontFamily: 'Roboto',
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Campo de correo con glassmorphism
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: TextField(
                      key: const Key('emailField'),
                      controller: correoController,
                      enabled: !_isLoading,
                      style: const TextStyle(color: AppColors.azulfuerte),
                      decoration: InputDecoration(
                        labelText: 'Correo',
                        labelStyle: const TextStyle(color: AppColors.azulfuerte),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.1),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 18,
                          horizontal: 20,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: const BorderSide(color: AppColors.azulclaro, width: 2),
                        ),
                        disabledBorder: OutlineInputBorder( // 👈 Esto quita la raya
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      keyboardType: TextInputType.emailAddress,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Campo de contraseña con glassmorphism
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: TextField(
                      key: const Key('passwordField'),
                      controller: passwordController,
                      enabled: !_isLoading,
                      style: const TextStyle(color: AppColors.azulfuerte),
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        labelStyle: const TextStyle(color: AppColors.azulfuerte),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.1),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 18,
                          horizontal: 20,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: const BorderSide(color: AppColors.azulclaro, width: 2),
                        ),
                        disabledBorder: OutlineInputBorder( // 👈 Esto quita la raya
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_off : Icons.visibility,
                            color: AppColors.azulfuerte,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Botón glassmorphism
                  SizedBox(
                    width: 250,
                    child: ElevatedButton(
                      key: const Key('loginButton'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.azulfuerte.withOpacity(0.7),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 6,
                        shadowColor: Colors.black.withOpacity(0.2),
                      ),
                      onPressed: _isLoading ? null : _loginUser,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Text(
                              'Iniciar sesión',
                              style: TextStyle(
                                color: AppColors.blancoletras,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Roboto',
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Botón para registro
                  TextButton(
                    onPressed: _isLoading
                        ? null
                        : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const RegisterScreen(),
                              ),
                            );
                          },
                    child: const Text(
                      '¿No tienes cuenta? Regístrate',
                      style: TextStyle(
                        color: AppColors.azulfuerte,
                        fontSize: 12,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ),
                  // Botón para recuperar contraseña
                  TextButton(
                    onPressed: _isLoading
                        ? null
                        : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const ForgotPasswordScreen(),
                              ),
                            );
                          },
                    child: const Text(
                      '¿Olvidaste tu contraseña?',
                      style: TextStyle(
                        color: AppColors.azulfuerte,
                        fontSize: 12,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loginUser() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    String correo = correoController.text.trim();
    String password = passwordController.text.trim();

    // 🔹 Validaciones básicas
    if (correo.isEmpty || password.isEmpty) {
      _showErrorSnackbar('Por favor completa todos los campos');
      setState(() => _isLoading = false);
      return;
    }

    if (!correo.contains('@')) {
      _showErrorSnackbar('Ingresa un correo válido');
      setState(() => _isLoading = false);
      return;
    }

    try {
      debugPrint('🔹 Intentando iniciar sesión...');

      // 🔹 Autenticación con Firebase
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: correo, password: password);

      User? user = userCredential.user;

      if (user == null) throw Exception('Usuario no encontrado');

      // 🔹 Verificar si el correo está confirmado
      await user.reload();
      user = FirebaseAuth.instance.currentUser;

      if (user != null && !user.emailVerified) {
        await FirebaseAuth.instance.signOut();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Debes verificar tu correo electrónico antes de iniciar sesión.',
              ),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 4),
            ),
          );
        }

        setState(() => _isLoading = false);
        return;
      }

      debugPrint('✅ Inicio de sesión exitoso y correo verificado');

      // 🔹 PRIMERO: Actualizar token FCM y fecha de último inicio de sesión
      // Esto debe hacerse ANTES de consultar el rol
      await NotificationService.initializeFCM();

      // 🔹 Pequeño delay para asegurar que se guardó correctamente
      await Future.delayed(const Duration(milliseconds: 500));

      // 🔹 SEGUNDO: Consultar rol usando FirebaseHelper
      final rolData = await FirebaseHelper.getData('users/${user!.uid}/rol');

      String rol = '';
      if (rolData != null) {
        rol = rolData.toString().trim().toLowerCase();
      }

      debugPrint('👤 Rol del usuario: $rol');

      // 🔹 Determinar pantalla según rol
      Widget targetScreen;
      if (rol.contains('admin')) {
        targetScreen = const MainMenuAdmin();
      } else if (rol.contains('colab')) {
        targetScreen = const MainMenuColab();
      } else {
        targetScreen = const MainMenu();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Bienvenido de nuevo!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );

        // 🔹 Navegar y remover pantallas anteriores
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => targetScreen),
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      debugPrint('❌ Error de autenticación: ${e.code}');

      String errorMessage;
      switch (e.code) {
        case 'user-not-found':
          errorMessage = 'No existe una cuenta con este correo';
          break;
        case 'wrong-password':
          errorMessage = 'Contraseña incorrecta';
          break;
        case 'invalid-email':
          errorMessage = 'El formato del correo es inválido';
          break;
        case 'user-disabled':
          errorMessage = 'Esta cuenta ha sido deshabilitada';
          break;
        case 'too-many-requests':
          errorMessage = 'Demasiados intentos. Intenta más tarde';
          break;
        case 'network-request-failed':
          errorMessage = 'Error de conexión a internet';
          break;
        case 'invalid-credential':
          errorMessage =
              'Credenciales inválidas. Verifica tu correo y contraseña';
          break;
        default:
          errorMessage = 'Error: ${e.message}';
      }

      if (mounted) _showErrorSnackbar(errorMessage);
    } catch (e) {
      debugPrint('❌ Error inesperado: $e');
      if (mounted) {
        _showErrorSnackbar('Ocurrió un error inesperado. Intenta nuevamente.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
