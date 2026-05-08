import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import '../utils/colors.dart';
import '../firebase_helper.dart'; // ← IMPORTAR HELPER

class NotificacionesScreen extends StatefulWidget {
  const NotificacionesScreen({super.key});

  @override
  State<NotificacionesScreen> createState() => _NotificacionesScreenState();
}

class _NotificacionesScreenState extends State<NotificacionesScreen> {
  late DatabaseReference _notiRef;
  String? uid;
  bool _yaMarco = false;

  @override
  void initState() {
    super.initState();
    uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _notiRef = FirebaseDatabase.instance.ref('notificaciones/$uid');
    }
  }

  String tiempoDesde(dynamic timestampRaw) {
    DateTime fecha;

    try {
      if (timestampRaw is int) {
        if (timestampRaw < 1000000000000) timestampRaw *= 1000;
        fecha = DateTime.fromMillisecondsSinceEpoch(timestampRaw);
      } else if (timestampRaw is String) {
        fecha = DateTime.parse(timestampRaw);
      } else {
        return "Fecha desconocida";
      }
    } catch (e) {
      return "Fecha inválida";
    }

    final ahora = DateTime.now();
    final diferencia = ahora.difference(fecha);

    if (diferencia.inSeconds < 60) return "Hace un momento";
    if (diferencia.inMinutes < 60)
      return "Hace ${diferencia.inMinutes} minutos";
    if (diferencia.inHours < 24) return "Hace ${diferencia.inHours} horas";
    if (diferencia.inDays == 1) return "Ayer";
    if (diferencia.inDays < 7) {
      final nombreDia = DateFormat.EEEE('es_ES').format(fecha);
      return "${toBeginningOfSentenceCase(nombreDia)}";
    }

    final dia = DateFormat.d('es_ES').format(fecha);
    final mes = DateFormat.MMMM('es_ES').format(fecha);
    final ano = DateFormat.y('es_ES').format(fecha);
    final nombreDia = DateFormat.EEEE('es_ES').format(fecha);

    return "${toBeginningOfSentenceCase(nombreDia)} $dia de ${toBeginningOfSentenceCase(mes)} del $ano";
  }

  // ✅ ADAPTADO: Ahora usa FirebaseHelper
  Future<void> _marcarComoLeidas(Map<String, dynamic> notificaciones) async {
    if (_yaMarco) return; // 👈 Si ya marcó, no hace nada
    _yaMarco = true;      // 👈 Marcar antes de ejecutar

    for (final entry in notificaciones.entries) {
      final key = entry.key;
      final data = entry.value as Map;
      if (data['leida'] == false) {
        await FirebaseHelper.updateData('notificaciones/$uid/$key', {
          'leida': true,
        });
      }
    }
  }

  Widget buildNotificacionCard(Map n) {
    final timestamp = n['timestamp'];

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.6),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 14,
            spreadRadius: 3,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: Colors.transparent,
              backgroundImage: const AssetImage(
                'assets/LogoSinLetrasNiFondo.png',
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    n['titulo'] ?? '',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    n['mensaje'] ?? '',
                    style: const TextStyle(color: Colors.black87, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      tiempoDesde(timestamp),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text("Usuario no autenticado")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: AppColors.blancoletras),
        title: const Text(
          'Notificaciones',
          style: TextStyle(
            color: AppColors.blancoletras,
            fontFamily: 'Roboto',
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        backgroundColor: AppColors.naranjafuerte,
      ),
      body: Stack(
        children: [
          Opacity(
            opacity: 0.5,
            child: Image.asset(
              'assets/Fondo.png',
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          // ⚠️ StreamBuilder sigue igual porque escucha cambios en tiempo real
          // Solo cambiamos las operaciones de escritura
          StreamBuilder(
            stream: _notiRef.onValue,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('Error cargando notificaciones'),
                );
              }

              if (!snapshot.hasData || snapshot.data == null) {
                return const Center(child: CircularProgressIndicator());
              }

              final event = snapshot.data as DatabaseEvent;
              final data = event.snapshot.value;

              if (data == null) {
                return const Center(child: Text('No hay notificaciones.'));
              }

              final notificaciones = Map<String, dynamic>.from(
                data as Map<Object?, Object?>,
              );

              _marcarComoLeidas(notificaciones);

              final entries = notificaciones.entries.toList()
                ..sort((a, b) {
                  final aTs = a.value['timestamp']?.toString() ?? '';
                  final bTs = b.value['timestamp']?.toString() ?? '';
                  return bTs.compareTo(aTs);
                });

              final items = entries.map((entry) {
                final n = Map<String, dynamic>.from(entry.value as Map);
                return buildNotificacionCard(n);
              }).toList();

              return ListView(
                padding: const EdgeInsets.only(top: 12, bottom: 20),
                children: items,
              );
            },
          ),
        ],
      ),
    );
  }
}
