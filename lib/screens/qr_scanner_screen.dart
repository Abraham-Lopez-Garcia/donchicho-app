import 'dart:convert';
import 'package:app_chicho/utils/colors.dart';
import 'package:flutter/material.dart';
import 'package:qr_code_scanner_plus/qr_code_scanner_plus.dart';
import 'package:cloud_functions/cloud_functions.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  QRViewController? controller;
  String? codigo;
  bool _processing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Escanear código QR'),
        backgroundColor: AppColors.azulfuerte,
        foregroundColor: AppColors.blancoletras,
      ),
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: QRView(key: qrKey, onQRViewCreated: _onQRViewCreated),
          ),
          Expanded(
            flex: 1,
            child: Center(
              child: _processing
                  ? const CircularProgressIndicator()
                  : Text(
                      codigo ?? 'Escanea el código QR de tu compra',
                      style: const TextStyle(fontSize: 18),
                      textAlign: TextAlign.center,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  void _onQRViewCreated(QRViewController controller) {
    this.controller = controller;
    controller.scannedDataStream.listen((scanData) async {
      if (_processing) return;

      setState(() => _processing = true);
      await controller.pauseCamera();
      codigo = scanData.code;

      String mensaje = '';
      bool exito = false;

      try {
        final data = jsonDecode(codigo!);
        final String qrId = data['id'];
        final int points = data['points'];

        // ✅ Todo se valida y escribe en el servidor
        final callable = FirebaseFunctions.instance.httpsCallable('escanearQR');
        final result = await callable.call({'qrId': qrId, 'points': points});

        if (result.data['success'] == true) {
          final int puntosObtenidos = result.data['puntos'];
          mensaje = '¡$puntosObtenidos puntos agregados a tu cuenta!';
          exito = true;
        }
      } on FirebaseFunctionsException catch (e) {
        switch (e.code) {
          case 'not-found':
            mensaje = 'QR no encontrado';
          case 'already-exists':
            mensaje = 'Este QR ya fue utilizado';
          case 'failed-precondition':
            mensaje = e.message ?? 'QR no válido';
          case 'unauthenticated':
            mensaje = 'Usuario no autenticado';
          default:
            mensaje = 'Error al procesar QR: ${e.message}';
        }
      } catch (e) {
        mensaje = 'Error al procesar QR: $e';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(mensaje),
            backgroundColor: exito ? Colors.green : Colors.red,
          ),
        );
      }

      await Future.delayed(const Duration(milliseconds: 1500));
      if (mounted) Navigator.of(context).pop();

      _processing = false;
    });
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }
}
