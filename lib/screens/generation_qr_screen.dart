import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart' as qr_flutter;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:qr_code_scanner_plus/qr_code_scanner_plus.dart';
import '../utils/colors.dart';
import '../firebase_helper.dart';
import 'package:flutter/services.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'otorgar_recompensa_screen.dart';

class GenerationQRScreen extends StatefulWidget {
  const GenerationQRScreen({super.key});

  @override
  State<GenerationQRScreen> createState() => _GenerationQRScreenState();
}

class _GenerationQRScreenState extends State<GenerationQRScreen> {
  final TextEditingController _pointsController = TextEditingController();
  final TextEditingController _folioController = TextEditingController();
  String? qrData;
  bool isScanning = false;
  bool isAdmin = false;
  bool isLoadingRole = true;
  bool isGenerating = false;

  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  QRViewController? controller;

  double qrSize = 300;
  double buttonWidth = 220;
  double buttonHeight = 70;

  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  @override
  void dispose() {
    _pointsController.dispose();
    _folioController.dispose();
    controller?.dispose();
    super.dispose();
  }

  Future<void> _checkUserRole() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userData = await FirebaseHelper.getData('users/${user.uid}');
        if (userData != null && userData is Map) {
          final userMap = Map<String, dynamic>.from(userData);
          final rol = userMap['rol']?.toString() ?? '';
          setState(() {
            isAdmin = rol == 'Administrador';
            isLoadingRole = false;
          });
        } else {
          setState(() => isLoadingRole = false);
        }
      } else {
        setState(() => isLoadingRole = false);
      }
    } catch (e) {
      debugPrint('Error al verificar rol: $e');
      setState(() => isLoadingRole = false);
    }
  }

  Future<void> _generateQR() async {
    if (_pointsController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor ingresa un monto válido.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!isAdmin && _folioController.text.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El folio debe tener al menos 4 dígitos.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final points = int.tryParse(_pointsController.text);
    if (points == null || points <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El monto debe ser mayor a 0.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => isGenerating = true);

    try {
      // ✅ Todo se genera en el servidor
      final callable = FirebaseFunctions.instance.httpsCallable('generarQR');
      final result = await callable.call({
        'points': points,
        'folio': _folioController.text,
        'isAdmin': isAdmin,
      });

      if (result.data['success'] == true) {
        setState(() {
          qrData = result.data['qrJson'];
          _pointsController.clear();
          _folioController.clear();
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('QR y venta guardados correctamente.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } on FirebaseFunctionsException catch (e) {
      String mensaje = 'Error al generar QR';
      if (e.code == 'invalid-argument') mensaje = e.message ?? mensaje;
      if (e.code == 'unauthenticated') mensaje = 'Usuario no autenticado';

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al generar QR: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isGenerating = false);
    }
  }

  void _onQRViewCreated(QRViewController qrController, BuildContext ctx) async {
    controller = qrController;
    controller!.scannedDataStream.listen((scanData) async {
      if (isScanning) return;
      isScanning = true;

      controller?.pauseCamera();

      final qrString = scanData.code?.trim();
      if (qrString == null) {
        isScanning = false;
        controller?.resumeCamera();
        return;
      }

      try {
        debugPrint('📲 QR leído: $qrString');

        final parts = qrString.split('_');
        if (parts.length < 3) {
          if (mounted) {
            Navigator.of(ctx, rootNavigator: true).pop();
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('QR inválido')));
          }
          isScanning = false;
          return;
        }

        final uidUsuario = parts.first;
        final nombreProducto = parts.last;
        final rewardId = parts.sublist(1, parts.length - 1).join('_');

        debugPrint('🧾 uidUsuario: $uidUsuario');
        debugPrint('🏷️ rewardId: $rewardId');
        debugPrint('🎁 nombreProducto: $nombreProducto');

        // ✅ Validación y canje en el servidor
        final callable = FirebaseFunctions.instance.httpsCallable(
          'canjearCupon',
        );
        final result = await callable.call({
          'uidUsuario': uidUsuario,
          'rewardId': rewardId,
          'nombreProducto': nombreProducto,
          'cantidad': 1,
        });

        if (mounted) {
          Navigator.of(ctx, rootNavigator: true).pop();
        }

        if (result.data['success'] == true) {
          final cantidad = result.data['cantidad'];
          final nombre = result.data['nombreProducto'];

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Cupón válido por: $cantidad x $nombre'),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 15),
                action: SnackBarAction(
                 label: 'OK',
                 textColor: Colors.white,
                 onPressed: () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                 },
                 ),
              ),
            );
          }
        }

        debugPrint('🎉 Proceso completado exitosamente.');
      } on FirebaseFunctionsException catch (e) {
        if (mounted) {
          Navigator.of(ctx, rootNavigator: true).pop();
        }

        String mensaje = 'Error al procesar el cupón';
        if (e.code == 'not-found') mensaje = 'Recompensa no encontrada';
        if (e.code == 'already-exists') mensaje = 'Este cupón ya fue reclamado';
        if (e.code == 'failed-precondition')
          mensaje = '⏰ Este cupón ha expirado y ya no puede canjearse';
        if (e.code == 'unauthenticated') mensaje = 'Usuario no autenticado';

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(mensaje),
              backgroundColor: e.code == 'failed-precondition'
                  ? Colors.orange
                  : Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
        debugPrint('💥 Error FirebaseFunctions: ${e.code} - ${e.message}');
      } catch (e) {
        if (mounted) {
          Navigator.of(ctx, rootNavigator: true).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al procesar el QR: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
        debugPrint('💥 Error procesando el QR: $e');
      } finally {
        isScanning = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Generación de código',
          style: TextStyle(
            color: AppColors.blancoletras,
            fontFamily: 'Roboto',
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        backgroundColor: AppColors.naranjafuerte,
        actions: [
          if (!isLoadingRole && isAdmin)
            IconButton(
              icon: const Icon(
                Icons.qr_code_scanner_rounded,
                color: AppColors.blancoletras,
                size: 30,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const OtorgarRecompensaScreen(),
                  ),
                );
              },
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
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 40),
                  Center(
                    child: Container(
                      width: qrSize,
                      height: qrSize,
                      decoration: BoxDecoration(
                        color: Colors.grey[400],
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Center(
                        child: qrData != null
                            ? qr_flutter.QrImageView(
                                data: qrData!,
                                version: qr_flutter.QrVersions.auto,
                                size: qrSize - 20,
                                backgroundColor: Colors.white,
                              )
                            : const Text(
                                'QR',
                                style: TextStyle(
                                  color: Colors.black54,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 160,
                        height: 50,
                        child: TextField(
                          controller: _pointsController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            labelText: 'Monto de venta',
                            labelStyle: const TextStyle(
                              color: AppColors.azulfuerte,
                              fontWeight: FontWeight.bold,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderSide: const BorderSide(
                                color: AppColors.azulfuerte,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: const BorderSide(
                                color: AppColors.naranjafuerte,
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      if (!isAdmin)
                        Flexible(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 160),
                            child: SizedBox(
                              height: 50,
                              child: TextField(
                                controller: _folioController,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: InputDecoration(
                                  labelText: 'Folio',
                                  labelStyle: const TextStyle(
                                    color: AppColors.azulfuerte,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide: const BorderSide(
                                      color: AppColors.azulfuerte,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderSide: const BorderSide(
                                      color: AppColors.naranjafuerte,
                                      width: 2,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                ),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  Center(
                    child: SizedBox(
                      width: buttonWidth,
                      height: buttonHeight,
                      child: ElevatedButton(
                        onPressed: isGenerating ? null : _generateQR,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.azulfuerte,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: isGenerating
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              )
                            : const Text(
                                'Generar QR',
                                style: TextStyle(
                                  color: AppColors.blancoletras,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: SizedBox(
                      width: buttonWidth,
                      height: buttonHeight,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (_) => Dialog(
                              child: SizedBox(
                                width: 320,
                                height: 420,
                                child: QRView(
                                  key: qrKey,
                                  onQRViewCreated: (controller) {
                                    _onQRViewCreated(controller, context);
                                  },
                                ),
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.qr_code_scanner, size: 24),
                        label: const Text(
                          'Escanear cupón',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.azulclaro,
                          foregroundColor: AppColors.blancoletras,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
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
}
