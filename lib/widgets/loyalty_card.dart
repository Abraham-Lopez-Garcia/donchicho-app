import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import '../utils/colors.dart';

class LoyaltyCard extends StatelessWidget {
  const LoyaltyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(child: Text("Usuario no autenticado"));
    }

    DatabaseReference puntosRef = FirebaseDatabase.instance.ref(
      'users/${user.uid}/puntos',
    );

    DatabaseReference productoRef = FirebaseDatabase.instance.ref(
      'users/${user.uid}/productoSeleccionado',
    );

    return StreamBuilder<DatabaseEvent>(
      stream: productoRef.onValue,
      builder: (context, productoSnapshot) {
        if (!productoSnapshot.hasData ||
            productoSnapshot.data!.snapshot.value == null ||
            productoSnapshot.data!.snapshot.value == "") {
          return const Center(
            child: Text(
              "Selecciona un producto del carrito para comenzar",
              textAlign: TextAlign.center, // opcional para centrar el texto
              style: TextStyle(
                fontSize: 12, // tamaño más pequeño
                fontWeight: FontWeight.bold, // opcional
                color: AppColors.azulletras, // mantener el color de tu paleta
              ),
            ),
          );
        }

        String productoId = productoSnapshot.data!.snapshot.value.toString();

        // Ahora obtenemos el precio del producto
        DatabaseReference precioRef = FirebaseDatabase.instance.ref(
          'productos/$productoId/precio',
        );

        DatabaseReference nombreProductoRef = FirebaseDatabase.instance.ref(
          'productos/$productoId/nombre',
        );

        return StreamBuilder<DatabaseEvent>(
          stream: precioRef.onValue,
          builder: (context, precioSnapshot) {
            int intervaloIcono = 50; // Valor por defecto

            if (precioSnapshot.hasData &&
                precioSnapshot.data!.snapshot.value != null) {
              int precio =
                  int.tryParse(
                    precioSnapshot.data!.snapshot.value.toString(),
                  ) ??
                  0;
              intervaloIcono = (precio / 10).toStringAsFixed(0) == '0'
                  ? 1
                  : int.parse((precio / 10).toStringAsFixed(0));
            }

            // Obtenemos el nombre del producto
            return StreamBuilder<DatabaseEvent>(
              stream: nombreProductoRef.onValue,
              builder: (context, nombreSnapshot) {
                String nombreProducto = "Producto";
                if (nombreSnapshot.hasData &&
                    nombreSnapshot.data!.snapshot.value != null) {
                  nombreProducto = nombreSnapshot.data!.snapshot.value
                      .toString();
                }

                // Ahora obtenemos los puntos del usuario
                return StreamBuilder<DatabaseEvent>(
                  stream: puntosRef.onValue,
                  builder: (context, puntosSnapshot) {
                    int puntos = 0;
                    if (puntosSnapshot.hasData &&
                        puntosSnapshot.data!.snapshot.value != null) {
                      puntos =
                          int.tryParse(
                            puntosSnapshot.data!.snapshot.value.toString(),
                          ) ??
                          0;
                    }

                    // Generar los 10 iconos según los puntos e intervaloIcono
                    List<Widget> icons = List.generate(10, (index) {
                      String assetPath = 'assets/icons/cafe_unfilled.png';
                      int puntosParaIcono = (index + 1) * intervaloIcono;

                      if (index == 9 && puntos >= (10 * intervaloIcono)) {
                        assetPath = 'assets/icons/golden_cafe.png';
                      } else if (puntos >= puntosParaIcono) {
                        assetPath = 'assets/icons/cafe_filled.png';
                      }

                      return AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        transitionBuilder: (child, animation) {
                          return ScaleTransition(
                            scale: animation,
                            child: child,
                          );
                        },
                        child: Image.asset(
                          assetPath,
                          key: ValueKey(
                            '$assetPath-$index-$puntos-$intervaloIcono',
                          ),
                          width: 35,
                          height: 35,
                        ),
                      );
                    });

                    return Card(
                      elevation: 0,
                      color: Colors.transparent,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 0,
                        vertical: 0,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                Image.asset(
                                  'assets/LogoSinLetrasNiFondo.png',
                                  height: 85,
                                  fit: BoxFit.contain,
                                ),
                                const SizedBox(width: 30),
                                Image.asset(
                                  'assets/LetrasLogo.png',
                                  height: 65,
                                  fit: BoxFit.contain,
                                ),
                              ],
                            ),
                            const Divider(color: Colors.grey, thickness: 1),
                            const SizedBox(height: 3),
                            Center(
                              child: Column(
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    '$intervaloIcono puntos = 1 insignia',
                                    style: const TextStyle(
                                      fontSize: 8,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.azulletras,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 15),
                            Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: icons.sublist(0, 5),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: icons.sublist(5, 10),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}
