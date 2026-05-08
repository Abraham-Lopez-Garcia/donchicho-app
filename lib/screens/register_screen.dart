import 'package:flutter/material.dart';
import '../utils/colors.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/gestures.dart';
import 'politicas_privacidad_screen.dart';
import 'terminos_uso_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  bool acceptTerms = false;
  bool _isLoading = false;
  bool _passwordVisible = false;
  bool _repeatPasswordVisible = false;

  final TextEditingController nombreController = TextEditingController();
  final TextEditingController apellidosController = TextEditingController();
  final TextEditingController correoController = TextEditingController();
  final TextEditingController telefonoController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController repeatPasswordController =
      TextEditingController();
  final TextEditingController birthdayController = TextEditingController();

  @override
  void dispose() {
    nombreController.dispose();
    apellidosController.dispose();
    correoController.dispose();
    telefonoController.dispose();
    passwordController.dispose();
    repeatPasswordController.dispose();
    birthdayController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Imagen de fondo con opacidad del 50%
          Positioned.fill(
            child: Opacity(
              opacity: 0.5,
              child: Image.asset('assets/Fondo.png', fit: BoxFit.cover),
            ),
          ),
          // Contenido principal
          Container(
            color: AppColors.fondoamarillonuevo.withOpacity(0.3),
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Botón de regresar
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back,
                        color: AppColors.azulfuerte,
                      ),
                      onPressed: _isLoading
                          ? null
                          : () {
                              Navigator.pop(context);
                            },
                    ),
                    const SizedBox(height: 8),

                    // Imagen centrada
                    Center(child: Image.asset('assets/Logo.png', height: 180)),
                    const SizedBox(height: 16),

                    // Título centrado
                    const Center(
                      child: Text(
                        'Crea tu cuenta',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppColors.azulletras,
                          fontFamily: 'Roboto',
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Subtítulo: Datos Personales con ícono después
                    Row(
                      children: const [
                        Text(
                          'Datos Personales',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.azulfuerte,
                            fontFamily: 'Roboto',
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.person, color: AppColors.azulfuerte),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Nombre
                    const Text(
                      'Nombre',
                      style: TextStyle(
                        color: AppColors.azulfuerte,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    _glassTextField('', controller: nombreController),
                    const SizedBox(height: 16),

                    // Apellidos
                    const Text(
                      'Apellidos',
                      style: TextStyle(
                        color: AppColors.azulfuerte,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    _glassTextField('', controller: apellidosController),
                    const SizedBox(height: 16),

                    // Subtítulo: Datos de inicio de sesión con ícono después
                    Row(
                      children: const [
                        Text(
                          'Datos de inicio de sesión',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.azulfuerte,
                            fontFamily: 'Roboto',
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.lock, color: AppColors.azulfuerte),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Correo
                    const Text(
                      'Correo electrónico',
                      style: TextStyle(
                        color: AppColors.azulfuerte,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    _glassTextField(
                      '',
                      controller: correoController,
                      keyboard: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),

                    // Teléfono
                    const Text(
                      'Teléfono',
                      style: TextStyle(
                        color: AppColors.azulfuerte,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    _glassTextField(
                      '',
                      controller: telefonoController,
                      keyboard: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),

                    // Contraseña
                    const Text(
                      'Contraseña',
                      style: TextStyle(
                        color: AppColors.azulfuerte,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    _glassTextField(
                      '',
                      controller: passwordController,
                      obscure: !_passwordVisible,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _passwordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: AppColors.azulfuerte,
                        ),
                        onPressed: () {
                          setState(() {
                            _passwordVisible = !_passwordVisible;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Repetir contraseña
                    const Text(
                      'Repetir contraseña',
                      style: TextStyle(
                        color: AppColors.azulfuerte,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    _glassTextField(
                      '',
                      controller: repeatPasswordController,
                      obscure: !_repeatPasswordVisible,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _repeatPasswordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: AppColors.azulfuerte,
                        ),
                        onPressed: () {
                          setState(() {
                            _repeatPasswordVisible = !_repeatPasswordVisible;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Subtítulo: Cumpleaños con ícono y texto explicativo
                    Row(
                      children: const [
                        Text(
                          'Cumpleaños',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.azulfuerte,
                            fontFamily: 'Roboto',
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.cake, color: AppColors.azulfuerte),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Obtén un cupón especial en el mes de tu cumpleaños.',
                      style: TextStyle(
                        color: AppColors.azulfuerte,
                        fontFamily: 'Roboto',
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),

                    GestureDetector(
                      onTap: _isLoading
                          ? null
                          : () async {
                              DateTime? pickedDate = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now().subtract(
                                  const Duration(days: 365 * 18),
                                ),
                                firstDate: DateTime(1900),
                                lastDate: DateTime.now(),
                                builder: (context, child) {
                                  return Theme(
                                    data: Theme.of(context).copyWith(
                                      colorScheme: ColorScheme.light(
                                        primary: AppColors.azulfuerte,
                                        onPrimary: AppColors.blancoletras,
                                        onSurface: AppColors.azulfuerte,
                                      ),
                                      textButtonTheme: TextButtonThemeData(
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppColors.azulfuerte,
                                        ),
                                      ),
                                    ),
                                    child: child!,
                                  );
                                },
                              );
                              if (pickedDate != null) {
                                setState(() {
                                  birthdayController.text =
                                      "${pickedDate.day}/${pickedDate.month}/${pickedDate.year}";
                                });
                              }
                            },
                      child: AbsorbPointer(
                        child: _glassTextField(
                          '',
                          controller: birthdayController,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    CheckboxListTile(
                      value: acceptTerms,
                      onChanged: _isLoading
                          ? null
                          : (value) {
                              setState(() {
                                acceptTerms = value ?? false;
                              });
                            },
                      activeColor: AppColors.azulfuerte,
                      title: RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.azulfuerte,
                            fontFamily: 'Roboto',
                          ),
                          children: [
                            const TextSpan(text: 'Acepto los '),
                            TextSpan(
                              text: 'términos y condiciones',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                              recognizer: TapGestureRecognizer()
                                ..onTap = () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const TerminosUsoScreen(),
                                    ),
                                  );
                                },
                            ),
                            const TextSpan(text: ' y '),
                            TextSpan(
                              text: 'políticas de privacidad',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                              recognizer: TapGestureRecognizer()
                                ..onTap = () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const PoliticasPrivacidadScreen(),
                                    ),
                                  );
                                },
                            ),
                          ],
                        ),
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),

                    const SizedBox(height: 16),

                    // Botón registrarse centrado
                    Center(
                      child: SizedBox(
                        width: 200,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.azulfuerte.withOpacity(
                              0.7,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 6,
                            shadowColor: Colors.black.withOpacity(0.2),
                          ),
                          onPressed: _isLoading
                              ? null
                              : () async {
                                  await _registerUser(context);
                                },
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const Text(
                                  'Registrarse',
                                  style: TextStyle(
                                    color: AppColors.blancoletras,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Roboto',
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _registerUser(BuildContext context) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    String nombre = nombreController.text.trim();
    String apellidos = apellidosController.text.trim();
    String correo = correoController.text.trim();
    String telefono = telefonoController.text.trim();
    String password = passwordController.text.trim();
    String repeatPassword = repeatPasswordController.text.trim();
    String birthday = birthdayController.text.trim();
    String rol = "Cliente";

    if (!_validateFields(
      context,
      nombre,
      apellidos,
      correo,
      telefono,
      password,
      repeatPassword,
      birthday,
    )) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      debugPrint('🔹 PASO 1: Creando usuario en Firebase Auth...');

      // Crear usuario en Firebase
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: correo, password: password);

      User? user = userCredential.user;

      if (user != null) {
        debugPrint('✅ Usuario creado: ${user.uid}');

        // Enviar verificación de correo
        await user.sendEmailVerification();
        debugPrint('📧 Correo de verificación enviado a $correo');

        // Mostrar mensaje y preguntar confirmación
        if (mounted) {
          await showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) {
              return AlertDialog(
                title: const Text("Verifica tu correo electrónico"),
                content: Text(
                  "Te enviamos un correo de verificación a $correo\n\n"
                  "Por favor, revisa tu bandeja de entrada o Spam y da clic en el enlace antes de continuar.",
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context, false);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.azulfuerte,
                    ),
                    child: const Text("No lo he verificado"),
                  ),
                  TextButton(
                    onPressed: () async {
                      if (user != null) {
                        await user.reload();
                      }
                      Navigator.pop(context, true);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.azulfuerte,
                    ),
                    child: const Text("Ya lo verifiqué"),
                  ),
                ],
              );
            },
          ).then((confirmed) async {
            // 🔹 Actualizar el usuario actual
            User? refreshedUser = FirebaseAuth.instance.currentUser;
            await refreshedUser?.reload();
            refreshedUser = FirebaseAuth.instance.currentUser;

            if (confirmed == true &&
                refreshedUser != null &&
                refreshedUser.emailVerified) {
              debugPrint(
                '✅ Correo verificado. Guardando en la base de datos...',
              );
              await _saveUserToRealtimeDatabase(
                refreshedUser.uid,
                nombre,
                apellidos,
                correo,
                telefono,
                birthday,
                rol,
              );

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    '¡Cuenta verificada con éxito! Ya puedes iniciar sesión.',
                  ),
                  backgroundColor: Colors.green,
                ),
              );

              Navigator.pop(context);
            } else {
              debugPrint(
                '❌ Correo no verificado. Eliminando cuenta temporal...',
              );
              if (refreshedUser != null) {
                await refreshedUser.delete();
              }
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Debes verificar tu correo antes de continuar.',
                  ),
                  backgroundColor: Colors.red,
                ),
              );
            }
          });
        }
      }
    } on FirebaseAuthException catch (e) {
      _showErrorSnackbar(context, _getAuthErrorMessage(e));
    } catch (e) {
      debugPrint('❌ Error general: $e');
      _showErrorSnackbar(context, 'Error durante el registro: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // SOLUCIÓN: Función separada para guardar en Realtime Database
  Future<void> _saveUserToRealtimeDatabase(
    String uid,
    String nombre,
    String apellidos,
    String correo,
    String telefono,
    String birthday,
    String rol,
  ) async {
    try {
      DatabaseReference userRef = FirebaseDatabase.instance
          .ref()
          .child('users')
          .child(uid);

      Map<String, dynamic> userData = {
        'nombre': nombre,
        'apellidos': apellidos,
        'correo': correo,
        'telefono': telefono,
        'cumpleaños': birthday,
        'fechaRegistro': DateTime.now().toIso8601String(),
        'puntos': 0,
        'rol': rol,
      };

      await userRef.set(userData);
      debugPrint('✅ Datos guardados en Realtime Database para usuario: $uid');

      // Verificar que se guardaron
      DatabaseEvent event = await userRef.once();
      if (event.snapshot.value != null) {
        debugPrint(
          '✅ Verificación exitosa - Datos presentes en Realtime Database',
        );
      } else {
        debugPrint('❌ Los datos no se guardaron correctamente');
        throw Exception('No se pudieron guardar los datos en la base de datos');
      }
    } catch (e) {
      debugPrint('❌ Error al guardar en Realtime Database: $e');
      rethrow; // Relanzar el error para manejarlo arriba
    }
  }

  bool _validateFields(
    BuildContext context,
    String nombre,
    String apellidos,
    String correo,
    String telefono,
    String password,
    String repeatPassword,
    String birthday,
  ) {
    final nameRegex = RegExp(r'^[a-záéíóúñA-ZÁÉÍÓÚÑ\s]+$');
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    final phoneRegex = RegExp(r'^[0-9]{10}$');

    if (nombre.isEmpty ||
        apellidos.isEmpty ||
        correo.isEmpty ||
        telefono.isEmpty ||
        password.isEmpty ||
        repeatPassword.isEmpty ||
        birthday.isEmpty) {
      _showErrorSnackbar(context, 'Todos los campos son obligatorios');
      return false;
    }

    if (!nameRegex.hasMatch(nombre) || !nameRegex.hasMatch(apellidos)) {
      _showErrorSnackbar(
        context,
        'El nombre y los apellidos solo pueden contener letras',
      );
      return false;
    }

    if (!emailRegex.hasMatch(correo)) {
      _showErrorSnackbar(context, 'Ingresa un correo válido');
      return false;
    }

    if (!phoneRegex.hasMatch(telefono)) {
      _showErrorSnackbar(context, 'Ingresa un teléfono válido de 10 dígitos');
      return false;
    }

    if (password != repeatPassword) {
      _showErrorSnackbar(context, 'Las contraseñas no coinciden');
      return false;
    }

    if (!acceptTerms) {
      _showErrorSnackbar(context, 'Debes aceptar los términos y condiciones');
      return false;
    }

    return true;
  }


  String _getAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'El correo ya está en uso';
      case 'weak-password':
        return 'La contraseña es muy débil (mínimo 6 caracteres)';
      case 'invalid-email':
        return 'El formato del correo es inválido';
      case 'operation-not-allowed':
        return 'La operación no está permitida';
      case 'network-request-failed':
        return 'Error de conexión a internet';
      default:
        return 'Error: ${e.message}';
    }
  }

  void _showErrorSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _glassTextField(
    String label, {
    bool obscure = false,
    TextInputType keyboard = TextInputType.text,
    TextEditingController? controller,
    Widget? suffixIcon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboard,
        style: const TextStyle(color: AppColors.azulfuerte),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.azulfuerte),
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: Colors.white.withOpacity(0.1),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 18,
            horizontal: 20,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: AppColors.azulclaro, width: 2),
          ),
        ),
      ),
    );
  }
}
