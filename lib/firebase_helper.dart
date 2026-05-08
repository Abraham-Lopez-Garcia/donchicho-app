import 'package:flutter/foundation.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Helper para usar Firebase Realtime Database en múltiples plataformas
/// - Android/iOS: Usa el plugin nativo de firebase_database
/// - Windows/Linux/macOS: Usa REST API de Firebase
class FirebaseHelper {
  // 🔹 IMPORTANTE: Reemplaza con tu URL de Firebase Realtime Database
  // La encuentras en Firebase Console → Realtime Database
  // Ejemplo: https://mi-proyecto-12345.firebaseio.com
  // O: https://mi-proyecto-12345-default-rtdb.firebaseio.com
  static const String databaseUrl =
      'https://app-chicho-f2faa-default-rtdb.firebaseio.com';

  /// Detecta si estamos en plataforma desktop (Windows, Linux, macOS)
  static bool get isDesktop =>
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS;

  // ==================== MÉTODOS PÚBLICOS ====================

  /// 🔹 LEER datos de Firebase (GET)
  ///
  /// Ejemplo de uso:
  /// ```dart
  /// final nombre = await FirebaseHelper.getData('users/123/nombre');
  /// if (nombre != null) {
  ///   debugPrint('Nombre: $nombre');
  /// }
  /// ```
  static Future<dynamic> getData(String path) async {
    if (isDesktop) {
      return _getDataREST(path);
    } else {
      return _getDataNative(path);
    }
  }

  /// 🔹 ESCRIBIR/REEMPLAZAR datos en Firebase (SET)
  ///
  /// Ejemplo de uso:
  /// ```dart
  /// bool success = await FirebaseHelper.setData('users/123/nombre', 'Juan');
  /// ```
  static Future<bool> setData(String path, dynamic value) async {
    if (isDesktop) {
      return _setDataREST(path, value);
    } else {
      return _setDataNative(path, value);
    }
  }

  /// 🔹 ACTUALIZAR datos existentes en Firebase (UPDATE/PATCH)
  /// Solo actualiza los campos especificados, mantiene el resto
  ///
  /// Ejemplo de uso:
  /// ```dart
  /// bool success = await FirebaseHelper.updateData('users/123', {
  ///   'nombre': 'Juan',
  ///   'edad': 25,
  /// });
  /// ```
  static Future<bool> updateData(
    String path,
    Map<String, dynamic> updates,
  ) async {
    if (isDesktop) {
      return _updateDataREST(path, updates);
    } else {
      return _updateDataNative(path, updates);
    }
  }

  /// 🔹 ELIMINAR datos de Firebase (DELETE)
  ///
  /// Ejemplo de uso:
  /// ```dart
  /// bool success = await FirebaseHelper.deleteData('users/123/tempData');
  /// ```
  static Future<bool> deleteData(String path) async {
    if (isDesktop) {
      return _deleteDataREST(path);
    } else {
      return _deleteDataNative(path);
    }
  }

  // ==================== MÉTODOS REST API (Desktop) ====================

  static Future<dynamic> _getDataREST(String path) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint('❌ Usuario no autenticado');
        return null;
      }

      final idToken = await user.getIdToken();
      if (idToken == null) {
        debugPrint('❌ No se pudo obtener token de autenticación');
        return null;
      }

      final url = '$databaseUrl/$path.json?auth=$idToken';
      debugPrint('🌐 GET REST: $path');

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        debugPrint('✅ Datos obtenidos correctamente');
        return json.decode(response.body);
      } else {
        debugPrint('❌ Error ${response.statusCode}: ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('❌ Error getData REST: $e');
      return null;
    }
  }

  static Future<bool> _setDataREST(String path, dynamic value) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint('❌ Usuario no autenticado');
        return false;
      }

      final idToken = await user.getIdToken();
      if (idToken == null) {
        debugPrint('❌ No se pudo obtener token de autenticación');
        return false;
      }

      final url = '$databaseUrl/$path.json?auth=$idToken';
      debugPrint('🌐 SET REST: $path');

      final response = await http.put(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(value),
      );

      if (response.statusCode == 200) {
        debugPrint('✅ Datos guardados correctamente');
        return true;
      } else {
        debugPrint('❌ Error ${response.statusCode}: ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('❌ Error setData REST: $e');
      return false;
    }
  }

  static Future<bool> _updateDataREST(
    String path,
    Map<String, dynamic> updates,
  ) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint('❌ Usuario no autenticado');
        return false;
      }

      final idToken = await user.getIdToken();
      if (idToken == null) {
        debugPrint('❌ No se pudo obtener token de autenticación');
        return false;
      }

      final url = '$databaseUrl/$path.json?auth=$idToken';
      debugPrint('🌐 UPDATE REST: $path');

      final response = await http.patch(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(updates),
      );

      if (response.statusCode == 200) {
        debugPrint('✅ Datos actualizados correctamente');
        return true;
      } else {
        debugPrint('❌ Error ${response.statusCode}: ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('❌ Error updateData REST: $e');
      return false;
    }
  }

  static Future<bool> _deleteDataREST(String path) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint('❌ Usuario no autenticado');
        return false;
      }

      final idToken = await user.getIdToken();
      if (idToken == null) {
        debugPrint('❌ No se pudo obtener token de autenticación');
        return false;
      }

      final url = '$databaseUrl/$path.json?auth=$idToken';
      debugPrint('🌐 DELETE REST: $path');

      final response = await http.delete(Uri.parse(url));

      if (response.statusCode == 200) {
        debugPrint('✅ Datos eliminados correctamente');
        return true;
      } else {
        debugPrint('❌ Error ${response.statusCode}: ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('❌ Error deleteData REST: $e');
      return false;
    }
  }

  // ==================== MÉTODOS NATIVOS (Android/iOS) ====================

  static Future<dynamic> _getDataNative(String path) async {
    try {
      debugPrint('📱 GET Nativo: $path');
      final ref = FirebaseDatabase.instance.ref(path);
      final snapshot = await ref.get();

      if (snapshot.exists) {
        debugPrint('✅ Datos obtenidos correctamente');
        return snapshot.value;
      }
      debugPrint('⚠️ No existen datos en esta ruta');
      return null;
    } catch (e) {
      debugPrint('❌ Error getData nativo: $e');
      return null;
    }
  }

  static Future<bool> _setDataNative(String path, dynamic value) async {
    try {
      debugPrint('📱 SET Nativo: $path');
      final ref = FirebaseDatabase.instance.ref(path);
      await ref.set(value);
      debugPrint('✅ Datos guardados correctamente');
      return true;
    } catch (e) {
      debugPrint('❌ Error setData nativo: $e');
      return false;
    }
  }

  static Future<bool> _updateDataNative(
    String path,
    Map<String, dynamic> updates,
  ) async {
    try {
      debugPrint('📱 UPDATE Nativo: $path');
      final ref = FirebaseDatabase.instance.ref(path);
      await ref.update(updates);
      debugPrint('✅ Datos actualizados correctamente');
      return true;
    } catch (e) {
      debugPrint('❌ Error updateData nativo: $e');
      return false;
    }
  }

  static Future<bool> _deleteDataNative(String path) async {
    try {
      debugPrint('📱 DELETE Nativo: $path');
      final ref = FirebaseDatabase.instance.ref(path);
      await ref.remove();
      debugPrint('✅ Datos eliminados correctamente');
      return true;
    } catch (e) {
      debugPrint('❌ Error deleteData nativo: $e');
      return false;
    }
  }

  /// 🔹 Obtener el ID del usuario autenticado actualmente
  static Future<String?> getCurrentUserId() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      return user?.uid;
    } catch (e) {
      debugPrint('❌ Error al obtener el ID del usuario: $e');
      return null;
    }
  }

  /// 🔹 Obtener la hora real del servidor via Cloud Function
  /// Usar en lugar de DateTime.now() para registros y validaciones críticas
  static Future<DateTime> getServerTime() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Usuario no autenticado');

      final idToken = await user.getIdToken();

      final url = Uri.parse(
        'https://us-central1-app-chicho-f2faa.cloudfunctions.net/obtenerFechaServidor',
      );

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        body: json.encode({'data': {}}),
      );

      if (response.statusCode == 200) {
        final body = json.decode(response.body);
        final timestamp = body['result']['timestamp'] as int;
        debugPrint('✅ Hora del servidor obtenida');
        return DateTime.fromMillisecondsSinceEpoch(timestamp);
      } else {
        debugPrint('⚠️ No se pudo obtener hora del servidor, usando hora local');
        return DateTime.now();
      }
    } catch (e) {
      debugPrint('⚠️ Error getServerTime: $e — usando hora local como fallback');
      return DateTime.now();
    }
  }
}
