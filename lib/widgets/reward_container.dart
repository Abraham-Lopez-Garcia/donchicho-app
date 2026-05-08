import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:provider/provider.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../utils/colors.dart';
import '../providers/navigation_provider.dart';

class RewardContainer extends StatefulWidget {
  const RewardContainer({super.key});

  @override
  State<RewardContainer> createState() => _RewardContainerState();
}

class _RewardContainerState extends State<RewardContainer> {
  bool isProcessing = false;

  Future<int?> _mostrarSelectorCantidad({
    required BuildContext context,
    required int precioProducto,
    required int puntosDisponibles,
  }) async {
    int cantidad = 1;
    final maxCantidad = puntosDisponibles ~/ precioProducto;

    return showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final total = cantidad * precioProducto;

            return AlertDialog(
              title: const Text('Selecciona la cantidad'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Precio unitario: $precioProducto puntos'),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: cantidad > 1
                            ? () => setModalState(() => cantidad--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        '$cantidad',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: cantidad < maxCantidad
                            ? () => setModalState(() => cantidad++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total: $total puntos',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: total <= puntosDisponibles
                          ? Colors.green
                          : Colors.red,
                    ),
                  ),
                  Text('Puntos disponibles: $puntosDisponibles'),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, null),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: AppColors.azulfuerte),
                  ),
                ),
                ElevatedButton(
                  onPressed: total <= puntosDisponibles
                      ? () => Navigator.pop(context, cantidad)
                      : null,
                  child: const Text(
                    'Confirmar',
                    style: TextStyle(color: AppColors.azulfuerte),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ✅ Usa hora del servidor en lugar de DateTime.now()
  Future<int> _calcularPuntosValidos(String userId) async {
    try {
      // 1. Obtener hora del servidor
      final callable = FirebaseFunctions.instance.httpsCallable(
        'obtenerFechaServidor',
      );
      final result = await callable.call();
      final int now = result.data['timestamp'] as int;

      // 2. Leer QRs del usuario
      final snapshot = await FirebaseDatabase.instance
          .ref('user_qrs/$userId')
          .get();

      if (!snapshot.exists) return 0;

      final data = Map<dynamic, dynamic>.from(snapshot.value as Map);
      int puntosValidos = 0;

      for (var entry in data.entries) {
        final qr = Map<dynamic, dynamic>.from(entry.value);
        final bool vencido = qr['vencido'] as bool? ?? false;
        final int expiration =
            int.tryParse(qr['expirationDate'].toString()) ?? 0;

        if (!vencido && now <= expiration) {
          puntosValidos += int.tryParse(qr['points'].toString()) ?? 0;
        }
      }

      return puntosValidos;
    } catch (e) {
      debugPrint('❌ Error al calcular puntos válidos: $e');
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();

    final userRef = FirebaseDatabase.instance.ref('users/${user.uid}');

    return StreamBuilder<DatabaseEvent>(
      stream: userRef.onValue,
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
          return const SizedBox.shrink();
        }

        final data = Map<String, dynamic>.from(
          snapshot.data!.snapshot.value as Map,
        );
        final puntos = int.tryParse(data['puntos']?.toString() ?? '0') ?? 0;
        final productoSeleccionado = data['productoSeleccionado'];

        if (productoSeleccionado == null || productoSeleccionado.isEmpty) {
          return const SizedBox.shrink();
        }

        final productoRef = FirebaseDatabase.instance.ref(
          'productos/$productoSeleccionado/precio',
        );

        return StreamBuilder<DatabaseEvent>(
          stream: productoRef.onValue,
          builder: (context, productoSnapshot) {
            if (!productoSnapshot.hasData ||
                productoSnapshot.data!.snapshot.value == null) {
              return const SizedBox.shrink();
            }

            final precio =
                int.tryParse(
                  productoSnapshot.data!.snapshot.value.toString(),
                ) ??
                0;
            final mostrar = puntos >= precio;

            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              transitionBuilder: (child, animation) {
                final inAnimation =
                    Tween<Offset>(
                      begin: const Offset(0.0, 0.1),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutBack,
                      ),
                    );
                return SlideTransition(
                  position: inAnimation,
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              child: mostrar
                  ? Container(
                      key: const ValueKey('reward_card'),
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '¡Gracias por tu fidelidad!',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.azulfuerte,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'La familia de Don Chicho te da las gracias y te lo recompensa con tu producto gratis.',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.azulfuerte,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: ElevatedButton(
                              onPressed: isProcessing
                                  ? null
                                  : () async {
                                      setState(() => isProcessing = true);

                                      try {
                                        // ✅ Usa hora del servidor
                                        final puntosValidos =
                                            await _calcularPuntosValidos(
                                              user.uid,
                                            );

                                        final precioSnap = await FirebaseDatabase
                                            .instance
                                            .ref(
                                              'productos/$productoSeleccionado/precio',
                                            )
                                            .get();
                                        final precioProducto =
                                            int.tryParse(
                                              precioSnap.value.toString(),
                                            ) ??
                                            0;

                                        if (puntosValidos < precioProducto) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'No tienes suficientes puntos válidos.',
                                                ),
                                              ),
                                            );
                                          }
                                          setState(() => isProcessing = false);
                                          return;
                                        }

                                        final cantidad =
                                            await _mostrarSelectorCantidad(
                                              context: context,
                                              precioProducto: precioProducto,
                                              puntosDisponibles: puntosValidos,
                                            );

                                        if (cantidad == null) {
                                          setState(() => isProcessing = false);
                                          return;
                                        }

                                        // ✅ Cloud Function hace todo atómicamente
                                        final callable = FirebaseFunctions
                                            .instance
                                            .httpsCallable(
                                              'reclamarRecompensa',
                                            );
                                        final result = await callable.call({
                                          'cantidad': cantidad,
                                        });

                                        if (result.data['success'] == true) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Recompensa reclamada exitosamente 🎉',
                                                ),
                                                backgroundColor:
                                                    AppColors.azulfuerte,
                                              ),
                                            );
                                            context
                                                .read<NavigationProvider>()
                                                .setIndex(2);
                                          }
                                        }
                                      } on FirebaseFunctionsException catch (
                                        e
                                      ) {
                                        String mensaje =
                                            'Error al reclamar recompensa';
                                        if (e.code == 'failed-precondition') {
                                          mensaje =
                                              'No tienes suficientes puntos válidos.';
                                        } else if (e.code == 'not-found') {
                                          mensaje = 'Producto no encontrado.';
                                        } else if (e.code ==
                                            'unauthenticated') {
                                          mensaje = 'Usuario no autenticado.';
                                        }
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(content: Text(mensaje)),
                                          );
                                        }
                                      } catch (e) {
                                        debugPrint(
                                          '❌ Error al reclamar recompensa: $e',
                                        );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text('Error: $e'),
                                            ),
                                          );
                                        }
                                      } finally {
                                        if (mounted) {
                                          setState(() => isProcessing = false);
                                        }
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.naranjafuerte,
                                foregroundColor: AppColors.blancoletras,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                              ),
                              child: isProcessing
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Reclamar'),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            );
          },
        );
      },
    );
  }
}
