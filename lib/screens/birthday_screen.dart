import 'package:flutter/material.dart';
import '../utils/colors.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:cloud_functions/cloud_functions.dart';

class BirthdayScreen extends StatefulWidget {
  const BirthdayScreen({super.key});

  @override
  State<BirthdayScreen> createState() => _BirthdayScreenState();
}

class _BirthdayScreenState extends State<BirthdayScreen> {
  String _filtro = 'todos';
  int? _mesSeleccionado;
  final Set<String> _uidsConCuponEnviado = {};
  bool _enviando = false;
  late Future<Map<String, dynamic>> _futureCumpleaneros;

  @override
  void initState() {
    super.initState();
    debugPrint('🟡 BirthdayScreen: initState ejecutado');
    _futureCumpleaneros = _obtenerCumpleaneros();
  }

  Future<Map<String, dynamic>> _obtenerCumpleaneros() async {
    debugPrint('🔥 Flutter: llamando a Cloud Function obtenerCumpleanerosHoy...');
    try {
      final callable = FirebaseFunctions.instance.httpsCallable(
        'obtenerCumpleanerosHoy',
      );
      final result = await callable.call();
      debugPrint('✅ Flutter: respuesta recibida de Cloud Function');
      debugPrint('📦 Data: ${result.data}');
      return Map<String, dynamic>.from(result.data);
    } catch (e) {
      debugPrint('❌ Flutter: error al llamar Cloud Function: $e');
      rethrow;
    }
  }

  void _recargar() {
    debugPrint('🔄 Flutter: recargando datos...');
    setState(() {
      _futureCumpleaneros = _obtenerCumpleaneros();
    });
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('🏗️ Flutter: build() ejecutado, filtro=$_filtro');
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.naranjafuerte,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Cumpleaños',
              style: TextStyle(
                color: AppColors.blancoletras,
                fontFamily: 'Roboto',
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.filter_alt, color: Colors.white),
              onSelected: (value) async {
                if (value == 'mes_especifico') {
                  await _seleccionarMes(context);
                } else {
                  setState(() {
                    _filtro = value;
                    _mesSeleccionado = null;
                  });
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'mes', child: Text('Mes actual')),
                const PopupMenuItem(
                  value: 'todos',
                  child: Text('Todos ordenados'),
                ),
                const PopupMenuItem(
                  value: 'mes_especifico',
                  child: Text('Mes específico'),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: 0.5,
            child: Image.asset('assets/Fondo.png', fit: BoxFit.cover),
          ),
          FutureBuilder<Map<String, dynamic>>(
            future: _futureCumpleaneros,
            builder: (context, snapshot) {
              debugPrint('📊 FutureBuilder state: ${snapshot.connectionState}');
              if (snapshot.hasError) {
                debugPrint('❌ FutureBuilder error: ${snapshot.error}');
              }
              if (snapshot.hasData) {
                debugPrint('📋 FutureBuilder data keys: ${snapshot.data?.keys}');
                debugPrint(
                  '🎂 esHoy en lista: ${(snapshot.data?['todos'] as List?)?.where((u) => u['esHoy'] == true).map((u) => u['nombre']).toList()}',
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.naranjafuerte,
                  ),
                );
              }

              if (snapshot.hasError) {
                final error = snapshot.error;
                String mensaje = 'Error al cargar los cumpleaños';
                bool esConexion = false;

                if (error is FirebaseFunctionsException) {
                  if (error.code == 'unauthenticated') {
                    mensaje = 'No se pudo verificar la sesión';
                    esConexion = true;
                  }
                }

                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          esConexion ? Icons.wifi_off : Icons.error_outline,
                          size: 60,
                          color: AppColors.naranjafuerte,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          mensaje,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.azulfuerte,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.naranjafuerte,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.refresh, color: Colors.white),
                          label: const Text(
                            'Reintentar',
                            style: TextStyle(color: Colors.white),
                          ),
                          onPressed: _recargar,
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (!snapshot.hasData) {
                return const Center(
                  child: Text(
                    'No hay usuarios registrados',
                    style: TextStyle(
                      color: AppColors.azulfuerte,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }

              final data = snapshot.data!;
              final List<dynamic> rawTodos = data['todos'] ?? [];
              final int mesActual = data['mesActual'] ?? DateTime.now().month;

              List<Map<String, dynamic>> usuariosFiltrados = rawTodos
                  .map((u) => Map<String, dynamic>.from(u))
                  .toList();

              if (_filtro == 'mes') {
                usuariosFiltrados = usuariosFiltrados
                    .where((u) => u['mes'] == mesActual)
                    .toList();
              } else if (_filtro == 'mes_especifico' &&
                  _mesSeleccionado != null) {
                usuariosFiltrados = usuariosFiltrados
                    .where((u) => u['mes'] == _mesSeleccionado)
                    .toList();
              }

              final List<Map<String, dynamic>> listaFinal = List.unmodifiable(
                usuariosFiltrados,
              );

              if (listaFinal.isEmpty) {
                return const Center(
                  child: Text(
                    'No hay cumpleaños para mostrar',
                    style: TextStyle(
                      color: AppColors.azulfuerte,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }

              return SafeArea(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  itemCount: listaFinal.length,
                  itemBuilder: (context, index) {
                    final usuario = listaFinal[index];
                    final esHoy = usuario['esHoy'] == true;
                    final cumpleStr = usuario['cumpleaños'] as String;
                    final partes = cumpleStr.split('/');
                    final mes =
                        int.tryParse(partes.length > 1 ? partes[1] : '1') ?? 1;
                    final mesNombre = toBeginningOfSentenceCase(
                      DateFormat.MMMM('es_ES').format(DateTime(2000, mes)),
                    );

                    if (esHoy) {
                      final yaTieneCupon = _uidsConCuponEnviado.contains(
                        usuario['uid'],
                      );
                      final botonDeshabilitado = yaTieneCupon || _enviando;

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        elevation: 8,
                        color: AppColors.naranjafuerte.withOpacity(0.95),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.celebration,
                                    color: Colors.white,
                                    size: 30,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      '¡Hoy es el cumpleaños de ${usuario['nombre']}! 🎂',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: botonDeshabilitado
                                      ? Colors.grey
                                      : Colors.green,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: _enviando && !yaTieneCupon
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const FaIcon(
                                        FontAwesomeIcons.whatsapp,
                                        color: Colors.white,
                                      ),
                                label: Text(
                                  yaTieneCupon
                                      ? 'Cupón ya enviado'
                                      : _enviando
                                      ? 'Enviando...'
                                      : 'Mandar felicitación',
                                  style: const TextStyle(color: Colors.white),
                                ),
                                onPressed: botonDeshabilitado
                                    ? null
                                    : () {
                                        _mandarFelicitacionWhatsApp(
                                          usuario['telefono'],
                                          usuario['nombre'],
                                          usuario['uid'],
                                        );
                                      },
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      elevation: 6,
                      color: Colors.white.withOpacity(0.9),
                      child: ListTile(
                        leading: const Icon(
                          Icons.cake,
                          color: AppColors.naranjafuerte,
                          size: 30,
                        ),
                        title: Text(
                          usuario['nombre'],
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.azulfuerte,
                          ),
                        ),
                        subtitle: Text(
                          'Cumpleaños: ${usuario['cumpleaños']}  ($mesNombre)',
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.azulletras,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _mandarFelicitacionWhatsApp(
    String telefono,
    String nombre,
    String uid,
  ) async {
    if (_enviando) return;
    setState(() => _enviando = true);

    try {
      final callable = FirebaseFunctions.instance.httpsCallable(
        'generarCuponCumpleanos',
      );
      final result = await callable.call({'uid': uid});

      if (result.data['success'] == true) {
        setState(() => _uidsConCuponEnviado.add(uid));

        final mensaje = Uri.encodeComponent(
          '🎉 ¡Feliz cumpleaños, $nombre! 🎂☕\n\n'
          'Todo el equipo de *DonChicho* te desea un día increíble lleno de sonrisas, abrazos y tu bebida favorita. 🍫🥤\n\n'
          '🎁 ¡Por ser tu cumpleaños, tienes una SORPRESA ESPECIAL! 🎁\n'
          'Puedes pasar a nuestra sucursal a recogerla con la INE o documento de identidad o si prefieres, podemos enviártela a domicilio.\n\n'
          '¡Que este nuevo año de vida esté lleno de alegría, momentos especiales y muchas sorpresas! 🎈✨',
        );
        final url = 'https://wa.me/$telefono?text=$mensaje';

        if (await canLaunchUrl(Uri.parse(url))) {
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('✅ Cupón creado y mensaje enviado a $nombre'),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      }
    } on FirebaseFunctionsException catch (e) {
      String mensaje = 'Error al crear el cupón';

      if (e.code == 'already-exists') {
        mensaje = '⚠️ Ya se generó un cupón para $nombre este año';
        setState(() => _uidsConCuponEnviado.add(uid));
      } else if (e.code == 'failed-precondition') {
        mensaje = '❌ Hoy no es el cumpleaños de $nombre';
      } else if (e.code == 'unauthenticated') {
        mensaje = '❌ Usuario no autenticado';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(mensaje),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _seleccionarMes(BuildContext context) async {
    final meses = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];

    int? mesSeleccionadoTemp = _mesSeleccionado;

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: const Text(
            'Selecciona un mes',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.azulfuerte,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: meses.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(meses[index]),
                  onTap: () {
                    mesSeleccionadoTemp = index + 1;
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        );
      },
    );

    if (mesSeleccionadoTemp != null) {
      setState(() {
        _filtro = 'mes_especifico';
        _mesSeleccionado = mesSeleccionadoTemp;
      });
    }
  }
}
