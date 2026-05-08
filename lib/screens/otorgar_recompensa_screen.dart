import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../utils/colors.dart';
import '../firebase_helper.dart';
import '../utils/excel_helper.dart';
import 'package:permission_handler/permission_handler.dart';

class OtorgarRecompensaScreen extends StatefulWidget {
  const OtorgarRecompensaScreen({super.key});

  @override
  State<OtorgarRecompensaScreen> createState() =>
      _OtorgarRecompensaScreenState();
}

class _OtorgarRecompensaScreenState extends State<OtorgarRecompensaScreen> {
  String empleadoNombre = 'Empleado';

  List<Map<String, dynamic>> _recompensas = [];
  bool _cargando = true;
  bool _descargando = false;

  final TextEditingController _busquedaController = TextEditingController();
  String _textoBusqueda = '';
  String _filtroSeleccionado = 'General';
  int? _mesEspecifico;
  int? _anioEspecifico;

  @override
  void initState() {
    super.initState();
    _getEmpleadoNombre();
    _cargarRecompensas();
    _busquedaController.addListener(() {
      setState(() {
        _textoBusqueda = _busquedaController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  Future<void> _getEmpleadoNombre() async {
    final empleado = FirebaseAuth.instance.currentUser;
    if (empleado != null) {
      final data = await FirebaseHelper.getData('users/${empleado.uid}');
      if (data != null && data is Map) {
        final userData = Map<String, dynamic>.from(data);
        setState(() {
          empleadoNombre = userData['nombre']?.toString() ?? 'Empleado';
        });
      }
    }
  }

  Future<void> _cargarRecompensas() async {
    setState(() => _cargando = true);

    try {
      final results = await Future.wait([
        FirebaseHelper.getData('user_rewards'), // ✅ Nueva ruta
        FirebaseHelper.getData('users'),
      ]);

      final userRewardsData = results[0];
      final usersData = results[1];

      if (userRewardsData != null && userRewardsData is Map) {
        final Map<String, String> usuariosNombres = {};
        if (usersData != null && usersData is Map) {
          usersData.forEach((key, value) {
            if (value is Map && value['nombre'] != null) {
              usuariosNombres[key.toString()] = value['nombre'].toString();
            }
          });
        }

        List<Map<String, dynamic>> recompensasTemp = [];

        // ✅ Dos niveles: primero por uid, luego por rewardId
        for (var userEntry in userRewardsData.entries) {
          if (userEntry.value is! Map) continue;

          final userRewards = Map<dynamic, dynamic>.from(userEntry.value);

          for (var entry in userRewards.entries) {
            final rewardId = entry.key.toString();
            final reward = Map<String, dynamic>.from(entry.value);

            if (reward['estado']?.toString() != 'cobrado') continue;

            String nombreCliente = 'N/A';
            if (reward['uidUsuario'] != null) {
              nombreCliente = usuariosNombres[reward['uidUsuario']] ?? 'N/A';
            }

            String nombreEmpleado = 'N/A';
            if (reward['otorgadoPor'] != null) {
              nombreEmpleado = usuariosNombres[reward['otorgadoPor']] ?? 'N/A';
            }

            String fecha = 'N/A';
            String hora = 'N/A';

            if (reward['fechaCobro'] != null) {
              try {
                final dt = DateTime.parse(reward['fechaCobro'].toString());
                fecha = DateFormat('dd/MM/yyyy').format(dt);
                hora = DateFormat('HH:mm:ss').format(dt);
              } catch (e) {
                debugPrint('Error al parsear fecha: $e');
              }
            }

            recompensasTemp.add({
              'id': rewardId,
              'nombreProducto':
                  reward['nombreProducto']?.toString() ??
                  reward['nombre']?.toString() ??
                  'N/A',
              'cantidad': reward['cantidad'] ?? 1,
              'nombreCliente': nombreCliente,
              'nombreEmpleado': nombreEmpleado,
              'fecha': fecha,
              'hora': hora,
              'fechaCobroOriginal': reward['fechaCobro'],
            });
          }
        }

        recompensasTemp.sort((a, b) {
          try {
            if (a['fechaCobroOriginal'] == null) return 1;
            if (b['fechaCobroOriginal'] == null) return -1;
            final fechaA = DateTime.parse(a['fechaCobroOriginal']);
            final fechaB = DateTime.parse(b['fechaCobroOriginal']);
            return fechaB.compareTo(fechaA);
          } catch (e) {
            return 0;
          }
        });

        setState(() {
          _recompensas = recompensasTemp;
          _cargando = false;
        });
      } else {
        setState(() {
          _recompensas = [];
          _cargando = false;
        });
      }
    } catch (e) {
      debugPrint('Error al cargar recompensas: $e');
      setState(() {
        _recompensas = [];
        _cargando = false;
      });
    }
  }

  List<Map<String, dynamic>> _obtenerRecompensasFiltradas() {
    List<Map<String, dynamic>> recompensasFiltradas = _recompensas;

    if (_filtroSeleccionado != 'General') {
      final ahora = DateTime.now();
      recompensasFiltradas = recompensasFiltradas.where((recompensa) {
        if (recompensa['fechaCobroOriginal'] == null) return false;
        try {
          final fechaCobro = DateTime.parse(recompensa['fechaCobroOriginal']);
          switch (_filtroSeleccionado) {
            case 'Día':
              return fechaCobro.year == ahora.year &&
                  fechaCobro.month == ahora.month &&
                  fechaCobro.day == ahora.day;
            case 'Mes':
              return fechaCobro.year == ahora.year &&
                  fechaCobro.month == ahora.month;
            case 'Año':
              return fechaCobro.year == ahora.year;
            default:
              return true;
          }
        } catch (e) {
          return false;
        }
      }).toList();
    }

    if (_mesEspecifico != null && _anioEspecifico != null) {
      recompensasFiltradas = recompensasFiltradas.where((recompensa) {
        if (recompensa['fechaCobroOriginal'] == null) return false;
        try {
          final fechaCobro = DateTime.parse(recompensa['fechaCobroOriginal']);
          return fechaCobro.month == _mesEspecifico &&
              fechaCobro.year == _anioEspecifico;
        } catch (e) {
          return false;
        }
      }).toList();
    } else if (_anioEspecifico != null) {
      recompensasFiltradas = recompensasFiltradas.where((recompensa) {
        if (recompensa['fechaCobroOriginal'] == null) return false;
        try {
          final fechaCobro = DateTime.parse(recompensa['fechaCobroOriginal']);
          return fechaCobro.year == _anioEspecifico;
        } catch (e) {
          return false;
        }
      }).toList();
    }

    if (_textoBusqueda.isNotEmpty) {
      recompensasFiltradas = recompensasFiltradas.where((recompensa) {
        final cliente = recompensa['nombreCliente'].toString().toLowerCase();
        final empleado = recompensa['nombreEmpleado'].toString().toLowerCase();
        return cliente.contains(_textoBusqueda) ||
            empleado.contains(_textoBusqueda);
      }).toList();
    }

    return recompensasFiltradas;
  }

  Future<void> _mostrarDialogoDescarga() async {
    String? tipoReporte;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Descargar Reporte'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Selecciona el tipo de reporte que deseas descargar:',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: tipoReporte,
                      decoration: const InputDecoration(
                        labelText: 'Tipo de Reporte',
                        labelStyle: TextStyle(color: AppColors.azulfuerte),
                        border: OutlineInputBorder(
                          borderSide: BorderSide(color: AppColors.azulfuerte),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: AppColors.azulfuerte),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: AppColors.azulfuerte,
                            width: 2,
                          ),
                        ),
                      ),
                      dropdownColor: Colors.white,
                      style: const TextStyle(
                        color: AppColors.azulfuerte,
                        fontSize: 14,
                      ),
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        color: AppColors.azulfuerte,
                      ),
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(
                          value: 'actual',
                          child: Text(
                            'Reporte Actual (con filtros)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'completo',
                          child: Text(
                            'Reporte Completo (todas las recompensas)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: (valor) {
                        setDialogState(() {
                          tipoReporte = valor;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.azulfuerte,
                  ),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: tipoReporte == null
                      ? null
                      : () {
                          Navigator.pop(context);
                          _descargarReporteExcel(tipoReporte!);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.azulfuerte,
                    foregroundColor: AppColors.blancoletras,
                  ),
                  child: const Text('Descargar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _descargarReporteExcel(String tipoReporte) async {
    setState(() => _descargando = true);

    try {
      final tienePermisos = await ExcelHelper.solicitarPermisos();

      if (!tienePermisos) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Permiso de almacenamiento denegado'),
              backgroundColor: Colors.red,
              action: SnackBarAction(
                label: 'Configuración',
                textColor: Colors.white,
                onPressed: () => openAppSettings(),
              ),
            ),
          );
        }
        setState(() => _descargando = false);
        return;
      }

      final datos = tipoReporte == 'actual'
          ? _obtenerRecompensasFiltradas()
          : _recompensas;

      if (datos.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No hay datos para descargar'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        setState(() => _descargando = false);
        return;
      }

      final file = await ExcelHelper.crearExcelRecompensas(datos, tipoReporte);

      if (file == null) {
        throw Exception('No se pudo crear el archivo Excel');
      }

      if (mounted) {
        final rutaCorta = file.path.contains('Download')
            ? 'Carpeta Descargas'
            : file.path.split('/').last;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reporte guardado en: $rutaCorta'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 15),
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error al descargar reporte: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al generar reporte: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _descargando = false);
    }
  }

  Future<void> _mostrarSelectorMes() async {
    final ahora = DateTime.now();
    int? anioSeleccionado = _anioEspecifico ?? ahora.year;
    int? mesSeleccionado = _mesEspecifico;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Seleccionar Mes'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    value: anioSeleccionado,
                    decoration: const InputDecoration(
                      labelText: 'Año',
                      labelStyle: TextStyle(color: AppColors.azulfuerte),
                      border: OutlineInputBorder(
                        borderSide: BorderSide(color: AppColors.azulfuerte),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: AppColors.azulfuerte),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: AppColors.azulfuerte,
                          width: 2,
                        ),
                      ),
                    ),
                    dropdownColor: Colors.white,
                    style: const TextStyle(
                      color: AppColors.azulfuerte,
                      fontSize: 16,
                    ),
                    icon: const Icon(
                      Icons.arrow_drop_down,
                      color: AppColors.azulfuerte,
                    ),
                    items: List.generate(10, (index) {
                      final anio = ahora.year - index;
                      return DropdownMenuItem(
                        value: anio,
                        child: Text(anio.toString()),
                      );
                    }),
                    onChanged: (valor) {
                      setDialogState(() => anioSeleccionado = valor);
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    value: mesSeleccionado,
                    decoration: const InputDecoration(
                      labelText: 'Mes',
                      labelStyle: TextStyle(color: AppColors.azulfuerte),
                      border: OutlineInputBorder(
                        borderSide: BorderSide(color: AppColors.azulfuerte),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: AppColors.azulfuerte),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: AppColors.azulfuerte,
                          width: 2,
                        ),
                      ),
                    ),
                    dropdownColor: Colors.white,
                    style: const TextStyle(
                      color: AppColors.azulfuerte,
                      fontSize: 16,
                    ),
                    icon: const Icon(
                      Icons.arrow_drop_down,
                      color: AppColors.azulfuerte,
                    ),
                    items: List.generate(12, (index) {
                      final mes = index + 1;
                      final nombreMes = DateFormat.MMMM(
                        'es',
                      ).format(DateTime(2000, mes));
                      return DropdownMenuItem(
                        value: mes,
                        child: Text(nombreMes),
                      );
                    }),
                    onChanged: (valor) {
                      setDialogState(() => mesSeleccionado = valor);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.azulfuerte,
                  ),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _anioEspecifico = anioSeleccionado;
                      _mesEspecifico = mesSeleccionado;
                      _filtroSeleccionado = 'General';
                    });
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.azulfuerte,
                    foregroundColor: AppColors.blancoletras,
                  ),
                  child: const Text('Aplicar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _mostrarSelectorAnio() async {
    final ahora = DateTime.now();
    int? anioSeleccionado = _anioEspecifico ?? ahora.year;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Seleccionar Año'),
              content: DropdownButtonFormField<int>(
                value: anioSeleccionado,
                decoration: const InputDecoration(
                  labelText: 'Año',
                  labelStyle: TextStyle(color: AppColors.azulfuerte),
                  border: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.azulfuerte),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.azulfuerte),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: AppColors.azulfuerte,
                      width: 2,
                    ),
                  ),
                ),
                dropdownColor: Colors.white,
                style: const TextStyle(
                  color: AppColors.azulfuerte,
                  fontSize: 16,
                ),
                icon: const Icon(
                  Icons.arrow_drop_down,
                  color: AppColors.azulfuerte,
                ),
                items: List.generate(10, (index) {
                  final anio = ahora.year - index;
                  return DropdownMenuItem(
                    value: anio,
                    child: Text(anio.toString()),
                  );
                }),
                onChanged: (valor) {
                  setDialogState(() => anioSeleccionado = valor);
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.azulfuerte,
                  ),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _anioEspecifico = anioSeleccionado;
                      _mesEspecifico = null;
                      _filtroSeleccionado = 'General';
                    });
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.azulfuerte,
                    foregroundColor: AppColors.blancoletras,
                  ),
                  child: const Text('Aplicar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _limpiarFiltrosEspecificos() {
    setState(() {
      _mesEspecifico = null;
      _anioEspecifico = null;
    });
  }

  Widget _botonFiltro(String texto) {
    final bool seleccionado = _filtroSeleccionado == texto;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: ElevatedButton(
          onPressed: () {
            setState(() => _filtroSeleccionado = texto);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: seleccionado
                ? AppColors.naranjafuerte
                : AppColors.blancoletras,
            foregroundColor: seleccionado
                ? AppColors.blancoletras
                : AppColors.azulfuerte,
            elevation: seleccionado ? 6 : 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(
                color: seleccionado
                    ? AppColors.naranjafuerte
                    : AppColors.azulfuerte.withOpacity(0.5),
                width: 2,
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
          child: Text(
            texto,
            style: TextStyle(
              fontWeight: seleccionado ? FontWeight.bold : FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardFromReward(Map<String, dynamic> recompensa) {
    final int cantidad = recompensa['cantidad'] ?? 1;
    return Card(
      elevation: 6,
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      color: Colors.white.withOpacity(0.85),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Recompensa entregada',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.azulfuerte,
                    ),
                  ),
                ),
                const Icon(Icons.check_circle, size: 32, color: Colors.green),
              ],
            ),
            const Divider(height: 16, thickness: 1),
            const SizedBox(height: 4),
            _buildInfoRow(Icons.person, 'Cliente', recompensa['nombreCliente']),
            const SizedBox(height: 8),
            _buildInfoRow(
              Icons.badge,
              'Otorgada por',
              recompensa['nombreEmpleado'],
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              Icons.card_giftcard,
              'Producto',
              '$cantidad x ${recompensa['nombreProducto']}',
            ),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.calendar_today, 'Fecha', recompensa['fecha']),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.access_time, 'Hora', recompensa['hora']),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.azulclaro),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.azulfuerte,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final recompensasFiltradas = _obtenerRecompensasFiltradas();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Recompensas',
          style: TextStyle(
            color: AppColors.blancoletras,
            fontFamily: 'Roboto',
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        backgroundColor: AppColors.naranjafuerte,
        iconTheme: const IconThemeData(color: AppColors.blancoletras),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            color: AppColors.blancoletras,
            tooltip: 'Descargar reporte',
            onPressed: _descargando || _cargando
                ? null
                : _mostrarDialogoDescarga,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            color: AppColors.blancoletras,
            tooltip: 'Recargar datos',
            onPressed: _cargando
                ? null
                : () async {
                    await _cargarRecompensas();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Datos actualizados'),
                          duration: Duration(seconds: 2),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list, color: AppColors.blancoletras),
            onSelected: (value) {
              if (value == 'mes') {
                _mostrarSelectorMes();
              } else if (value == 'anio') {
                _mostrarSelectorAnio();
              } else if (value == 'limpiar') {
                _limpiarFiltrosEspecificos();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'mes',
                child: Row(
                  children: [
                    Icon(Icons.calendar_month, color: AppColors.azulfuerte),
                    SizedBox(width: 8),
                    Text('Mes específico'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'anio',
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, color: AppColors.azulfuerte),
                    SizedBox(width: 8),
                    Text('Año específico'),
                  ],
                ),
              ),
              if (_mesEspecifico != null || _anioEspecifico != null)
                const PopupMenuItem(
                  value: 'limpiar',
                  child: Row(
                    children: [
                      Icon(Icons.clear, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Limpiar filtros'),
                    ],
                  ),
                ),
            ],
          ),
        ],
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
          if (_descargando)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.naranjafuerte),
                    SizedBox(height: 16),
                    Text(
                      'Generando reporte...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Column(
                  children: [
                    TextField(
                      controller: _busquedaController,
                      decoration: InputDecoration(
                        hintText: 'Buscar por cliente o colaborador...',
                        prefixIcon: const Icon(
                          Icons.search,
                          color: AppColors.azulfuerte,
                        ),
                        suffixIcon: _textoBusqueda.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.clear,
                                  color: AppColors.azulfuerte,
                                ),
                                onPressed: () => _busquedaController.clear(),
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.9),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: AppColors.azulfuerte.withOpacity(0.3),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: AppColors.azulfuerte.withOpacity(0.3),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.naranjafuerte,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _botonFiltro('General'),
                        _botonFiltro('Día'),
                        _botonFiltro('Mes'),
                        _botonFiltro('Año'),
                      ],
                    ),
                    if (_mesEspecifico != null || _anioEspecifico != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.naranjafuerte.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.naranjafuerte),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.filter_alt,
                              size: 18,
                              color: AppColors.naranjafuerte,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _mesEspecifico != null
                                    ? 'Filtrado: ${DateFormat.MMMM('es').format(DateTime(2000, _mesEspecifico!))} $_anioEspecifico'
                                    : 'Filtrado: Año $_anioEspecifico',
                                style: const TextStyle(
                                  color: AppColors.azulfuerte,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.close,
                                size: 18,
                                color: AppColors.azulfuerte,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: _limpiarFiltrosEspecificos,
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 420,
                      child: _cargando
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.naranjafuerte,
                              ),
                            )
                          : recompensasFiltradas.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.inbox_outlined,
                                    size: 80,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No hay recompensas cobradas',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.only(bottom: 8),
                              itemCount: recompensasFiltradas.length,
                              itemBuilder: (context, index) {
                                return _buildCardFromReward(
                                  recompensasFiltradas[index],
                                );
                              },
                            ),
                    ),
                    if (!_cargando && recompensasFiltradas.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Card(
                          color: AppColors.azulfuerte.withOpacity(0.9),
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.card_giftcard,
                                  color: AppColors.blancoletras,
                                  size: 28,
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  children: [
                                    const Text(
                                      'Total Recompensas',
                                      style: TextStyle(
                                        color: AppColors.blancoletras,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${recompensasFiltradas.length}',
                                      style: const TextStyle(
                                        color: AppColors.blancoletras,
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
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
