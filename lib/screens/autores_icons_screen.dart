import 'package:flutter/material.dart';
import '../utils/colors.dart';

class AutoresIconsScreen extends StatelessWidget {
  const AutoresIconsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Retribución a autores'),
        backgroundColor: AppColors.naranjafuerte,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          // 🔹 Fondo con opacidad
          Opacity(
            opacity: 0.5, // 50% de opacidad
            child: Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/Fondo.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),

          // 🔹 Scroll para los autores
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                // Aquí irán tus autores
                Text(
                  'Iconos usados en la app:',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.azulletras,
                  ),
                ),
                SizedBox(height: 16),

                // Ejemplo de autor
                Text(
                  '- Añadir: Icono realizado por Freepik de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Agregar: Icono realizado por Kiranshastry de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Taza de café: Icono realizado por Freepik de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Casa: Icono realizado por Freepik de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Helado: Icono realizado por Vector Stall de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Pastelito de cumpleaños: Icono realizado por Andy Horvath de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Localización: Icono realizado por Design Circle de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Frappe: Icono realizado por Freepik de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Helado: Icono realizado por monkik de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Pastel de Cumpleaños: Icono realizado por srip de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Código Qr: Icono realizado por itim2101 de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Regalo: Icono realizado por Pixel perfect de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Tarjeta de Regalo: Icono realizado por juicy_fish de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Taza De Café Caliente Redondeada En Un Plato De Vista Lateral: Icono realizado por Freepik de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Usuario: Icono realizado por Freepik de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
                  ),
                ),
                Text(
                  '- Granos de café: Icono realizado por Freepik de www.flaticon.com',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.azulletras,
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
