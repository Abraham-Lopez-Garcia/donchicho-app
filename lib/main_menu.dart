import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/colors.dart';
import '../providers/navigation_provider.dart';
import 'screens/home_screen.dart';
import 'screens/loyalty_card_screen.dart';
import 'screens/rewards_screen.dart';
import 'screens/branches_screen.dart';
import 'screens/profile_screen.dart';

class MainMenu extends StatefulWidget {
  final int initialIndex;

  const MainMenu({super.key, this.initialIndex = 0});

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.initialIndex);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigationProvider = Provider.of<NavigationProvider>(
        context,
        listen: false,
      );
      navigationProvider.setIndex(widget.initialIndex);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final navigationProvider = Provider.of<NavigationProvider>(context);
    final _selectedIndex = navigationProvider.selectedIndex;

    // Cambiar página del PageController cuando el índice cambia desde afuera
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pageController.hasClients &&
          _pageController.page?.round() != _selectedIndex) {
        _pageController.jumpToPage(_selectedIndex);
      }
    });

    return Scaffold(
      extendBody: true,
      body: PageView(
        controller: _pageController,
        // 🔹 SOLUCIÓN: Deshabilitar el deslizamiento cuando estás en la pantalla de mapa (índice 3)
        physics: _selectedIndex == 3
            ? const NeverScrollableScrollPhysics()
            : const BouncingScrollPhysics(),
        onPageChanged: (index) {
          navigationProvider.setIndex(index);
        },
        children: const [
          HomeScreen(),
          LoyaltyCardScreen(),
          RewardsScreen(),
          BranchesScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.blancoletras.withOpacity(0.9),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              offset: const Offset(0, 6),
              blurRadius: 18,
            ),
          ],
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          selectedItemColor: AppColors.naranjafuerte,
          unselectedItemColor: AppColors.naranjafuerte,
          currentIndex: _selectedIndex,
          onTap: (index) {
            _pageController.jumpToPage(index);
            navigationProvider.setIndex(index);
          },
          elevation: 0,
          selectedFontSize: 14,
          unselectedFontSize: 12,
          showSelectedLabels: true,
          showUnselectedLabels: false,
          items: [
            BottomNavigationBarItem(
              icon: Image.asset(
                _selectedIndex == 0
                    ? 'assets/icons/casa_filled.png'
                    : 'assets/icons/casa_unfilled.png',
                width: 25,
              ),
              label: 'Inicio',
            ),
            BottomNavigationBarItem(
              icon: Image.asset(
                _selectedIndex == 1
                    ? 'assets/icons/tarjeta_filled.png'
                    : 'assets/icons/tarjeta_unfilled.png',
                width: 25,
              ),
              label: 'Tarjeta',
            ),
            BottomNavigationBarItem(
              icon: Image.asset(
                _selectedIndex == 2
                    ? 'assets/icons/regalo_filled.png'
                    : 'assets/icons/regalo_unfilled.png',
                width: 25,
              ),
              label: 'Regalos',
            ),
            BottomNavigationBarItem(
              icon: Image.asset(
                _selectedIndex == 3
                    ? 'assets/icons/localizar_filled.png'
                    : 'assets/icons/localizar_unfilled.png',
                width: 25,
              ),
              label: 'Sucursales',
            ),
            BottomNavigationBarItem(
              icon: Image.asset(
                _selectedIndex == 4
                    ? 'assets/icons/usuario_filled.png'
                    : 'assets/icons/usuario_unfilled.png',
                width: 25,
              ),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}
