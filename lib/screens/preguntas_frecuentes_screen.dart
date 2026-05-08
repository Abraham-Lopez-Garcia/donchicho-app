import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../utils/colors.dart';
import 'autores_icons_screen.dart';

class PreguntasFrecuentesScreen extends StatelessWidget {
  const PreguntasFrecuentesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Preguntas Frecuentes'),
        backgroundColor: AppColors.naranjafuerte,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          // 🔹 Fondo con opacidad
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
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '❓ ¿Cómo acumulo puntos?\nCada compra registrada con tu cuenta suma puntos automáticamente.\n',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                const Text(
                  '❓ ¿Dónde puedo ver mis puntos?\nEn tu perfil encontrarás la tarjeta de lealtad con tu progreso.\n',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                const Text(
                  '❓ ¿Qué pasa si olvido mi contraseña?\nPuedes restablecerla desde la pantalla de inicio de sesión, presionando "¿Olvidaste tu contraseña?".\n',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                const Text(
                  '❓ ¿Cómo contacto con Nieve de Garrafa & Café Don Chicho?\nEscríbenos por WhatsApp o visítanos en donchicho.oficial@gmail.com.\n',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                const Text(
                  '❓ ¿Mis datos están seguros?\nSí, toda la información se guarda con encriptación y acceso restringido.\n',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),

                // 🔹 Texto con palabra clicable
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1.5,
                      color: AppColors.azulletras,
                    ),
                    children: [
                      const TextSpan(
                        text:
                            '❓ ¿De dónde vienen los íconos?\nLos iconos fueron modificados y estilizados por Don Chicho. Los originales y sus autores se pueden ver en la sección de ',
                      ),
                      TextSpan(
                        text: 'retribucion a autores',
                        style: const TextStyle(
                          color: AppColors.azulletras,
                          fontWeight: FontWeight.bold,
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const AutoresIconsScreen(),
                              ),
                            );
                          },
                      ),
                      const TextSpan(text: '.'),
                    ],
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
