import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../utils/colors.dart';

class BranchesScreen extends StatefulWidget {
  const BranchesScreen({super.key});

  @override
  State<BranchesScreen> createState() => _BranchesScreenState();
}

class _BranchesScreenState extends State<BranchesScreen> {
  GoogleMapController? mapController;
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  ScrollController? _scrollController;

  final List<Map<String, dynamic>> branches = [
    {
      "name": "Parroquia",
      "address": "Calle Allende #69, Centro, Jamay Jalisco",
      "hours": "Lunes a Domingo: 9:00 AM - 11:00 PM",
      "location": const LatLng(20.29108, -102.70994),
      "placeId": "ChIJXxxxxxxxxxxxxxxx",
      "image": "assets/branches/parroquia.jpg",
    },
    {
      "name": "Punto Xentro",
      "address": "Calle Morelos #13-A, Centro, Jamay Jalisco",
      "hours": "Lunes a Domingo: 3:00 PM - 10:30 PM",
      "location": const LatLng(20.29146, -102.71046),
      "placeId": "ChIJXxxxxxxxxxxxxxxx",
      "image": "assets/branches/xentro.jpg",
    },
    {
      "name": "Sucursal Matriz",
      "address": "Av. Agustín Yáñez #135, Tepeyac, Jamay Jalisco",
      "hours": "Lunes a Domingo: 9:00 AM - 10:30 PM",
      "location": const LatLng(20.29490, -102.70745),
      "placeId": "ChIJXxxxxxxxxxxxxxxx",
      "image": "assets/branches/matriz.jpg",
    },
  ];

  final LatLng _initialCenter = const LatLng(20.29000, -102.70880);
  final double _initialZoom = 15;
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _loadMarkers();
  }

  @override
  void dispose() {
    _sheetController.dispose();
    mapController?.dispose();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController controller) {
    mapController = controller;
  }

  void _loadMarkers() {
    final markers = branches.map((branch) {
      return Marker(
        markerId: MarkerId(branch["name"]),
        position: branch["location"],
        infoWindow: InfoWindow(
          title: branch["name"],
          snippet: branch["address"],
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
        onTap: () => _onMarkerTapped(branch),
      );
    }).toSet();

    setState(() {
      _markers = markers;
    });
  }

  void _onMarkerTapped(Map<String, dynamic> branch) {
    _goToBranch(branch["location"]);
  }

  Future<void> _goToBranch(LatLng location, {bool resetScroll = true}) async {
    if (mapController == null) return;

    // Minimizar panel para ver el mapa
    _sheetController.animateTo(
      0.2,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );

    if (resetScroll && _scrollController != null && _scrollController!.hasClients) {
      _scrollController!.animateTo(0,
          duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }

    await Future.delayed(const Duration(milliseconds: 100));

    await mapController!.animateCamera(
      CameraUpdate.newLatLngZoom(location, 17),
    );
  }

  Widget _imageError({double height = 200}) {
    return Container(
      height: height,
      width: double.infinity,
      color: AppColors.naranjafuerte.withOpacity(0.2),
      child: const Center(
        child: Icon(
          Icons.store,
          size: 60,
          color: AppColors.naranjafuerte,
        ),
      ),
    );
  }

  Widget _buildBranchImage(String path, {double height = 200}) {
    if (path.trim().toLowerCase().startsWith('http')) {
      return Image.network(
        path,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _imageError(height: height),
      );
    } else {
      return Image.asset(
        path,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _imageError(height: height),
      );
    }
  }

  void _showBranchDetails(Map<String, dynamic> branch) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.98,
        builder: (context, scrollController) {
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
              ),
              child: CustomScrollView(
                controller: scrollController,
                slivers: [
                  /// 🔹 IMAGEN
                  SliverToBoxAdapter(
                    child: Stack(
                      children: [
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: _buildBranchImage(branch["image"] ?? ''),
                        ),
                        Positioned(
                          top: 10,
                          right: 10,
                          child: CircleAvatar(
                            backgroundColor: Colors.white,
                            child: IconButton(
                              icon: const Icon(Icons.close, color: Colors.black87),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  /// 🔹 CONTENIDO
                  SliverPadding(
                    padding: const EdgeInsets.all(20),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate(
                        [
                          Text(
                            branch["name"] ?? '',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.azulletras,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Dirección
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.location_on,
                                  color: AppColors.azulclaro),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  branch["address"] ?? '',
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Horario
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.access_time,
                                  color: AppColors.azulclaro),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  branch["hours"] ?? '',
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 30),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                _goToBranch(branch["location"]);
                              },
                              icon: const Icon(Icons.navigation),
                              label: const Text(
                                "Ver",
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.azulclaro,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 🔹 Detectar orientación para ajustar minChildSize
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final minSize = isLandscape ? 0.3 : 0.2; // Más alto en horizontal

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Sucursales',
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
          // Mapa en el fondo
          SizedBox.expand(
            child: GoogleMap(
              onMapCreated: _onMapCreated,
              initialCameraPosition: CameraPosition(
                target: _initialCenter,
                zoom: _initialZoom,
              ),
              markers: _markers,
              zoomControlsEnabled: true,
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              mapType: MapType.normal,
              compassEnabled: true,
              rotateGesturesEnabled: true,
              scrollGesturesEnabled: true,
              tiltGesturesEnabled: true,
              zoomGesturesEnabled: true,
              mapToolbarEnabled: false,
              padding: const EdgeInsets.only(bottom: 140),
            ),
          ),

          // 🔹 Panel deslizable - CON CLIPRRECT PARA BORDES
          DraggableScrollableSheet(
            controller: _sheetController,
            initialChildSize: 0.35,
            minChildSize: minSize, // Dinámico según orientación
            maxChildSize: 0.98,
            snap: true,
            snapSizes: [minSize, 0.35, 0.98],
            builder: (context, scrollController) {
              _scrollController ??= scrollController;

              return ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(25),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.95),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        offset: Offset(0, -4),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: CustomScrollView(
                    controller: scrollController,
                    slivers: [
                      // Indicador
                      SliverToBoxAdapter(
                        child: Center(
                          child: Container(
                            width: 50,
                            height: 5,
                            margin: const EdgeInsets.only(top: 8, bottom: 12),
                            decoration: BoxDecoration(
                              color: Colors.grey[400],
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),

                      // Título
                      const SliverToBoxAdapter(
                        child: Center(
                          child: Text(
                            "Nuestras Sucursales",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.azulletras,
                            ),
                          ),
                        ),
                      ),

                      const SliverPadding(padding: EdgeInsets.only(top: 12)),

                      // Lista de sucursales
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final branch = branches[index];

                            return GestureDetector(
                              onTap: () => _showBranchDetails(branch),
                              child: Card(
                                color: Colors.white,
                                elevation: 4,
                                margin: const EdgeInsets.symmetric(
                                  vertical: 8,
                                  horizontal: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    // 🔹 Imagen con ClipRRect
                                    ClipRRect(
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(12),
                                      ),
                                      child: AspectRatio(
                                        aspectRatio: 16 / 9,
                                        child: _buildBranchImage(
                                          branch["image"] ?? '',
                                        ),
                                      ),
                                    ),

                                    ListTile(
                                      title: Text(
                                        branch["name"] ?? '',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: AppColors.azulletras,
                                        ),
                                      ),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.location_on_outlined,
                                                size: 16,
                                                color: Colors.grey,
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  branch["address"] ?? '',
                                                  style: const TextStyle(
                                                    color: Colors.grey,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.access_time,
                                                size: 16,
                                                color: Colors.grey,
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  branch["hours"] ?? '',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      trailing: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: AppColors.naranjafuerte
                                              .withOpacity(0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.info_outline,
                                          color: AppColors.naranjafuerte,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                          childCount: branches.length,
                        ),
                      ),

                      const SliverPadding(padding: EdgeInsets.only(bottom: 80)),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}