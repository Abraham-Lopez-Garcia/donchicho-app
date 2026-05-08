import 'dart:async';
import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../widgets/loyalty_card.dart';
import '../widgets/reward_container.dart';
import '../utils/colors.dart';
import 'qr_scanner_screen.dart';
import 'cart_screen.dart';

class LoyaltyCardScreen extends StatefulWidget {
  const LoyaltyCardScreen({super.key});

  @override
  State<LoyaltyCardScreen> createState() => _LoyaltyCardScreenState();
}

class _LoyaltyCardScreenState extends State<LoyaltyCardScreen> {
  int _puntos = 0;
  bool _hayProducto = false;
  String _nombreProducto = '-';
  int _precioProducto = 0;
  String _fechaExpiracionTexto = '-';
  int _puntosQueVenceran = 0;
  List<Map<String, dynamic>> _historialPuntos = [];

  // ✅ A nivel de clase, con fallback al dispositivo
  int _nowServidor = DateTime.now().millisecondsSinceEpoch;

  StreamSubscription? _subPuntos;
  StreamSubscription? _subQrs;
  StreamSubscription? _subProductoSeleccionado;
  StreamSubscription? _subProducto;

  @override
  void initState() {
    super.initState();
    _iniciarStreams();
  }

  @override
  void dispose() {
    _subPuntos?.cancel();
    _subQrs?.cancel();
    _subProductoSeleccionado?.cancel();
    _subProducto?.cancel();
    super.dispose();
  }

  Future<void> _cargarHoraServidor() async {
    try {
      final callable = FirebaseFunctions.instance.httpsCallable(
        'obtenerFechaServidor',
      );
      final result = await callable.call();
      _nowServidor = result.data['timestamp'] as int;
    } catch (e) {
      debugPrint('⚠️ No se pudo obtener hora del servidor: $e');
    }
  }

  // ✅ async para poder hacer await de _cargarHoraServidor
  void _iniciarStreams() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // ✅ Esperar hora del servidor ANTES de iniciar los streams
    await _cargarHoraServidor();

    if (!mounted) return;

    // 🔹 Stream de puntos
    _subPuntos = FirebaseDatabase.instance
        .ref('users/${user.uid}/puntos')
        .onValue
        .listen((event) {
          if (!mounted) return;
          setState(() {
            _puntos =
                int.tryParse(event.snapshot.value?.toString() ?? '0') ?? 0;
          });
        });

    // 🔹 Stream de QRs — ahora siempre usa hora del servidor
    _subQrs = FirebaseDatabase.instance
        .ref('user_qrs/${user.uid}')
        .onValue
        .listen((event) async {
          if (!mounted) return;
          if (event.snapshot.value == null) return;

          final data = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
          await _procesarQrs(data, user.uid);
        });

    // 🔹 Stream de producto seleccionado
    _subProductoSeleccionado = FirebaseDatabase.instance
        .ref('users/${user.uid}/productoSeleccionado')
        .onValue
        .listen((event) {
          if (!mounted) return;

          final productoId = event.snapshot.value?.toString() ?? '';

          if (productoId.isEmpty) {
            setState(() {
              _hayProducto = false;
              _nombreProducto = '-';
              _precioProducto = 0;
            });
            _subProducto?.cancel();
            return;
          }

          _subProducto?.cancel();
          _subProducto = FirebaseDatabase.instance
              .ref('productos/$productoId')
              .onValue
              .listen((event) {
                if (!mounted) return;
                if (event.snapshot.value == null) return;

                final data = Map<String, dynamic>.from(
                  event.snapshot.value as Map,
                );
                setState(() {
                  _hayProducto = true;
                  _nombreProducto = data['nombre'] ?? '-';
                  _precioProducto = data['precio'] ?? 0;
                });
              });
        });
  }

  Future<void> _procesarQrs(Map<dynamic, dynamic> data, String uid) async {
    // ✅ Siempre usa hora del servidor gracias al await en _iniciarStreams
    final now = _nowServidor;
    final userQrsRef = FirebaseDatabase.instance.ref('user_qrs/$uid');
    final userPointsRef = FirebaseDatabase.instance.ref('users/$uid/puntos');

    DateTime? proximaExpiracion;
    int puntosQueVenceran = 0;
    List<Map<String, dynamic>> historial = [];
    List<String> qrsParaMarcarVencidos = [];
    int puntosValidos = 0;

    for (var entry in data.entries) {
      final qrId = entry.key as String;
      final qr = Map<dynamic, dynamic>.from(entry.value);

      final bool vencido = qr['vencido'] as bool? ?? false;
      final int points = int.tryParse(qr['points'].toString()) ?? 0;
      final int? expiration = int.tryParse(qr['expirationDate'].toString());
      final int? timestampObtenido = int.tryParse(
        qr['timestampObtenido'].toString(),
      );

      final bool estaVencido =
          vencido || (expiration != null && now > expiration);

      if (!vencido && expiration != null && now > expiration && points > 0) {
        qrsParaMarcarVencidos.add(qrId);
      }

      if (!estaVencido && expiration != null && expiration > now) {
        puntosValidos += points;

        final fechaExp = DateTime.fromMillisecondsSinceEpoch(expiration);
        final fechaExpDia = DateTime(
          fechaExp.year,
          fechaExp.month,
          fechaExp.day,
        );

        if (proximaExpiracion == null ||
            fechaExpDia.isBefore(proximaExpiracion!)) {
          proximaExpiracion = fechaExpDia;
        }
      }

      if (points > 0 || vencido) {
        historial.add({
          'puntos': points,
          'fechaObtenido': timestampObtenido != null
              ? _formatearFecha(
                  DateTime.fromMillisecondsSinceEpoch(timestampObtenido),
                )
              : '-',
          'fechaExpiracion': expiration != null
              ? _formatearFecha(DateTime.fromMillisecondsSinceEpoch(expiration))
              : '-',
          'expirationTimestamp': expiration ?? 0,
          'vencido': estaVencido,
        });
      }
    }

    if (proximaExpiracion != null) {
      for (var entry in data.entries) {
        final qr = Map<dynamic, dynamic>.from(entry.value);
        final bool vencido = qr['vencido'] as bool? ?? false;
        final int? expiration = int.tryParse(qr['expirationDate'].toString());
        if (vencido || expiration == null || expiration <= now) continue;

        final fechaExp = DateTime.fromMillisecondsSinceEpoch(expiration);
        final fechaExpDia = DateTime(
          fechaExp.year,
          fechaExp.month,
          fechaExp.day,
        );

        if (fechaExpDia.isAtSameMomentAs(proximaExpiracion!)) {
          puntosQueVenceran += int.tryParse(qr['points'].toString()) ?? 0;
        }
      }
    }

    if (qrsParaMarcarVencidos.isNotEmpty) {
      for (final qrId in qrsParaMarcarVencidos) {
        await userQrsRef.child(qrId).update({'vencido': true});
      }
      await userPointsRef.set(puntosValidos);
      debugPrint(
        '✅ ${qrsParaMarcarVencidos.length} QRs marcados como vencidos. Puntos válidos: $puntosValidos',
      );
    }

    historial.sort((a, b) {
      if (a['vencido'] != b['vencido']) return a['vencido'] ? 1 : -1;
      return (a['expirationTimestamp'] as int).compareTo(
        b['expirationTimestamp'] as int,
      );
    });

    if (!mounted) return;
    setState(() {
      _historialPuntos = historial;
      _fechaExpiracionTexto = proximaExpiracion == null
          ? '-'
          : _formatearFecha(proximaExpiracion!);
      _puntosQueVenceran = puntosQueVenceran;
    });
  }

  void _mostrarDesglosePuntos(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Cerrar',
      barrierColor: const Color(0x80000000),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return const SizedBox.shrink();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 5 * animation.value,
            sigmaY: 5 * animation.value,
          ),
          child: FadeTransition(
            opacity: animation,
            child: _buildModalContent(context),
          ),
        );
      },
    );
  }

  Widget _buildModalContent(BuildContext context) {
    final itemsFiltrados = _historialPuntos
        .where((item) => (item['puntos'] as int) > 0)
        .toList();

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 20,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: AppColors.azulfuerte,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Historial de Puntos',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0x33FFFFFF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: itemsFiltrados.isEmpty
                    ? SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.all(40),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.history, size: 60, color: Colors.grey),
                              SizedBox(height: 16),
                              Text(
                                'No tienes puntos registrados',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(6),
                        itemCount: itemsFiltrados.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = itemsFiltrados[index];
                          final bool vencido = item['vencido'] as bool;
                          final int puntos = item['puntos'] as int;
                          final String fechaObtenido =
                              item['fechaObtenido'] as String;
                          final String fechaExpiracion =
                              item['fechaExpiracion'] as String;

                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: vencido
                                  ? const Color(0x0DFF0000)
                                  : const Color(0x0D2196F3),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    color: vencido
                                        ? const Color(0x1AFF0000)
                                        : Color.alphaBlend(
                                            const Color(0x1AFFFFFF),
                                            AppColors.naranjafuerte.withOpacity(
                                              0.3,
                                            ),
                                          ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    vencido ? Icons.timer_off : Icons.stars,
                                    color: vencido
                                        ? Colors.red
                                        : AppColors.naranjafuerte,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            vencido
                                                ? '$puntos pts (vencidos)'
                                                : '$puntos puntos',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: vencido
                                                  ? Colors.red
                                                  : AppColors.azulfuerte,
                                            ),
                                          ),
                                          if (vencido)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.red,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: const Text(
                                                'VENCIDO',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Obtenido: $fechaObtenido',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF757575),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        vencido
                                            ? 'Venció: $fechaExpiracion'
                                            : 'Vence: $fechaExpiracion',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: vencido
                                              ? const Color(0xFFEF5350)
                                              : const Color(0xFF757575),
                                          fontWeight: vencido
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.azulfuerte,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Cerrar',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatearFecha(DateTime fecha) {
    return "${fecha.day.toString().padLeft(2, '0')}/"
        "${fecha.month.toString().padLeft(2, '0')}/"
        "${fecha.year}";
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Usuario no autenticado")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tu tarjeta de lealtad',
          style: TextStyle(
            color: AppColors.blancoletras,
            fontFamily: 'Roboto',
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        backgroundColor: AppColors.naranjafuerte,
        actions: [
          IconButton(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartScreen()),
              );
              setState(() {});
            },
            icon: const Icon(
              Icons.shopping_cart_outlined,
              color: AppColors.blancoletras,
              size: 28,
            ),
          ),
        ],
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
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Producto seleccionado:',
                            style: TextStyle(
                              color: AppColors.azulfuerte,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _hayProducto ? _nombreProducto : '-',
                            style: const TextStyle(
                              color: AppColors.azulfuerte,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (_hayProducto) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'Puntos necesarios:',
                              style: TextStyle(
                                color: AppColors.azulfuerte,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$_precioProducto',
                              style: const TextStyle(
                                color: AppColors.azulfuerte,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Puntos acumulados:',
                          style: TextStyle(
                            color: AppColors.azulfuerte,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            fontFamily: 'Roboto',
                          ),
                        ),
                        Container(
                          width: 120,
                          height: 40,
                          margin: const EdgeInsets.only(right: 4, top: 4),
                          child: Center(
                            child: Text(
                              '$_puntos',
                              style: const TextStyle(
                                color: AppColors.azulfuerte,
                                fontWeight: FontWeight.bold,
                                fontSize: 30,
                                fontFamily: 'Roboto',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: screenHeight * 0.03),
                Container(
                  width: screenWidth * 0.9,
                  height: 230,
                  decoration: BoxDecoration(
                    image: const DecorationImage(
                      image: AssetImage('assets/FondoCard.png'),
                      fit: BoxFit.cover,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x26000000),
                        blurRadius: 10,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Center(child: LoyaltyCard()),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => _mostrarDesglosePuntos(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x1A1565C0),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0x4D1565C0),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 18,
                          color: Color(0xB31565C0),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _fechaExpiracionTexto != '-'
                              ? '$_puntosQueVenceran puntos vencen el: $_fechaExpiracionTexto'
                              : 'Sin puntos por vencer',
                          style: const TextStyle(
                            color: AppColors.azulfuerte,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right,
                          size: 20,
                          color: Color(0xB31565C0),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: screenHeight * 0.03),
                ElevatedButton.icon(
                  onPressed: _hayProducto
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const QrScannerScreen(),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text("Escanear QR"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _hayProducto
                        ? AppColors.azulfuerte
                        : Colors.grey,
                    foregroundColor: AppColors.blancoletras,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const RewardContainer(),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
