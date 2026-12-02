import 'package:billbuddy/Home/home.dart';
import 'package:billbuddy/MasterSettings/master_settingsPage.dart';
import 'package:billbuddy/Navigation/bottom_navigation.dart';
import 'package:billbuddy/Navigation/logout.dart';
import 'package:billbuddy/NewBill/new_BillPage.dart';
import 'package:billbuddy/Reports/reports.dart';
import 'package:flutter/material.dart';

class MainNavigationPage extends StatefulWidget {
  final String counterName;
  final int userId;
  const MainNavigationPage({
    super.key,
    required this.counterName,
    required this.userId,
  });

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  // Selected Bottom Navigation Index
  int selectedIndex = 0;

  // All Pages
  final List<Widget> pages = [
    HomePage(),
    NewBillpage(),
    reportsPage(),
    MasterSettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // AppBar
      appBar: AppBar(
        backgroundColor: Colors.indigo,

        title: Row(
          children: [
            const Text('Bill Buddy', style: TextStyle(color: Colors.white)),
            const SizedBox(width: 30),
          ],
        ),

        actions: [
          //Counter
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 243, 243, 243),

              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              widget.counterName,
              style: const TextStyle(
                color: Colors.indigo,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          //Refresh Button
          IconButton(
            onPressed: () {
              setState(() {});

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Page Refreshed Successfully'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'Refresh',
          ),

          //Logout button
          IconButton(
            onPressed: () {
              Logout.show(context);
            },
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Logout',
          ),
        ],
      ),

      // Body
      body: _getCurrentPage(),

      // Bottom Navigation
      bottomNavigationBar: BottomNavigation(
        selectedIndex: selectedIndex,
        onItemTapped: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
      ),
    );
  }

  //------------------Refresh Function here------------------

  // Widget _getCurrentPage() {
  //   switch (selectedIndex) {
  //     case 0:
  //       return HomePage();

  //     case 1:
  //       return NewBillpage();

  //     case 2:
  //       return reportsPage();

  //     case 3:
  //       return MasterSettingsPage();

  //     default:
  //       return HomePage();
  //   }
  // }
  Widget _getCurrentPage() {
    switch (selectedIndex) {
      case 0:
        return HomePage(key: UniqueKey());

      case 1:
        return NewBillpage(key: UniqueKey());

      case 2:
        return reportsPage(key: UniqueKey());

      case 3:
        return MasterSettingsPage(key: UniqueKey());

      default:
        return HomePage(key: UniqueKey());
    }
  }
}
