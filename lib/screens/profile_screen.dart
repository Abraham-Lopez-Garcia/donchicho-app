import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../utils/colors.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final user = FirebaseAuth.instance.currentUser;
  Map<String, dynamic>? userData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    if (user == null) return;

    DatabaseReference ref = FirebaseDatabase.instance
        .ref()
        .child('users')
        .child(user!.uid);

    DatabaseEvent event = await ref.once();

    if (event.snapshot.value != null) {
      setState(() {
        userData = Map<String, dynamic>.from(
          event.snapshot.value as Map<Object?, Object?>,
        );
        _isLoading = false;
      });
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _cerrarSesion(BuildContext context) async {
    await FirebaseAuth.instance.signOut();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  /// 🔹 Muestra el diálogo para editar el teléfono
  Future<void> _editarTelefono(
    BuildContext context,
    String telefonoActual,
  ) async {
    final TextEditingController telefonoController = TextEditingController(
      text: telefonoActual,
    );

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Editar teléfono',
            style: TextStyle(
              color: AppColors.azulfuerte,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Theme(
            data: Theme.of(context).copyWith(
              colorScheme: Theme.of(
                context,
              ).colorScheme.copyWith(primary: AppColors.azulfuerte),
              textSelectionTheme: const TextSelectionThemeData(
                cursorColor: AppColors.azulfuerte,
                selectionColor: AppColors.azulfuerte,
                selectionHandleColor: AppColors.azulfuerte,
              ),
            ),
            child: TextField(
              controller: telefonoController,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: AppColors.azulfuerte),
              decoration: InputDecoration(
                labelText: 'Nuevo número',
                labelStyle: const TextStyle(color: AppColors.azulfuerte),
                prefixIcon: const Icon(
                  Icons.phone,
                  color: AppColors.azulfuerte,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.azulfuerte),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: AppColors.azulfuerte, width: 2),
                ),
                enabledBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: AppColors.azulfuerte, width: 1),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              child: const Text(
                'Cancelar',
                style: TextStyle(color: AppColors.azulfuerte),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.azulfuerte,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Aceptar',
                style: TextStyle(color: Colors.white),
              ),
              onPressed: () async {
                final nuevoTelefono = telefonoController.text.trim();

                // Validación: solo 10 dígitos
                if (!RegExp(r'^\d{10}$').hasMatch(nuevoTelefono)) {
                  if (context.mounted) Navigator.pop(context);

                  // SnackBar de error ocupando todo el ancho
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'El número debe tener exactamente 10 dígitos',
                          style: TextStyle(color: Colors.white),
                        ),
                        backgroundColor: Colors.redAccent,
                        duration: Duration(seconds: 2),
                        behavior: SnackBarBehavior.fixed, // ocupa todo el ancho
                      ),
                    );
                  }
                  return;
                }

                // Actualiza en Firebase
                final ref = FirebaseDatabase.instance
                    .ref()
                    .child('users')
                    .child(user!.uid);
                await ref.update({'telefono': nuevoTelefono});

                // Actualiza en UI local
                setState(() {
                  userData!['telefono'] = nuevoTelefono;
                });

                if (context.mounted) Navigator.pop(context);

                // SnackBar de confirmación ocupando todo el ancho
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Número de teléfono actualizado',
                        style: TextStyle(color: Colors.white),
                      ),
                      backgroundColor: AppColors.azulfuerte,
                      duration: Duration(seconds: 2),
                      behavior: SnackBarBehavior.fixed, // ocupa todo el ancho
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Perfil',
          style: TextStyle(
            color: AppColors.blancoletras,
            fontFamily: 'Roboto',
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        backgroundColor: AppColors.naranjafuerte,
      ),
      body: Stack(
        children: [
          // Fondo con imagen y opacidad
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

          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (userData == null)
            const Center(
              child: Text(
                'No se encontraron datos del usuario.',
                style: TextStyle(
                  fontSize: 18,
                  color: AppColors.azulfuerte,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          else
            SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 100),
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  Image.asset(
                    'assets/Logo.png',
                    height: 140,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 30),

                  // 🧍 Datos del usuario
                  _infoTile('Nombre', userData!['nombre'] ?? 'Sin nombre'),
                  _infoTile(
                    'Apellidos',
                    userData!['apellidos'] ?? 'Sin apellidos',
                  ),
                  _infoTile(
                    'Cumpleaños',
                    userData!['cumpleaños'] ?? 'No especificado',
                  ),
                  _infoTile(
                    'Correo',
                    userData!['correo'] ?? user!.email ?? 'No disponible',
                  ),

                  // 📞 Teléfono con ícono de editar
                  _telefonoTile(userData!['telefono'] ?? 'No especificado'),

                  const SizedBox(height: 40),

                  // 🔸 Botón de cerrar sesión
                  SizedBox(
                    width: 220,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.logout, color: Colors.white),
                      label: const Text(
                        'Cerrar sesión',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Roboto',
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.azulfuerte, // 🔹 Azul fuerte
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 6,
                      ),
                      onPressed: () => _cerrarSesion(context),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // 🔸 Widget genérico para mostrar texto (no editable)
  Widget _infoTile(String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              color: AppColors.azulfuerte,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.3),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
            width: double.infinity,
            child: Text(
              valor,
              style: const TextStyle(color: AppColors.azulfuerte, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  // 🔹 Campo especial del Teléfono con ícono de editar
  Widget _telefonoTile(String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Teléfono',
            style: TextStyle(
              color: AppColors.azulfuerte,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.3),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            width: double.infinity,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    valor,
                    style: const TextStyle(
                      color: AppColors.azulfuerte,
                      fontSize: 16,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.edit,
                    color: AppColors.azulfuerte,
                    size: 24, // 🔹 Icono más pequeño
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () =>
                      _editarTelefono(context, userData!['telefono'] ?? ''),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
