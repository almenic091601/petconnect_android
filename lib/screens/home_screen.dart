import 'package:flutter/material.dart';
import 'package:petconnect/screens/pet_tracker_screen.dart';
import 'package:petconnect/screens/my_pets_screen.dart';
import 'package:petconnect/screens/scan_qr_screen.dart';
import 'package:water_drop_nav_bar/water_drop_nav_bar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 1; // Default to My Pets tab

  final List<Widget> _screens = [
    const PetTrackerScreen(),
    const MyPetsScreen(),
    const ScanQRScreen(),
  ];

  @override
  // Builds the main app scaffold with a bottom navigation bar
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: Theme(
        data: Theme.of(context).copyWith(
          iconTheme: Theme.of(context).iconTheme.copyWith(
                size: 32,
              ),
        ),
        child: WaterDropNavBar(
          backgroundColor: const Color.fromARGB(255, 1, 50, 20),
          waterDropColor: Colors.white,
          onItemSelected: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          selectedIndex: _selectedIndex,
          barItems: [
            BarItem(
              filledIcon: Icons.location_on,
              outlinedIcon: Icons.location_on_outlined,
            ),
            BarItem(
              filledIcon: Icons.pets,
              outlinedIcon: Icons.pets_outlined,
            ),
            BarItem(
              filledIcon: Icons.qr_code_scanner,
              outlinedIcon: Icons.qr_code_scanner_outlined,
            ),
          ],
        ),
      ),
    );
  }
}
