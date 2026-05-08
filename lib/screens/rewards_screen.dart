import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../utils/colors.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  void _showQrDialog(BuildContext context, String qrData) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'QR Dialog',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) => Container(),
      transitionBuilder: (context, anim1, anim2, child) {
        return Transform.scale(
          scale: anim1.value,
          child: Opacity(
            opacity: anim1.value,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    QrImageView(data: qrData, size: 200),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.naranjafuerte,
                        foregroundColor: AppColors.blancoletras,
                      ),
                      child: const Text('Cerrar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Debes iniciar sesión para ver tus recompensas'),
        ),
      );
    }

    // ✅ Solo lee los rewards del usuario actual, directo
    final rewardsRef = FirebaseDatabase.instance.ref(
      'user_rewards/${user.uid}',
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Cupones y regalos',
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
            child: Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/Fondo.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          StreamBuilder<DatabaseEvent>(
            stream: rewardsRef.onValue,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                return const Center(
                  child: Text(
                    'Aún no tienes recompensas disponibles 🎁',
                    style: TextStyle(
                      fontSize: 18,
                      color: AppColors.azulfuerte,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                );
              }

              final Map<dynamic, dynamic> rewardsData =
                  Map<dynamic, dynamic>.from(
                    snapshot.data!.snapshot.value as Map,
                  );

              final ahora = DateTime.now();

              // ✅ Ya no necesita filtrar por uidUsuario, todos son del usuario actual
              final userRewards = rewardsData.entries.where((entry) {
                final reward = entry.value;

                if (reward['estado']?.toString() != 'pendiente') return false;

                try {
                  final fechaGeneracion = DateTime.parse(
                    reward['fechaGeneracion'].toString(),
                  );

                  final fechaVigencia = DateTime(
                    fechaGeneracion.year,
                    fechaGeneracion.month + 1,
                    fechaGeneracion.day,
                  );

                  if (fechaVigencia.isBefore(ahora)) {
                    return false;
                  }
                } catch (_) {
                  return false;
                }

                return true;
              }).toList();

              userRewards.sort((a, b) {
                DateTime? fechaA;
                DateTime? fechaB;

                try {
                  final fechaGenA = DateTime.parse(a.value['fechaGeneracion']);
                  fechaA = DateTime(
                    fechaGenA.year,
                    fechaGenA.month + 1,
                    fechaGenA.day,
                  );
                } catch (_) {}

                try {
                  final fechaGenB = DateTime.parse(b.value['fechaGeneracion']);
                  fechaB = DateTime(
                    fechaGenB.year,
                    fechaGenB.month + 1,
                    fechaGenB.day,
                  );
                } catch (_) {}

                if (fechaA == null && fechaB == null) return 0;
                if (fechaA == null) return 1;
                if (fechaB == null) return -1;

                return fechaA.compareTo(fechaB);
              });

              if (userRewards.isEmpty) {
                return const Center(
                  child: Text(
                    'Aún no tienes recompensas disponibles 🎁',
                    style: TextStyle(
                      fontSize: 18,
                      color: AppColors.azulfuerte,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                );
              }

              return ListView.builder(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  MediaQuery.of(context).padding.bottom + 50,
                ),
                itemCount: userRewards.length,
                itemBuilder: (context, index) {
                  final entry = userRewards[index];
                  final reward = entry.value as Map<dynamic, dynamic>;
                  final rewardId = entry.key;
                  final fechaGeneracionStr =
                      reward['fechaGeneracion']?.toString() ?? '';

                  DateTime? fechaGeneracion;
                  DateTime? fechaVigencia;
                  try {
                    fechaGeneracion = DateTime.parse(fechaGeneracionStr);
                    fechaVigencia = DateTime(
                      fechaGeneracion.year,
                      fechaGeneracion.month + 1,
                      fechaGeneracion.day,
                    );
                  } catch (_) {}

                  final fechaFormateada = fechaVigencia != null
                      ? DateFormat('dd/MM/yyyy').format(fechaVigencia)
                      : 'Sin fecha';

                  final nombreProducto =
                      reward['nombreProducto']?.toString() ??
                      'Producto sorpresa';
                  final cantidad = reward['cantidad'] ?? 1;
                  // ✅ uidUsuario ya es el user.uid actual, no hace falta leerlo del reward
                  final qrData = '${user.uid}_${rewardId}_$nombreProducto';

                  return InkWell(
                    onTap: () => _showQrDialog(context, qrData),
                    borderRadius: BorderRadius.circular(15),
                    child: Card(
                      elevation: 6,
                      margin: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      color: Colors.white.withOpacity(0.9),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.asset(
                                'assets/Logo.png',
                                width: 80,
                                height: 80,
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    '¡Felicidades!',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.azulfuerte,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Este cupón vale por $cantidad $nombreProducto',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: AppColors.azulfuerte,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Válido hasta $fechaFormateada',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.qr_code_2_rounded,
                              size: 40,
                              color: AppColors.azulfuerte,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
