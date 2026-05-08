import 'package:flutter/material.dart';
import '../utils/colors.dart';

class PoliticasPrivacidadScreen extends StatelessWidget {
  const PoliticasPrivacidadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Políticas de Privacidad'),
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

          // 🔹 Contenido desplazable
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: const Text(
              ''' 
En Nieve de Garrafa & Café Don Chicho valoramos y respetamos tu privacidad.  
Esta Política de Privacidad explica cómo recopilamos, usamos y protegemos tu información personal al utilizar nuestra aplicación móvil o nuestros servicios digitales.

1. Información que recopilamos
Recopilamos los siguientes datos personales con el propósito de brindarte una mejor experiencia y servicios personalizados:
- Nombre completo  
- Correo electrónico  
- Número de teléfono  
- Fecha de nacimiento (para promociones de cumpleaños)  
- Puntos y recompensas del programa de lealtad  
- Datos de uso dentro de la app (consultas, historial, redenciones)  
- Identificadores del dispositivo (para seguridad y análisis interno)

2. Uso de la información
Utilizamos tu información para los siguientes fines.
Fines primarios:
- Gestionar tu cuenta dentro de la aplicación.  
- Administrar tus puntos y recompensas.  
- Enviarte notificaciones y recordatorios sobre tus beneficios.  
- Garantizar la seguridad y correcto funcionamiento del sistema.

Fines secundarios: 
- Personalizar tu experiencia en base a tus preferencias.  
- Felicitarte en fechas especiales como tu cumpleaños.

Puedes solicitar en cualquier momento no recibir comunicaciones promocionales enviando un correo a donchicho.oficial@gmail.com.


3. Protección de datos
Adoptamos medidas de seguridad administrativas, técnicas y físicas para proteger tus datos personales contra pérdida, uso indebido o acceso no autorizado.  
Entre las medidas implementadas se encuentran:
- Cifrado y resguardo seguro de contraseñas.  
- Autenticación de usuarios mediante Firebase Authentication.  
- Almacenamiento seguro en servidores certificados de Google Firebase.  
- Acceso restringido al personal autorizado.

4. Transferencia de datos
Tus datos no serán vendidos ni alquilados.  
Podrán ser compartidos únicamente con:
- Proveedores tecnológicos (como Firebase o Google Cloud) para el correcto funcionamiento de la app.  
- Autoridades competentes que los soliciten de manera legal.

En todos los casos, las transferencias se realizan conforme a la Ley Federal de Protección de Datos Personales en Posesión de los Particulares.

5. Derechos del usuario
Tienes derecho a:
- Acceder a tus datos personales.  
- Rectificar información incorrecta.  
- Cancelar tus datos cuando no sean necesarios.  
- Oponerte al uso de tus datos con fines promocionales.

Puedes comunicarte con nosotros:
Por correo electrónico: donchicho.oficial@gmail.com
Por nuestra página web: donchicho.mx/contacto
Por teléfono: 392-102-1698 (teléfono de atención a clientes) 


6. Uso de cookies y tecnologías similares
Podemos utilizar cookies o tecnologías locales de almacenamiento para recordar tu sesión y mejorar la experiencia del usuario.  
Estas no recopilan información sensible y pueden desactivarse desde los ajustes del dispositivo.

7. Conservación de la información
Los datos se conservarán durante el tiempo necesario para cumplir los fines descritos o según lo requiera la ley.  
Posteriormente, serán eliminados de forma segura.

8. Modificaciones a esta política
Nos reservamos el derecho de modificar esta Política de Privacidad en cualquier momento.  
Cualquier cambio se publicará en esta sección dentro de la aplicación.

9. Aceptación
Al utilizar nuestra aplicación, confirmas que has leído y aceptas los términos de esta Política de Privacidad.

Última actualización: 30 de marzo de 2026
© Nieve de Garrafa & Café Don Chicho – Todos los derechos reservados.
              ''',
              style: TextStyle(
                fontSize: 16,
                height: 1.6,
                color: AppColors.azulletras,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
