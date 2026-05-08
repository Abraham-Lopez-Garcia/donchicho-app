import 'package:app_chicho/screens/generation_qr_screen.dart';
import 'package:flutter/material.dart';
import '../utils/colors.dart';
import 'screens/home_screen.dart';
import 'screens/birthday_screen.dart';
import 'screens/creation_screen.dart';

class MainMenuAdmin extends StatefulWidget {
  const MainMenuAdmin({super.key});

  @override
  State<MainMenuAdmin> createState() => _MainMenuAdminState();
}

class _MainMenuAdminState extends State<MainMenuAdmin> {
  int _selectedIndex = 0;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    if (index != _selectedIndex) {
      _pageController.jumpToPage(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: PageView(
        controller: _pageController,
        physics: const BouncingScrollPhysics(),
        onPageChanged: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        children: [
          const HomeScreen(),
          const GenerationQRScreen(),
          // ✅ Se reconstruye cada vez que el usuario llega a esta pestaña
          BirthdayScreen(
            key: ValueKey(_selectedIndex == 2 ? 'active' : 'inactive'),
          ),
          const CreationScreen(),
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
          onTap: _onItemTapped,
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
                    ? 'assets/icons/qr_filled.png'
                    : 'assets/icons/qr_unfilled.png',
                width: 25,
              ),
              label: 'QR',
            ),
            BottomNavigationBarItem(
              icon: Image.asset(
                _selectedIndex == 2
                    ? 'assets/icons/pastel_filled.png'
                    : 'assets/icons/pastel_unfilled.png',
                width: 25,
              ),
              label: 'Cumpleaños',
            ),
            BottomNavigationBarItem(
              icon: Image.asset(
                _selectedIndex == 3
                    ? 'assets/icons/add_filled.png'
                    : 'assets/icons/add_unfilled.png',
                width: 25,
              ),
              label: 'Añadir',
            ),
          ],
        ),
      ),
    );
  }
}
