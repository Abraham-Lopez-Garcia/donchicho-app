import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import '../utils/colors.dart';
import '/firebase_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'preguntas_frecuentes_screen.dart';
import 'terminos_uso_screen.dart';
import 'politicas_privacidad_screen.dart';
import 'notificaciones_screen.dart';
import 'reports_screen.dart'; // 🔹 Nueva importación
import 'package:cached_network_image/cached_network_image.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class DrawerRole extends StatefulWidget {
  const DrawerRole({super.key});

  @override
  State<DrawerRole> createState() => _DrawerRoleState();
}

class _DrawerRoleState extends State<DrawerRole> {
  String _rol = '_';

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final uid = user.uid;
      final rolData = await FirebaseHelper.getData('users/$uid/rol');

      if (rolData != null) {
        setState(() {
          _rol = rolData.toString();
        });
      } else {
        setState(() {
          _rol = 'Rol no definido';
        });
      }
    } catch (e) {
      setState(() {
        _rol = 'Error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
      child: Text(
        _rol,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppColors.azulfuerte,
        ),
      ),
    );
  }
}

class Name extends StatefulWidget {
  const Name({super.key});

  @override
  State<Name> createState() => _NameState();
}

class _NameState extends State<Name> {
  String _name = '_';

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  Future<void> _loadName() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final uid = user.uid;
      final nameData = await FirebaseHelper.getData('users/$uid/nombre');

      if (nameData != null) {
        setState(() {
          _name = nameData.toString();
        });
      } else {
        setState(() {
          _name = '_';
        });
      }
    } catch (e) {
      setState(() {
        _name = 'Error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 1),
      child: Text(
        _name,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: AppColors.azulfuerte,
        ),
      ),
    );
  }
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> _imagenes = [];
  List<MapEntry<String, Map<String, dynamic>>> _publicaciones = [];
  bool _tieneNotificaciones = false;
  int _currentIndex = 0;
  String _rolUsuario = ''; // 🔹 Variable para almacenar el rol

  final List<Color> carruselColores = [
    Colors.orangeAccent,
    Colors.blueAccent,
    Colors.greenAccent,
  ];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
    _recargarNotificacionesPeriodicamente();
  }

  // 🔹 Cargar todos los datos necesarios
  Future<void> _cargarDatos() async {
    await _cargarRolUsuario(); // 🔹 Cargar rol primero
    await Future.wait([
      _cargarImagenes(),
      _cargarPublicaciones(),
      _verificarNotificaciones(),
    ]);
  }

  // 🔹 Cargar el rol del usuario autenticado
  Future<void> _cargarRolUsuario() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final uid = user.uid;
      final rolData = await FirebaseHelper.getData('users/$uid/rol');

      if (rolData != null) {
        setState(() {
          _rolUsuario = rolData.toString();
        });
      }
    } catch (e) {
      debugPrint('Error al cargar rol: $e');
    }
  }

  // 🔹 Cargar imágenes del carrusel
  Future<void> _cargarImagenes() async {
    try {
      final data = await FirebaseHelper.getData('carousel_images');

      if (data != null && data is Map) {
        final imgs = data.entries.map((e) {
          final value = e.value as Map<dynamic, dynamic>;
          return {
            'key': e.key,
            'url': value['url'] as String,
            'storagePath': value['storagePath'] as String,
            'uploadedAt': value['uploadedAt'] ?? 0,
          };
        }).toList();

        imgs.sort(
          (a, b) => (b['uploadedAt'] ?? 0).compareTo(a['uploadedAt'] ?? 0),
        );

        setState(() {
          _imagenes = imgs;
        });
      } else {
        setState(() {
          _imagenes = [];
        });
      }
    } catch (e) {
      debugPrint('Error al cargar imágenes: $e');
      setState(() {
        _imagenes = [];
      });
    }
  }

  // 🔹 Cargar publicaciones
  Future<void> _cargarPublicaciones() async {
    try {
      final data = await FirebaseHelper.getData('publicaciones');

      if (data != null && data is Map) {
        final publicaciones = data.entries
            .where((e) => e.value is Map && e.value['encabezado'] != null)
            .map(
              (e) => MapEntry(
                e.key.toString(),
                Map<String, dynamic>.from(e.value),
              ),
            )
            .toList();

        setState(() {
          _publicaciones = publicaciones;
        });
      } else {
        setState(() {
          _publicaciones = [];
        });
      }
    } catch (e) {
      debugPrint('Error al cargar publicaciones: $e');
      setState(() {
        _publicaciones = [];
      });
    }
  }

  // 🔹 Verificar si hay notificaciones no leídas
  Future<void> _verificarNotificaciones() async {
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final personales = await FirebaseHelper.getData(
      'notificaciones/${user.uid}',
    );

    bool tieneNotif = false;
    if (personales != null && personales is Map) {
      tieneNotif = personales.values.any(
        (n) => n is Map && n['leida'] == false,
      );
    }

    if (mounted) {
      setState(() => _tieneNotificaciones = tieneNotif);
    }
  } catch (e) {
    debugPrint('⚠️ Error al verificar notificaciones: $e');
    if (mounted) {
      setState(() => _tieneNotificaciones = false);
    }
  }
}

  // 🔹 Recargar notificaciones cada 30 segundos
  void _recargarNotificacionesPeriodicamente() {
    Future.delayed(const Duration(seconds: 30), () {
      if (mounted) {
        _verificarNotificaciones();
        _recargarNotificacionesPeriodicamente();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // 🔹 Determinar qué icono y acción mostrar según el rol
    final bool esAdministrador = _rolUsuario == 'Administrador';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.naranjafuerte,
        title: const Text(
          'Don Chicho',
          style: TextStyle(
            color: AppColors.blancoletras,
            fontFamily: 'Roboto',
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            iconSize: 30,
            color: AppColors.blancoletras,
            onPressed: () {
              Scaffold.of(context).openDrawer();
            },
          ),
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: Icon(
                  esAdministrador
                      ? Icons
                            .assignment_outlined // 🔹 Icono de reportes
                      : Icons.notifications_none, // 🔹 Icono de notificaciones
                ),
                iconSize: 30,
                color: AppColors.blancoletras,
                onPressed: () async {
                  if (esAdministrador) {
                    // 🔹 Ir a pantalla de reportes
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ReportsScreen(),
                      ),
                    );
                  } else {
                    // 🔹 Ir a notificaciones
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const NotificacionesScreen(),
                      ),
                    );
                    await _verificarNotificaciones();
                  }
                },
              ),
              // 🔹 Mostrar indicador solo si no es admin y tiene notificaciones
              if (!esAdministrador && _tieneNotificaciones)
                Positioned(
                  right: 11,
                  top: 11,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: Colors.transparent,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset('assets/Fondo.png', fit: BoxFit.cover),
            ),
            ListView(
              padding: EdgeInsets.zero,
              children: [
                DrawerHeader(
                  decoration: BoxDecoration(
                    color: AppColors.fondoamarilloclaro.withOpacity(0.8),
                  ),
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Don Chicho',
                        style: TextStyle(
                          color: AppColors.azulletras,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Image.asset(
                        'assets/Logo.png',
                        height: 90,
                        fit: BoxFit.contain,
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 4, 12, 1),
                  child: Text(
                    'Cuenta',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.azulletras,
                    ),
                  ),
                ),
                const DrawerRole(),
                const SizedBox(height: 8),
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 4, 12, 0),
                  child: Text(
                    'Acerca de',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.azulletras,
                    ),
                  ),
                ),
                ListTile(
                  dense: true,
                  title: const Text(
                    'Preguntas frecuentes',
                    style: TextStyle(
                      color: AppColors.azulfuerte,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PreguntasFrecuentesScreen(),
                      ),
                    );
                  },
                  contentPadding: const EdgeInsets.symmetric(horizontal: 22),
                ),
                ListTile(
                  dense: true,
                  title: const Text(
                    'Ir a donchicho.mx',
                    style: TextStyle(
                      color: AppColors.azulfuerte,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  onTap: () async {
                    final Uri url = Uri.parse('https://donchicho.mx');
                    try {
                      if (!await launchUrl(
                        url,
                        mode: LaunchMode.externalApplication,
                      )) {
                        throw Exception('No se pudo abrir $url');
                      }
                    } catch (e) {
                      debugPrint('Error al abrir URL: $e');
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('No se pudo abrir la página.'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  contentPadding: const EdgeInsets.symmetric(horizontal: 22),
                ),
                ListTile(
                  dense: true,
                  title: const Text(
                    'Términos de uso',
                    style: TextStyle(
                      color: AppColors.azulfuerte,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const TerminosUsoScreen(),
                      ),
                    );
                  },
                  contentPadding: const EdgeInsets.symmetric(horizontal: 22),
                ),
                ListTile(
                  dense: true,
                  title: const Text(
                    'Políticas de privacidad',
                    style: TextStyle(
                      color: AppColors.azulfuerte,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PoliticasPrivacidadScreen(),
                      ),
                    );
                  },
                  contentPadding: const EdgeInsets.symmetric(horizontal: 22),
                ),
                const SizedBox(height: 8),
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 4, 12, 1),
                  child: Text(
                    'Sesión',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.azulletras,
                    ),
                  ),
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.logout,
                    color: AppColors.azulfuerte,
                  ),
                  title: const Text(
                    'Cerrar sesión',
                    style: TextStyle(
                      color: AppColors.azulfuerte,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  onTap: () async {
                    try {
                      await FirebaseAuth.instance.signOut();
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    } catch (e) {
                      debugPrint('Error al cerrar sesión: $e');
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Error al cerrar sesión')),
                      );
                    }
                  },
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                const SizedBox(height: 48),
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 2, 12, 12),
                  child: Text(
                    'Versión 1.0.0',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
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
            child: RefreshIndicator(
              color: AppColors.azulfuerte,
              backgroundColor: Colors.white,
              onRefresh: _cargarDatos,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                horizontal: 15.0,
                vertical: 16.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bienvenido (a)',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Roboto',
                          color: AppColors.azulletras,
                          shadows: [
                            Shadow(
                              offset: const Offset(0, 2),
                              blurRadius: 6,
                              color: Colors.black.withOpacity(0.25),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 0),
                      const Name(),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: 350,
                    height: 2,
                    decoration: BoxDecoration(
                      color: AppColors.amarillofuerte,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: 180,
                    height: 40,
                    alignment: Alignment.center,
                    child: Text(
                      'NIEVE DE GARRAFA & CAFÉ DON CHICHO',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto',
                        color: AppColors.azulletras,
                        shadows: [
                          Shadow(
                            offset: const Offset(0, 2),
                            blurRadius: 4,
                            color: Colors.black.withOpacity(0.20),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  CarouselSlider(
                    options: CarouselOptions(
                      height: 180,
                      autoPlay: true,
                      enlargeCenterPage: true,
                      viewportFraction: 0.95,
                      autoPlayInterval: const Duration(seconds: 6),
                      onPageChanged: (index, reason) {
                        setState(() {
                          _currentIndex = index;
                        });
                      },
                    ),
                    items: _imagenes.isNotEmpty
                        ? _imagenes.map((img) {
                            return Builder(
                              builder: (BuildContext context) {
                                return Stack(
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(15),
                                        image: const DecorationImage(
                                          image: AssetImage(
                                            'assets/FondoCard.png',
                                          ),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(15),
                                      child: CachedNetworkImage(
                                        imageUrl: img['url'] as String,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        height: double.infinity,
                                        placeholder: (context, url) =>
                                            Container(
                                              color: AppColors.naranjafuerte
                                                  .withOpacity(0.6),
                                            ),
                                        errorWidget: (context, url, error) =>
                                            Container(
                                              color: Colors.grey[300],
                                              child: const Center(
                                                child: Icon(Icons.error),
                                              ),
                                            ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            );
                          }).toList()
                        : carruselColores.map((color) {
                            return Builder(
                              builder: (BuildContext context) {
                                return Stack(
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(15),
                                        image: const DecorationImage(
                                          image: AssetImage(
                                            'assets/FondoCard.png',
                                          ),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(15),
                                        color: color.withOpacity(0.6),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(
                                              0.2,
                                            ),
                                            blurRadius: 6,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              },
                            );
                          }).toList(),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children:
                        (_imagenes.isNotEmpty ? _imagenes : carruselColores)
                            .asMap()
                            .entries
                            .map((entry) {
                              return GestureDetector(
                                onTap: () =>
                                    setState(() => _currentIndex = entry.key),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 6.0,
                                  ),
                                  height: 10.0,
                                  width: _currentIndex == entry.key
                                      ? 22.0
                                      : 10.0,
                                  decoration: BoxDecoration(
                                    color: _currentIndex == entry.key
                                        ? AppColors.naranjafuerte
                                        : AppColors.azulfuerte.withOpacity(0.4),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              );
                            })
                            .toList(),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    elevation: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(15),
                            topRight: Radius.circular(15),
                          ),
                          child: Image.asset(
                            'assets/ima_menu.png',
                            width: double.infinity,
                            fit: BoxFit.fitWidth,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.all(12.0),
                          child: Text(
                            'Conoce nuestro menú y disfruta de la delicia del café',
                            textAlign: TextAlign.left,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Roboto',
                              color: AppColors.azulfuerte,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 12.0,
                            top: 4.0,
                            bottom: 8.0,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: 140,
                              height: 40,
                              child: ElevatedButton(
                                onPressed: () async {
                                  final Uri url = Uri.parse(
                                    'https://donchicho.mx/menu.html',
                                  );
                                  try {
                                    await launchUrl(
                                      url,
                                      mode: LaunchMode.externalApplication,
                                    );
                                  } catch (e) {
                                    debugPrint('Error al abrir la URL: $e');
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.azulfuerte,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Ver menú',
                                  style: TextStyle(
                                    color: AppColors.blancoletras,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_publicaciones.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text(
                        'No hay publicaciones',
                        style: TextStyle(fontSize: 16),
                      ),
                    )
                  else
                    Column(
                      children: _publicaciones.map((e) {
                        final publicacion = e.value;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 15.0),
                          child: Card(
                            color: AppColors.blancoletras.withOpacity(0.9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 6,
                            shadowColor: Colors.black.withOpacity(0.8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(12),
                                    topRight: Radius.circular(12),
                                  ),
                                  child: AspectRatio(
                                    aspectRatio: 1,
                                    child: publicacion['imagenUrl'] != null
                                        ? CachedNetworkImage(
                                            imageUrl: publicacion['imagenUrl'],
                                            fit: BoxFit.cover,
                                            placeholder: (context, url) =>
                                                Container(
                                                  color: const Color(
                                                    0xFFD0E8F2,
                                                  ),
                                                ),
                                            errorWidget:
                                                (context, url, error) =>
                                                    Container(
                                                      color: Colors.grey[300],
                                                      child: const Center(
                                                        child: Icon(
                                                          Icons.error,
                                                        ),
                                                      ),
                                                    ),
                                          )
                                        : Container(
                                            color: const Color(0xFFD0E8F2),
                                          ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12.0,
                                    vertical: 8.0,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        publicacion['encabezado'] ?? '',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.azulfuerte,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        publicacion['descripcion'] ?? '',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Colors.black87,
                                        ),
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),
          ),
        ],
      ),
    );
  }
}
