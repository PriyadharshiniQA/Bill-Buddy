import 'package:flutter/material.dart';

class BottomNavigation extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemTapped;
  final bool showMasterSettings;

  const BottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onItemTapped,
    required this.showMasterSettings,
  });

 @override
Widget build(BuildContext context) {
  final List<BottomNavigationBarItem> items = [
    const BottomNavigationBarItem(
      icon: Icon(Icons.home),
      label: 'Home',
    ),
    const BottomNavigationBarItem(
      icon: Icon(Icons.receipt_long),
      label: 'New Bill',
    ),
    const BottomNavigationBarItem(
      icon: Icon(Icons.bar_chart),
      label: 'Reports',
    ),
  ];

  // Admin, Manager and Branch Manager only
  if (showMasterSettings) {
    items.add(
      const BottomNavigationBarItem(
        icon: Icon(Icons.settings),
        label: 'Master Settings',
      ),
    );
  }

  return BottomNavigationBar(
    currentIndex: selectedIndex,
    onTap: onItemTapped,
    type: BottomNavigationBarType.fixed,
    selectedItemColor: Colors.indigo,
    unselectedItemColor: const Color.fromARGB(255, 111, 111, 111),
    items: items,
  );
}
}