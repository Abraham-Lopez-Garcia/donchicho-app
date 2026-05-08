import 'package:flutter/material.dart';
import '../utils/colors.dart';
import 'login_screen.dart';

class CheckEmailScreen extends StatelessWidget {
  const CheckEmailScreen({super.key});

  void _confirmLink(BuildContext context) async {
    bool confirmado =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Confirmación'),
            content: const Text(
              '¿Ya abriste el enlace en tu correo para restablecer tu contraseña?',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.normal,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('No',
                style: TextStyle(
                    color: AppColors.azulfuerte,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                )
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Si',
                style: TextStyle(
                    color: AppColors.azulfuerte,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                )
              ),
            ],
          ),
        ) ??
        false;

    if (confirmado) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Primero debes abrir el enlace en tu correo para restablecer la contraseña.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 🔹 Fondo con opacidad 50%
          Opacity(
            opacity: 0.5,
            child: Image.asset('assets/Fondo.png', fit: BoxFit.cover),
          ),

          // 🔹 Contenido principal
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  '¡Revisa tu correo!',
                  style: TextStyle(
                    color: AppColors.azulfuerte,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Se ha enviado un correo con instrucciones para reiniciar tu contraseña.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.black87),
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.azulfuerte,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 30,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _confirmLink(context),
                    child: const Text(
                      'Aceptar',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
