import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/colors.dart';
import '../firebase_helper.dart'; // 🔹 Importar FirebaseHelper
import 'edit_carousel_screen.dart';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cached_network_image/cached_network_image.dart';

class CreationScreen extends StatefulWidget {
  const CreationScreen({super.key});

  @override
  State<CreationScreen> createState() => _CreationScreenState();
}

class _CreationScreenState extends State<CreationScreen> {
  File? _nuevaPublicacionImagen;
  bool _isLoading = false;
  final TextEditingController _encabezadoController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  int selectedIndex = 0; // 0 = Productos, 1 = Publicaciones

  // 🔹 Form controllers
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _precioController = TextEditingController();

  String _categoria = 'café';

  // 🔹 Para almacenar los datos en tiempo real
  List<MapEntry<String, Map<String, dynamic>>> _productos = [];
  List<MapEntry<String, Map<String, dynamic>>> _publicaciones = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _precioController.dispose();
    _encabezadoController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  // 🔹 Cargar datos iniciales
  Future<void> _loadData() async {
    await _loadProductos();
    await _loadPublicaciones();
  }

  // 🔹 Cargar productos usando FirebaseHelper
  Future<void> _loadProductos() async {
    final data = await FirebaseHelper.getData('productos');
    if (data != null && data is Map) {
      setState(() {
        _productos = data.entries
            .where((e) => e.value is Map && e.value['nombre'] != null)
            .map(
              (e) => MapEntry(
                e.key.toString(),
                Map<String, dynamic>.from(e.value),
              ),
            )
            .toList();
      });
    } else {
      setState(() {
        _productos = [];
      });
    }
  }

  // 🔹 Cargar publicaciones usando FirebaseHelper
  Future<void> _loadPublicaciones() async {
    final data = await FirebaseHelper.getData('publicaciones');
    if (data != null && data is Map) {
      setState(() {
        _publicaciones = data.entries
            .where((e) => e.value is Map && e.value['encabezado'] != null)
            .map(
              (e) => MapEntry(
                e.key.toString(),
                Map<String, dynamic>.from(e.value),
              ),
            )
            .toList();
      });
    } else {
      setState(() {
        _publicaciones = [];
      });
    }
  }

  // 🔹 Función para seleccionar y recortar imagen
  Future<void> _pickCropImagenPublicacion(StateSetter setStateDialog) async {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
    );

    if (pickedFile != null) {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        aspectRatio: const CropAspectRatio(ratioX: 4, ratioY: 4),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Recortar imagen',
            toolbarColor: AppColors.azulfuerte,
            toolbarWidgetColor: Colors.white,
            lockAspectRatio: true,
          ),
          IOSUiSettings(title: 'Recortar imagen', aspectRatioLockEnabled: true),
        ],
      );

      if (croppedFile != null) {
        setStateDialog(() {
          _nuevaPublicacionImagen = File(croppedFile.path);
        });
      }
    }
  }

  // 🔹 Generar ID único simple
  String _generatePushKey() {
    return DateTime.now().millisecondsSinceEpoch.toString() +
        '_' +
        (DateTime.now().microsecond % 1000).toString();
  }

  // 🔹 Mostrar diálogo para crear nuevo producto
  Future<void> _showNuevoProductoDialog() async {
    _nombreController.clear();
    _precioController.clear();
    _categoria = 'café';
    _isLoading = false;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Center(
                child: Text(
                  'Nuevo Producto',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.azulfuerte,
                  ),
                ),
              ),
              content: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _nombreController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre',
                          focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: AppColors.azulfuerte),
                          ),
                          labelStyle: TextStyle(color: AppColors.azulfuerte),
                        ),
                        cursorColor: AppColors.azulfuerte,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Ingresa un nombre';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _precioController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Precio',
                          focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: AppColors.azulfuerte),
                          ),
                          labelStyle: TextStyle(color: AppColors.azulfuerte),
                        ),
                        cursorColor: AppColors.azulfuerte,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Ingresa un precio';
                          }
                          if (double.tryParse(value) == null) {
                            return 'Precio inválido';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _categoria,
                        items: const [
                          DropdownMenuItem(value: 'café', child: Text('Café')),
                          DropdownMenuItem(
                            value: 'nieve',
                            child: Text('Nieve'),
                          ),
                          DropdownMenuItem(
                            value: 'frappé',
                            child: Text('Frappé'),
                          ),
                          DropdownMenuItem(
                            value: 'paleta',
                            child: Text('Paleta'),
                          ),
                          DropdownMenuItem(
                            value: 'postre',
                            child: Text('Postre'),
                          ),
                        ],
                        onChanged: (value) {
                          setStateDialog(() {
                            _categoria = value!;
                          });
                        },
                        decoration: const InputDecoration(
                          labelText: 'Categoría',
                          focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: AppColors.azulfuerte),
                          ),
                          labelStyle: TextStyle(color: AppColors.azulfuerte),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: _isLoading ? null : () => Navigator.pop(context),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: AppColors.azulfuerte),
                  ),
                ),
                ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : () async {
                          if (_formKey.currentState!.validate()) {
                            setStateDialog(() => _isLoading = true);

                            final user = FirebaseAuth.instance.currentUser;
                            if (user == null) {
                              setStateDialog(() => _isLoading = false);
                              return;
                            }

                            // 🔹 Crear ID único
                            final pushKey = _generatePushKey();
                            final path = 'productos/$pushKey';

                            // 🔹 Usar FirebaseHelper.setData
                            final success = await FirebaseHelper.setData(path, {
                              'nombre': _nombreController.text.trim(),
                              'precio': double.parse(
                                _precioController.text.trim(),
                              ),
                              'categoria': _categoria,
                              'uidCreador': user.uid,
                              'timestamp':
                                  DateTime.now().millisecondsSinceEpoch,
                            });

                            if (success) {
                              await _loadProductos(); // Recargar lista
                              Navigator.pop(context);

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Producto creado exitosamente'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            } else {
                              setStateDialog(() => _isLoading = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Error al crear producto'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.azulfuerte,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Añadir Producto',
                          style: TextStyle(
                            color: AppColors.blancoletras,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // 🔹 Mostrar diálogo de nueva publicación con imagen
  Future<void> _showNuevaPublicacionDialog() async {
    _encabezadoController.clear();
    _descripcionController.clear();
    _nuevaPublicacionImagen = null;
    _isLoading = false;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Center(
                child: Text(
                  'Nueva Publicación',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.azulfuerte,
                  ),
                ),
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxHeight: 500,
                  maxWidth: 350,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () => _pickCropImagenPublicacion(setStateDialog),
                        child: _nuevaPublicacionImagen != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  _nuevaPublicacionImagen!,
                                  width: 300,
                                  height: 180,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Container(
                                width: 300,
                                height: 180,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: AppColors.azulfuerte.withOpacity(0.8),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.add_a_photo,
                                    size: 50,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: 16),
                      Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _encabezadoController,
                              decoration: InputDecoration(
                                labelText: 'Encabezado',
                                labelStyle: const TextStyle(
                                  color: AppColors.azulfuerte,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppColors.azulfuerte,
                                    width: 2,
                                  ),
                                ),
                              ),
                              cursorColor: AppColors.azulfuerte,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Ingresa un encabezado';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _descripcionController,
                              decoration: InputDecoration(
                                labelText: 'Descripción',
                                labelStyle: const TextStyle(
                                  color: AppColors.azulfuerte,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppColors.azulfuerte,
                                    width: 2,
                                  ),
                                ),
                                alignLabelWithHint: true,
                              ),
                              cursorColor: AppColors.azulfuerte,
                              maxLines: 5,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Ingresa una descripción';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: _isLoading ? null : () => Navigator.pop(context),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: AppColors.azulfuerte),
                  ),
                ),
                ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : () async {
                          if (_formKey.currentState!.validate()) {
                            if (_nuevaPublicacionImagen == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Selecciona una imagen'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            setStateDialog(() => _isLoading = true);

                            try {
                              final user = FirebaseAuth.instance.currentUser;
                              if (user == null) {
                                setStateDialog(() => _isLoading = false);
                                return;
                              }

                              // 🔹 Subir imagen a Firebase Storage
                              final storageRef = FirebaseStorage.instance
                                  .ref()
                                  .child(
                                    'publicaciones/${DateTime.now().millisecondsSinceEpoch}.jpg',
                                  );
                              await storageRef.putFile(
                                _nuevaPublicacionImagen!,
                              );
                              final imageUrl = await storageRef
                                  .getDownloadURL();

                              // 🔹 Crear ID único
                              final pushKey = _generatePushKey();
                              final path = 'publicaciones/$pushKey';

                              // 🔹 Usar FirebaseHelper.setData
                              final success =
                                  await FirebaseHelper.setData(path, {
                                    'encabezado': _encabezadoController.text
                                        .trim(),
                                    'descripcion': _descripcionController.text
                                        .trim(),
                                    'imagenUrl': imageUrl,
                                    'uidCreador': user.uid,
                                    'timestamp':
                                        DateTime.now().millisecondsSinceEpoch,
                                  });

                              if (success) {
                                await _loadPublicaciones(); // Recargar lista
                                Navigator.pop(context);

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Publicación creada exitosamente',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              } else {
                                throw Exception('Error al guardar publicación');
                              }
                            } catch (e) {
                              debugPrint('Error al subir publicación: $e');
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Error al crear publicación'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            } finally {
                              setStateDialog(() => _isLoading = false);
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.azulfuerte,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Añadir Publicación',
                          style: TextStyle(
                            color: AppColors.blancoletras,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // 🔹 Eliminar producto
  Future<void> _deleteProducto(String key, String nombre) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Confirmar eliminación'),
          content: Text(
            '¿Seguro que quieres eliminar este producto?\nNombre: $nombre',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'No',
                style: TextStyle(color: AppColors.azulfuerte),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Sí',
                style: TextStyle(color: AppColors.azulfuerte),
              ),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      // 🔹 Usar FirebaseHelper.deleteData
      final success = await FirebaseHelper.deleteData('productos/$key');

      if (success) {
        await _loadProductos(); // Recargar lista
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Producto eliminado'),
            backgroundColor: Colors.red,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al eliminar producto'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // 🔹 Eliminar publicación y su imagen en Storage
  Future<void> _deletePublicacion(String key, String encabezado) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Confirmar eliminación'),
          content: Text(
            '¿Seguro que quieres eliminar esta publicación?\nEncabezado: $encabezado',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'No',
                style: TextStyle(color: AppColors.azulfuerte),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Sí',
                style: TextStyle(color: AppColors.azulfuerte),
              ),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      try {
        // 🔹 Obtener datos de la publicación
        final data = await FirebaseHelper.getData('publicaciones/$key');

        if (data != null && data is Map) {
          final imagenUrl = data['imagenUrl'] as String?;

          // 🔹 Borrar imagen de Firebase Storage si existe
          if (imagenUrl != null && imagenUrl.isNotEmpty) {
            try {
              await FirebaseStorage.instance.refFromURL(imagenUrl).delete();
            } catch (e) {
              debugPrint('Error al eliminar imagen en Storage: $e');
            }
          }
        }

        // 🔹 Usar FirebaseHelper.deleteData
        final success = await FirebaseHelper.deleteData('publicaciones/$key');

        if (success) {
          await _loadPublicaciones(); // Recargar lista
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Publicación eliminada'),
              backgroundColor: Colors.red,
            ),
          );
        } else {
          throw Exception('Error al eliminar publicación');
        }
      } catch (e) {
        debugPrint('Error al eliminar publicación: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al eliminar publicación'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // 🔹 Obtener icono según categoría
  Widget _getCategoriaIcon(String categoria) {
    switch (categoria) {
      case 'café':
        return Image.asset('assets/icons/taza_cafe.png', width: 35, height: 35);
      case 'nieve':
        return Image.asset(
          'assets/icons/cono_helado.png',
          width: 35,
          height: 35,
        );
      case 'frappé':
        return Image.asset('assets/icons/frappe.png', width: 35, height: 35);
      case 'paleta':
        return Image.asset('assets/icons/paleta.png', width: 35, height: 35);
      case 'postre':
        return Image.asset('assets/icons/cupcake.png', width: 35, height: 35);
      default:
        return const Icon(
          Icons.fastfood,
          color: AppColors.azulfuerte,
          size: 30,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    double buttonWidth = MediaQuery.of(context).size.width * 0.4;
    double buttonHeight = 50;
    const duration = Duration(milliseconds: 300);

    Widget buildSelectableButton(String label, int index) {
      bool isSelected = selectedIndex == index;
      return GestureDetector(
        onTap: () => setState(() => selectedIndex = index),
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeInOut,
          width: buttonWidth,
          height: buttonHeight,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.azulfuerte : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.azulfuerte, width: 2),
          ),
          child: Center(
            child: AnimatedDefaultTextStyle(
              duration: duration,
              curve: Curves.easeInOut,
              style: TextStyle(
                color: isSelected
                    ? AppColors.blancoletras
                    : AppColors.azulfuerte,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              child: Text(label),
            ),
          ),
        ),
      );
    }

    Widget buildActionButton() {
      String text = selectedIndex == 0 ? 'Nuevo Producto' : 'Nueva Publicación';
      VoidCallback onPressed = selectedIndex == 0
          ? _showNuevoProductoDialog
          : _showNuevaPublicacionDialog;
      return SizedBox(
        width: MediaQuery.of(context).size.width * 0.6,
        height: 50,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.azulfuerte,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.blancoletras,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    }

    Widget buildProductosList() {
      if (_productos.isEmpty) {
        return const Center(child: Text('No hay productos'));
      }

      return Column(
        children: _productos.map((e) {
          final key = e.key;
          final producto = e.value;
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 4,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                image: const DecorationImage(
                  image: AssetImage('assets/FondoCard.png'),
                  fit: BoxFit.cover,
                  opacity: 0.9,
                ),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: _getCategoriaIcon(producto['categoria'] ?? ''),
                title: Text(
                  producto['nombre'] ?? '',
                  style: const TextStyle(
                    color: AppColors.azulfuerte,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                subtitle: Text(
                  'Precio: ${producto['precio'] ?? 0} puntos',
                  style: const TextStyle(
                    color: AppColors.azulfuerte,
                    fontSize: 14,
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: AppColors.azulclaro),
                  onPressed: () =>
                      _deleteProducto(key, producto['nombre'] ?? ''),
                ),
              ),
            ),
          );
        }).toList(),
      );
    }

    Widget buildPublicacionesList() {
      if (_publicaciones.isEmpty) {
        return const Center(child: Text('No hay publicaciones'));
      }

      return Column(
        children: _publicaciones.map((e) {
          final key = e.key;
          final publicacion = e.value;
          final imagenUrl = publicacion['imagenUrl'] as String?;
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            color: AppColors.blancoletras.withOpacity(0.9),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                  child: Container(
                    width: double.infinity,
                    height: 150,
                    color: const Color(0xFFD0E8F2),
                    child: imagenUrl != null
                        ? CachedNetworkImage(
                            imageUrl: imagenUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) =>
                                Container(color: const Color(0xFFD0E8F2)),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.grey[300],
                              child: const Center(child: Icon(Icons.error)),
                            ),
                          )
                        : null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              publicacion['encabezado'] ?? '',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.azulfuerte,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deletePublicacion(
                              key,
                              publicacion['encabezado'] ?? '',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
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
          );
        }).toList(),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Creación',
          style: TextStyle(
            color: AppColors.blancoletras,
            fontFamily: 'Roboto',
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        backgroundColor: AppColors.naranjafuerte,
        actions: [
          IconButton(
            icon: const Icon(Icons.image_outlined, size: 30),
            color: AppColors.blancoletras,
            tooltip: 'Editar carrusel',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const EditCarouselScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: 0.5,
            child: Image.asset('assets/Fondo.png', fit: BoxFit.cover),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    buildSelectableButton('Productos', 0),
                    buildSelectableButton('Publicaciones', 1),
                  ],
                ),
                const SizedBox(height: 40),
                buildActionButton(),
                const SizedBox(height: 20),
                // 🔹 Mostrar lista según la selección
                selectedIndex == 0
                    ? buildProductosList()
                    : buildPublicacionesList(),
                const SizedBox(height: 60),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
