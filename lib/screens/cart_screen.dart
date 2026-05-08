import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../firebase_helper.dart'; // 🔹 NUEVO IMPORT
import '../utils/colors.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  String? _selectedProductId;
  List<Map<String, dynamic>> _productos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSelectedProducto();
    _loadProductos();
  }

  // 🔹 NUEVO: Cargar producto seleccionado
  Future<void> _loadSelectedProducto() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final data = await FirebaseHelper.getData(
      'users/${user.uid}/productoSeleccionado',
    );
    if (data != null) {
      setState(() {
        _selectedProductId = data.toString();
      });
    }
  }

  // 🔹 NUEVO: Cargar productos
  Future<void> _loadProductos() async {
    setState(() => _isLoading = true);

    final data = await FirebaseHelper.getData('productos');

    if (data != null && data is Map) {
      final productos = data.entries
          .where((e) => e.value is Map && e.value['nombre'] != null)
          .map((e) {
            final producto = Map<String, dynamic>.from(e.value);
            producto['key'] = e.key;
            return producto;
          })
          .toList();

      // Ordenar para poner el seleccionado arriba
      productos.sort((a, b) {
        if (a['key'] == _selectedProductId) return -1;
        if (b['key'] == _selectedProductId) return 1;
        return 0;
      });

      setState(() {
        _productos = productos;
        _isLoading = false;
      });
    } else {
      setState(() {
        _productos = [];
        _isLoading = false;
      });
    }
  }

  // 🔹 CAMBIO: Usar FirebaseHelper.setData
  Future<void> _selectedProducto(
    String key,
    String nombre,
    String precio,
  ) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Seleccionar producto'),
          content: Text(
            '¿Quieres seleccionar este producto?\nNombre: $nombre\nPrecio: $precio puntos',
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

    if (confirm) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // 🔹 NUEVO: Usar FirebaseHelper
      bool success = await FirebaseHelper.setData(
        'users/${user.uid}/productoSeleccionado',
        key,
      );

      if (success) {
        setState(() {
          _selectedProductId = key;
        });
        await _loadProductos(); // Recargar para reordenar

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Producto "$nombre" seleccionado'),
            backgroundColor: AppColors.azulfuerte,
          ),
        );

        Navigator.pop(context, true);
      }
    }
  }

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
    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: AppColors.blancoletras),
        title: const Text(
          'Productos',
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
          // 🔹 CAMBIO: Usar lista cargada en lugar de StreamBuilder
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _productos.isEmpty
              ? const Center(child: Text('No hay productos'))
              : RefreshIndicator(
                  onRefresh: _loadProductos,
                  color: AppColors.azulfuerte,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _productos.length,
                    itemBuilder: (context, index) {
                      final producto = _productos[index];
                      final key = producto['key'];
                      final isSelected = _selectedProductId == key;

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
                            ),
                            color: Colors.white.withOpacity(
                              isSelected ? 0.9 : 0.6,
                            ),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: _getCategoriaIcon(
                              producto['categoria'] ?? '',
                            ),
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
                              icon: Icon(
                                isSelected
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                color: AppColors.azulclaro,
                                size: 28,
                              ),
                              onPressed: () => _selectedProducto(
                                key,
                                producto['nombre'] ?? '',
                                producto['precio']?.toString() ?? '0',
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ],
      ),
    );
  }
}
