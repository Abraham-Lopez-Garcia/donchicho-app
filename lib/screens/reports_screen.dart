import 'package:flutter/material.dart';
import '../utils/colors.dart';
import '../firebase_helper.dart';
import '../utils/excel_helper.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _filtroSeleccionado = 'General';
  List<Map<String, dynamic>> _ventas = [];
  bool _cargando = true;
  bool _descargando = false;

  final TextEditingController _busquedaController = TextEditingController();
  String _textoBusqueda = '';
  int? _mesEspecifico;
  int? _anioEspecifico;

  @override
  void initState() {
    super.initState();
    _cargarVentas();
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

  Future<void> _cargarVentas() async {
    setState(() {
      _cargando = true;
    });

    try {
      final results = await Future.wait([
        FirebaseHelper.getData('ventas'),
        FirebaseHelper.getData('users'),
        FirebaseHelper.getData('qrs'),
      ]);

      final ventasData = results[0];
      final usersData = results[1];
      final qrsData = results[2];

      if (ventasData != null && ventasData is Map) {
        final Map<String, String> usuariosNombres = {};
        if (usersData != null && usersData is Map) {
          usersData.forEach((key, value) {
            if (value is Map && value['nombre'] != null) {
              usuariosNombres[key.toString()] = value['nombre'].toString();
            }
          });
        }

        final Map<String, Map<String, dynamic>> qrsMap = {};
        if (qrsData != null && qrsData is Map) {
          qrsData.forEach((key, value) {
            if (value is Map) {
              qrsMap[key.toString()] = Map<String, dynamic>.from(value);
            }
          });
        }

        List<Map<String, dynamic>> ventasTemp = [];

        for (var entry in ventasData.entries) {
          final ventaId = entry.key.toString();
          final venta = Map<String, dynamic>.from(entry.value);

          String nombreColaborador = 'N/A';
          if (venta['idColaborador'] != null) {
            nombreColaborador =
                usuariosNombres[venta['idColaborador']] ?? 'N/A';
          }

          String estadoQr = 'N/A';
          String nombreCliente = 'N/A';
          String folio = venta['folio']?.toString() ?? 'N/A';

          if (venta['qrId'] != null) {
            final qrData = qrsMap[venta['qrId']];

            if (qrData != null) {
              if (qrData['cancelado'] == true) {
                estadoQr = 'Cancelado';
              } else if (qrData['used'] == true) {
                estadoQr = 'Cobrado';
              } else {
                estadoQr = 'Pendiente';
              }

              if (qrData['idCliente'] != null) {
                nombreCliente = usuariosNombres[qrData['idCliente']] ?? 'N/A';
              }
            }
          }

          String fecha = 'N/A';
          String hora = 'N/A';

          if (venta['fechaHora'] != null) {
            try {
              final fechaHoraStr = venta['fechaHora'].toString();
              final dt = DateTime.parse(fechaHoraStr);
              fecha = DateFormat('dd/MM/yyyy').format(dt);
              hora = DateFormat('HH:mm:ss').format(dt);
            } catch (e) {
              debugPrint('Error al parsear fecha: $e');
            }
          }

          ventasTemp.add({
            'id': ventaId,
            'folio': folio,
            'monto': venta['montoVenta']?.toString() ?? '0',
            'colaborador': nombreColaborador,
            'estadoQr': estadoQr,
            'cliente': nombreCliente,
            'fecha': fecha,
            'hora': hora,
            'fechaHoraOriginal': venta['fechaHora'],
            'qrId': venta['qrId'],
          });
        }

        ventasTemp.sort((a, b) {
          try {
            if (a['fechaHoraOriginal'] == null) return 1;
            if (b['fechaHoraOriginal'] == null) return -1;

            final fechaA = DateTime.parse(a['fechaHoraOriginal']);
            final fechaB = DateTime.parse(b['fechaHoraOriginal']);

            return fechaB.compareTo(fechaA);
          } catch (e) {
            debugPrint('Error al ordenar fechas: $e');
            return 0;
          }
        });

        setState(() {
          _ventas = ventasTemp;
          _cargando = false;
        });
      } else {
        setState(() {
          _ventas = [];
          _cargando = false;
        });
      }
    } catch (e) {
      debugPrint('Error al cargar ventas: $e');
      setState(() {
        _ventas = [];
        _cargando = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al cargar las ventas'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> _obtenerVentasFiltradas() {
    List<Map<String, dynamic>> ventasFiltradas = _ventas;

    if (_filtroSeleccionado != 'General') {
      final ahora = DateTime.now();

      ventasFiltradas = ventasFiltradas.where((venta) {
        if (venta['fechaHoraOriginal'] == null) return false;

        try {
          final fechaVenta = DateTime.parse(venta['fechaHoraOriginal']);

          switch (_filtroSeleccionado) {
            case 'Día':
              return fechaVenta.year == ahora.year &&
                  fechaVenta.month == ahora.month &&
                  fechaVenta.day == ahora.day;

            case 'Mes':
              return fechaVenta.year == ahora.year &&
                  fechaVenta.month == ahora.month;

            case 'Año':
              return fechaVenta.year == ahora.year;

            default:
              return true;
          }
        } catch (e) {
          return false;
        }
      }).toList();
    }

    if (_mesEspecifico != null && _anioEspecifico != null) {
      ventasFiltradas = ventasFiltradas.where((venta) {
        if (venta['fechaHoraOriginal'] == null) return false;

        try {
          final fechaVenta = DateTime.parse(venta['fechaHoraOriginal']);
          return fechaVenta.month == _mesEspecifico &&
              fechaVenta.year == _anioEspecifico;
        } catch (e) {
          return false;
        }
      }).toList();
    } else if (_anioEspecifico != null) {
      ventasFiltradas = ventasFiltradas.where((venta) {
        if (venta['fechaHoraOriginal'] == null) return false;

        try {
          final fechaVenta = DateTime.parse(venta['fechaHoraOriginal']);
          return fechaVenta.year == _anioEspecifico;
        } catch (e) {
          return false;
        }
      }).toList();
    }

    if (_textoBusqueda.isNotEmpty) {
      ventasFiltradas = ventasFiltradas.where((venta) {
        final colaborador = venta['colaborador'].toString().toLowerCase();
        final cliente = venta['cliente'].toString().toLowerCase();

        return colaborador.contains(_textoBusqueda) ||
            cliente.contains(_textoBusqueda);
      }).toList();
    }

    return ventasFiltradas;
  }

  Future<void> _confirmarCancelacionQr(Map<String, dynamic> venta) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar QR'),
        content: const Text(
          '¿Estás seguro de cancelar este QR?\n\n'
          'Esta acción NO cobra puntos y el QR quedará inutilizable.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'No',
              style: TextStyle(
                color: AppColors.azulfuerte,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.azulfuerte,
            ),
            onPressed: () async {
              Navigator.pop(context);
              await _cancelarQr(venta['qrId']);
            },
            child: const Text(
              'Sí, cancelar',
              style: TextStyle(
                color: AppColors.blancoletras,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelarQr(String qrId) async {
    try {
      await FirebaseHelper.updateData('qrs/$qrId', {
        'cancelado': true,
        'estado': 'cancelado',
        'used': false,
        'fechaCancelacion': DateTime.now().toIso8601String(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('QR cancelado correctamente'),
            backgroundColor: Colors.orange,
          ),
        );
      }

      await _cargarVentas();
    } catch (e) {
      debugPrint('Error al cancelar QR: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al cancelar el QR'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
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
                            'Reporte Completo (todas las ventas)',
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
          ? _obtenerVentasFiltradas()
          : _ventas;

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

      final file = await ExcelHelper.crearExcelVentas(datos, tipoReporte);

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

  String _calcularMontoTotal(List<Map<String, dynamic>> ventas) {
    double total = 0.0;
    for (var venta in ventas) {
      // ✅ Solo suma Pendientes y Cobrados, ignora Cancelados
      if (venta['estadoQr'] == 'Cancelado') continue;
      try {
        total += double.parse(venta['monto']);
      } catch (e) {
        // Ignorar
      }
    }
    return total.toStringAsFixed(2);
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

  @override
  Widget build(BuildContext context) {
    final ventasFiltradas = _obtenerVentasFiltradas();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.naranjafuerte,
        title: const Text(
          'Reportes',
          style: TextStyle(
            color: AppColors.blancoletras,
            fontFamily: 'Roboto',
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          color: AppColors.blancoletras,
          onPressed: () => Navigator.pop(context),
        ),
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
                    await _cargarVentas();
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
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _busquedaController,
                      decoration: InputDecoration(
                        hintText: 'Buscar por colaborador o cliente...',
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
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _botonFiltro('General'),
                        _botonFiltro('Día'),
                        _botonFiltro('Mes'),
                        _botonFiltro('Año'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_mesEspecifico != null || _anioEspecifico != null)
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
                    const SizedBox(height: 12),
                    Text(
                      'Ventas - $_filtroSeleccionado',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.azulfuerte,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 400,
                      child: _cargando
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.naranjafuerte,
                              ),
                            )
                          : ventasFiltradas.isEmpty
                          ? Center(
                              child: Text(
                                'No hay ventas para mostrar',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                ),
                              ),
                            )
                          : Card(
                              elevation: 4,
                              color: Colors.white.withOpacity(0.95),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final anchoDisponible =
                                      constraints.maxWidth - 24;
                                  final anchoID = anchoDisponible * 0.12;
                                  final anchoFolio = anchoDisponible * 0.12;
                                  final anchoMonto = anchoDisponible * 0.12;
                                  final anchoColaborador =
                                      anchoDisponible * 0.18;
                                  final anchoEstado = anchoDisponible * 0.15;
                                  final anchoCliente = anchoDisponible * 0.18;
                                  final anchoFecha = anchoDisponible * 0.13;
                                  final anchoHora = anchoDisponible * 0.12;

                                  return SingleChildScrollView(
                                    scrollDirection: Axis.vertical,
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: DataTable(
                                        headingRowColor:
                                            MaterialStateProperty.all(
                                              AppColors.naranjafuerte
                                                  .withOpacity(0.8),
                                            ),
                                        columnSpacing: 8,
                                        horizontalMargin: 12,
                                        dataRowHeight: 56,
                                        headingTextStyle: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.blancoletras,
                                          fontSize: 12,
                                        ),
                                        dataTextStyle: const TextStyle(
                                          color: AppColors.azulfuerte,
                                          fontSize: 11,
                                        ),
                                        columns: [
                                          DataColumn(
                                            label: SizedBox(
                                              width: anchoID,
                                              child: const Text('ID'),
                                            ),
                                          ),
                                          DataColumn(
                                            label: SizedBox(
                                              width: anchoFolio,
                                              child: const Text('Folio'),
                                            ),
                                          ),
                                          DataColumn(
                                            label: SizedBox(
                                              width: anchoMonto,
                                              child: const Text('Monto'),
                                            ),
                                            numeric: true,
                                          ),
                                          DataColumn(
                                            label: SizedBox(
                                              width: anchoColaborador,
                                              child: const Text('Colaborador'),
                                            ),
                                          ),
                                          DataColumn(
                                            label: SizedBox(
                                              width: anchoEstado,
                                              child: const Text('Estado'),
                                            ),
                                          ),
                                          DataColumn(
                                            label: SizedBox(
                                              width: anchoCliente,
                                              child: const Text('Cliente'),
                                            ),
                                          ),
                                          DataColumn(
                                            label: SizedBox(
                                              width: anchoFecha,
                                              child: const Text('Fecha'),
                                            ),
                                          ),
                                          DataColumn(
                                            label: SizedBox(
                                              width: anchoHora,
                                              child: const Text('Hora'),
                                            ),
                                          ),
                                        ],
                                        rows: ventasFiltradas.map((venta) {
                                          return DataRow(
                                            onLongPress:
                                                venta['estadoQr'] == 'Pendiente'
                                                ? () => _confirmarCancelacionQr(
                                                    venta,
                                                  )
                                                : null,
                                            cells: [
                                              DataCell(
                                                SizedBox(
                                                  width: anchoID,
                                                  child: Text(
                                                    venta['id'].length > 10
                                                        ? '${venta['id'].substring(0, 10)}...'
                                                        : venta['id'],
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                SizedBox(
                                                  width: anchoFolio,
                                                  child: Text(
                                                    (venta['folio'] != null &&
                                                            venta['folio']
                                                                .toString()
                                                                .trim()
                                                                .isNotEmpty)
                                                        ? venta['folio']
                                                              .toString()
                                                        : 'N/A',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                SizedBox(
                                                  width: anchoMonto,
                                                  child: Text(
                                                    '\$${venta['monto']}',
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                SizedBox(
                                                  width: anchoColaborador,
                                                  child: Text(
                                                    venta['colaborador'],
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                SizedBox(
                                                  width: anchoEstado,
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 6,
                                                          vertical: 3,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          venta['estadoQr'] ==
                                                              'Cobrado'
                                                          ? Colors.green
                                                                .withOpacity(
                                                                  0.2,
                                                                )
                                                          : venta['estadoQr'] ==
                                                                'Cancelado'
                                                          ? Colors.red
                                                                .withOpacity(
                                                                  0.2,
                                                                )
                                                          : Colors.orange
                                                                .withOpacity(
                                                                  0.2,
                                                                ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                      border: Border.all(
                                                        color:
                                                            venta['estadoQr'] ==
                                                                'Cobrado'
                                                            ? Colors.green
                                                            : venta['estadoQr'] ==
                                                                  'Cancelado'
                                                            ? Colors.red
                                                            : Colors.orange,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      venta['estadoQr'],
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 11,
                                                        color:
                                                            venta['estadoQr'] ==
                                                                'Cobrado'
                                                            ? Colors.green[800]
                                                            : venta['estadoQr'] ==
                                                                  'Cancelado'
                                                            ? Colors.red[800]
                                                            : Colors
                                                                  .orange[800],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                SizedBox(
                                                  width: anchoCliente,
                                                  child: Text(
                                                    venta['cliente'],
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                SizedBox(
                                                  width: anchoFecha,
                                                  child: Text(venta['fecha']),
                                                ),
                                              ),
                                              DataCell(
                                                SizedBox(
                                                  width: anchoHora,
                                                  child: Text(venta['hora']),
                                                ),
                                              ),
                                            ],
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),
                    if (ventasFiltradas.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Card(
                          color: AppColors.azulfuerte.withOpacity(0.9),
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text(
                                        'Total Ventas',
                                        style: TextStyle(
                                          color: AppColors.blancoletras,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${ventasFiltradas.length}',
                                        style: const TextStyle(
                                          color: AppColors.blancoletras,
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 2,
                                  height: 40,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  color: AppColors.blancoletras.withOpacity(
                                    0.5,
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text(
                                        'Monto Total',
                                        style: TextStyle(
                                          color: AppColors.blancoletras,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '\$${_calcularMontoTotal(ventasFiltradas)}',
                                        style: const TextStyle(
                                          color: AppColors.blancoletras,
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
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
