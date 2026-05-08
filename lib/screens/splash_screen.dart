import 'dart:async';
import 'package:app_chicho/utils/colors.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../firebase_helper.dart';
import 'login_screen.dart';
import '../main_menu.dart';
import '../main_menu_admin.dart';
import '../main_menu_colab.dart';
import '../services/notification_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    // Configurar animación de entrada
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();

    // Iniciar verificaciones inmediatamente EN PARALELO con la animación
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      // ⏱️ Tiempo mínimo para mostrar el splash (mientras carga)
      final minimumDisplayTime = Future.delayed(
        const Duration(milliseconds: 2500),
      );

      // 🔄 Ejecutar verificaciones
      final nextScreen = await _checkAuthAndPrepareNavigation();

      // ⏳ Esperar a que el tiempo mínimo termine
      await minimumDisplayTime;

      if (!mounted) return;

      // ✅ Animar salida Y navegar inmediatamente después
      await _controller.reverse();

      // Navegar SIN delay
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => nextScreen,
            transitionDuration: Duration.zero, // Sin animación de transición
            reverseTransitionDuration: Duration.zero,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error durante la inicialización: $e');
      if (!mounted) return;

      await _controller.reverse();

      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                const LoginScreen(),
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          ),
        );
      }
    }
  }

  Future<Widget> _checkAuthAndPrepareNavigation() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        return const LoginScreen();
      }

      // 🔥 Ejecutar Firebase y FCM en paralelo
      final dataFuture = FirebaseHelper.getData('users/${user.uid}/rol');
      final fcmFuture = NotificationService.initializeFCM();

      // Esperar ambas tareas
      await Future.wait([dataFuture, fcmFuture]);

      // Obtener el resultado del rol
      final data = await dataFuture;
      final rol = data?.toString().trim() ?? 'Cliente';

      debugPrint("Rol detectado: $rol");

      // Determinar la pantalla de destino según el rol
      if (rol.contains('Administrador')) {
        debugPrint('✅ Es admin');
        return const MainMenuAdmin();
      } else if (rol.contains('Colaborador')) {
        debugPrint('🟦 Es colaborador');
        return const MainMenuColab();
      } else {
        debugPrint('🟢 Es cliente');
        return const MainMenu();
      }
    } catch (e) {
      debugPrint('Error al verificar rol: $e');
      return const LoginScreen();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Fondo
          Opacity(
            opacity: 0.5,
            child: Image.asset('assets/Fondo.png', fit: BoxFit.cover),
          ),

          // Contenido animado
          Center(
            child: FadeTransition(
              opacity: _animation,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Nieve de Garrafa & Café Don Chicho',
                    style: TextStyle(
                      color: AppColors.azulletras,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Image.asset('assets/Logo.png', width: 240, height: 240),
                  const SizedBox(height: 24),
                  const Text(
                    'La combinación perfecta entre café y helado artesanal',
                    style: TextStyle(
                      color: AppColors.azulletras,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
