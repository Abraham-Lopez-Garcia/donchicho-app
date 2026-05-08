// edit_carousel_screen.dart
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:uuid/uuid.dart';
import 'package:path/path.dart' as p;

import '../utils/colors.dart';
import '../firebase_helper.dart'; // 🔹 Importar FirebaseHelper

class EditCarouselScreen extends StatefulWidget {
  const EditCarouselScreen({Key? key}) : super(key: key);

  @override
  State<EditCarouselScreen> createState() => _EditCarouselScreenState();
}

class _EditCarouselScreenState extends State<EditCarouselScreen> {
  final FirebaseStorage storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();
  bool _uploading = false;

  // 🔹 Lista para almacenar las imágenes del carrusel
  List<MapEntry<String, Map<String, dynamic>>> _carouselImages = [];

  @override
  void initState() {
    super.initState();
    _loadCarouselImages();
  }

  // 🔹 Cargar imágenes del carrusel usando FirebaseHelper
  Future<void> _loadCarouselImages() async {
    final data = await FirebaseHelper.getData('carousel_images');
    if (data != null && data is Map) {
      final items = data.entries
          .map(
            (e) =>
                MapEntry(e.key.toString(), Map<String, dynamic>.from(e.value)),
          )
          .toList();

      // Ordenar por timestamp descendente
      items.sort((a, b) {
        final aTs = (a.value['uploadedAt'] ?? 0) as num;
        final bTs = (b.value['uploadedAt'] ?? 0) as num;
        return bTs.compareTo(aTs);
      });

      setState(() {
        _carouselImages = items;
      });
    } else {
      setState(() {
        _carouselImages = [];
      });
    }
  }

  Future<void> _pickCropCompressAndUpload() async {
    try {
      // 1) Seleccionar imagen de galería
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 100,
      );
      if (picked == null) return;

      // 2) Recortar imagen
      final CroppedFile? cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 16, ratioY: 9),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Recortar imagen',
            toolbarColor: AppColors.naranjafuerte,
            activeControlsWidgetColor: AppColors.naranjafuerte,
            initAspectRatio: CropAspectRatioPreset.ratio16x9,
            lockAspectRatio: true,
            hideBottomControls: false,
          ),
          IOSUiSettings(title: 'Recortar imagen', aspectRatioLockEnabled: true),
        ],
      );
      if (cropped == null) return;

      // 3) Comprimir imagen
      final Uint8List? compressedBytes =
          await FlutterImageCompress.compressWithFile(
            cropped.path,
            quality: 80,
            minWidth: 1280,
            keepExif: false,
          );
      if (compressedBytes == null) {
        throw Exception('No se pudo comprimir la imagen.');
      }

      setState(() => _uploading = true);

      // 4) Subir a Firebase Storage
      final String fileExt = p.extension(picked.path);
      final String id = const Uuid().v4();
      final String storagePath = 'carousel/$id$fileExt';
      final Reference ref = storage.ref().child(storagePath);

      final UploadTask uploadTask = ref.putData(
        compressedBytes,
        SettableMetadata(contentType: 'image/${fileExt.replaceFirst('.', '')}'),
      );
      final TaskSnapshot snap = await uploadTask.whenComplete(() {});
      final String downloadUrl = await snap.ref.getDownloadURL();

      // 5) Guardar referencia en Realtime Database usando FirebaseHelper
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final success = await FirebaseHelper.setData('carousel_images/$id', {
        'url': downloadUrl,
        'storagePath': storagePath,
        'uploadedAt': timestamp,
      });

      setState(() => _uploading = false);

      if (success) {
        await _loadCarouselImages(); // Recargar lista
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Imagen subida correctamente'),
            backgroundColor:
                Colors.green, // O AppColors.verde si tienes uno definido
          ),
        );
      } else {
        throw Exception('Error al guardar en la base de datos');
      }
    } catch (e, st) {
      setState(() => _uploading = false);
      debugPrint('Error en upload carousel: $e\n$st');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _deleteImage(String key, String storagePath) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar imagen'),
        content: const Text(
          '¿Seguro que quieres eliminar esta imagen del carrusel?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: AppColors.azulfuerte),
            child: const Text('Cancelar'),
          ),

          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.azulfuerte),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      // Eliminar de Storage
      await storage.ref().child(storagePath).delete();

      // 🔹 Eliminar de Realtime Database usando FirebaseHelper
      final success = await FirebaseHelper.deleteData('carousel_images/$key');

      if (success) {
        await _loadCarouselImages(); // Recargar lista
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Imagen eliminada'),
            backgroundColor: AppColors.rojofuerte,
          ),
        );
      } else {
        throw Exception('Error al eliminar de la base de datos');
      }
    } catch (e) {
      debugPrint('Error eliminando imagen: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al eliminar: $e')));
    }
  }

  Widget _buildList() {
    if (_carouselImages.isEmpty) {
      return const Center(child: Text('No hay imágenes en el carrusel aún'));
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _carouselImages.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 16 / 9,
      ),
      itemBuilder: (context, index) {
        final key = _carouselImages[index].key;
        final value = _carouselImages[index].value;
        final String url = value['url'] as String;
        final String storagePath = value['storagePath'] as String;

        return Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                placeholder: (context, url) => Container(
                  color: Colors.grey[300],
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (context, url, error) => Container(
                  color: Colors.grey[300],
                  child: const Center(child: Icon(Icons.error)),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.white),
                  onPressed: () => _deleteImage(key, storagePath),
                  tooltip: 'Eliminar',
                ),
              ),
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
        iconTheme: const IconThemeData(color: AppColors.blancoletras),
        title: const Text(
          'Editar carrusel',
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
          // 🔹 Fondo con opacidad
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

          // 🔹 Contenido principal encima del fondo
          Column(
            children: [
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.naranjafuerte,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(
                      Icons.add_a_photo_outlined,
                      color: AppColors.blancoletras,
                    ),
                    label: _uploading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Añadir imagen',
                            style: TextStyle(
                              color: AppColors.blancoletras,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                    onPressed: _uploading ? null : _pickCropCompressAndUpload,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(child: _buildList()),
            ],
          ),
        ],
      ),
    );
  }
}
