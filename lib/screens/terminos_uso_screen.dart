import 'package:flutter/material.dart';
import '../utils/colors.dart';

class TerminosUsoScreen extends StatelessWidget {
  const TerminosUsoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Términos de Uso'),
        backgroundColor: AppColors.naranjafuerte,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          // 🔹 Fondo con opacidad
          Opacity(
            opacity: 0.5, // ajusta la transparencia (0.0 a 1.0)
            child: Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/Fondo.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),

          // 🔹 Contenido principal encima del fondo
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: const Text(
              '''
Bienvenido a la aplicación Don Chicho.

Al acceder o utilizar esta aplicación, aceptas cumplir con los presentes Términos de Uso. 

1. Uso del servicio  
La aplicación Don Chicho está destinada únicamente para uso personal de nuestros clientes. No se permite utilizar la app para fines ilegales, comerciales no autorizados o que puedan dañar la imagen de la marca.

2. Registro y cuentas de usuario  
El usuario es responsable de proporcionar información veraz y actualizada al momento de registrarse. Asimismo, debe mantener la confidencialidad de sus credenciales y notificar de inmediato si detecta un uso no autorizado de su cuenta.

3. Privacidad y protección de datos  
Don Chicho protege la información personal de sus usuarios conforme a las leyes aplicables. Los datos recabados se utilizarán exclusivamente para mejorar la experiencia y el servicio brindado.

4. Propiedad intelectual  
Todo el contenido de esta aplicación, incluyendo textos, imágenes, logotipos, íconos y diseño, es propiedad exclusiva de Don Chicho o cuenta con las licencias correspondientes. Queda prohibida su copia, distribución o modificación sin autorización previa y por escrito.

5. Limitación de responsabilidad  
Don Chicho no será responsable por daños o pérdidas derivados del uso inadecuado de la aplicación, fallas técnicas, interrupciones del servicio o uso no autorizado de cuentas de usuario.

6. Modificaciones de los términos  
Nos reservamos el derecho de actualizar o modificar estos Términos de Uso en cualquier momento. Los cambios serán comunicados a través de la aplicación y entrarán en vigor desde su publicación.

7. Suspensión del servicio  
Don Chicho podrá suspender temporal o permanentemente el acceso a la app por mantenimiento, actualizaciones o incumplimiento de estos términos.

8. Contacto  
Para dudas, sugerencias o solicitudes relacionadas con estos términos, puedes comunicarte con nosotros a través de donchicho.oficial@gmail.com o directamente en nuestras sucursales.

Gracias por ser parte de Nieve de Garrafa & Café Don Chicho.
              ''',
              style: TextStyle(
                fontSize: 16,
                height: 1.5,
                color: AppColors.azulletras,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
