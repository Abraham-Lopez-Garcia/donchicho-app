import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // 🔸 Inicialización general del servicio FCM
  static Future<void> initializeFCM() async {
    try {
      // Pedir permisos
      await _messaging.requestPermission(alert: true, badge: true, sound: true);

      // 🔹 Asegurar que el usuario esté actualizado y autenticado
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        await currentUser.reload();
        debugPrint('✅ Usuario recargado correctamente');
      }

      // Obtener token
      String? token = await _messaging.getToken();
      debugPrint('🎯 Token FCM obtenido: $token');

      // Listener de actualización de token
      _messaging.onTokenRefresh.listen((newToken) {
        debugPrint('🔄 Token FCM actualizado: $newToken');
        _saveTokenToDatabase(newToken);
      });

      // Guardar token actual (si hay usuario y token)
      if (token != null) {
        await _saveTokenToDatabase(token);
      } else {
        debugPrint('⚠️ No se pudo obtener el token FCM');
      }

      // Escuchar mensajes en foreground
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('📨 Notificación recibida: ${message.notification?.title}');
      });
    } catch (e) {
      debugPrint('❌ Error al inicializar FCM: $e');
    }
  }

  // 🔸 Guardar token y última fecha de login
  static Future<void> _saveTokenToDatabase(String token) async {
    try {
      // 🔹 Obtener usuario actual
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        debugPrint('⚠️ No hay usuario autenticado, no se guarda el token.');
        return;
      }

      // 🔹 Recargar usuario para asegurar que está actualizado
      await user.reload();

      // 🔹 Verificar nuevamente después de recargar
      final updatedUser = FirebaseAuth.instance.currentUser;
      if (updatedUser == null) {
        debugPrint('⚠️ Usuario nulo después de recargar.');
        return;
      }

      debugPrint('👤 Guardando datos para usuario: ${updatedUser.uid}');

      DatabaseReference ref = FirebaseDatabase.instance.ref(
        "users/${updatedUser.uid}",
      );

      // 🔹 Guardar token y timestamp
      await ref.update({
        "fcmToken": token,
        "last_login": ServerValue.timestamp,
      });

      debugPrint(
        '✅ Token y last_login guardados correctamente en Firebase para ${updatedUser.uid}',
      );

      // 🔹 Verificar que se guardó correctamente (opcional, para debug)
      final snapshot = await ref.child("last_login").get();
      if (snapshot.exists) {
        debugPrint('✅ Verificación: last_login existe en la base de datos');
      } else {
        debugPrint('⚠️ Advertencia: last_login no se encontró después de guardar');
      }
    } catch (e) {
      debugPrint('❌ Error al guardar token en la base de datos: $e');
    }
  }
}
