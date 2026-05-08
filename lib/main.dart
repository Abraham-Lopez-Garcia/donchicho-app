import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/splash_screen.dart';
import 'package:provider/provider.dart';
import 'providers/navigation_provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'utils/colors.dart';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'services/notification_service.dart';
import 'widgets/connectivity_wrapper.dart'; // 👈 nuevo import

// 🔹 Handler para mensajes recibidos en segundo plano
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint(
    '📬 Mensaje recibido en segundo plano: ${message.notification?.title}',
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  debugPrint("Current directory: ${Directory.current.path}");

  await dotenv.load(fileName: ".env", isOptional: false);
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  await initializeDateFormatting('es_ES', null);

  final apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    debugPrint("⚠️ No se encontró GOOGLE_MAPS_API_KEY en el archivo .env");
  } else {
    debugPrint("✅ API Key cargada correctamente desde .env");
  }

  runApp(
    MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => NavigationProvider())],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Don Chicho',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.brown,
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: AppColors.azulfuerte,
          selectionHandleColor: AppColors.azulfuerte,
          selectionColor: Color.fromARGB(255, 124, 185, 192),
        ),
        progressIndicatorTheme: ProgressIndicatorThemeData(
          color: AppColors.naranjafuerte,
        ),
      ),
      home: const SplashScreen(),

      // 🔑 CLAVE: builder envuelve TODO el árbol de navegación,
      // incluyendo cualquier pantalla a la que navegues con
      // Navigator.push / pushReplacement / pushNamed, etc.
      // A diferencia de envolver solo `home`, esto nunca se pierde.
      builder: (context, child) {
        return ConnectivityWrapper(child: child ?? const SizedBox.shrink());
      },
    );
  }
}
