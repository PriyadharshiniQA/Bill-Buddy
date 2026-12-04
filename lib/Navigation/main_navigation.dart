import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/Home/home.dart';
import 'package:billbuddy/MasterSettings/master_settingsPage.dart';
import 'package:billbuddy/Navigation/bottom_navigation.dart';
import 'package:billbuddy/Navigation/logout.dart';
import 'package:billbuddy/NewBill/new_BillPage.dart';
import 'package:billbuddy/Reports/reports.dart';
import 'package:billbuddy/RoleBasedPermissions/User_Permissions.dart';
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
  int? counterId;
  int selectedIndex = 0;
  bool isLoading = true;

  //for User permission
  int? userTypeId;

  @override
  void initState() {
    super.initState();
    loadCounterId();
  }

  // Get Counter ID using User ID
  Future<void> loadCounterId() async {
    final id = await DatabaseTable.instance.getUserCounterId(widget.userId);

    final typeId = await DatabaseTable.instance.getUserTypeId(widget.userId);

    if (!mounted) return;

    setState(() {
      counterId = id;
      userTypeId = typeId;
      selectedIndex = 0;
      isLoading = false;
    });

    print('Logged User ID: ${widget.userId}');
    print('Logged Counter ID: $counterId');
    print('Logged User Type ID: $userTypeId');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.indigo,

        title: const Text('Bill Buddy', style: TextStyle(color: Colors.white)),

        actions: [
          //Padding - Space inside the box
          //Margin - Space outside the box

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            margin: const EdgeInsets.symmetric(vertical: 10),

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

          IconButton(
            onPressed: () {
              setState(() {
                isLoading = true;
              });

              loadCounterId();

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

          IconButton(
            onPressed: () {
              Logout.show(context);
            },
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Logout',
          ),
        ],
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : counterId == null
          ? const Center(child: Text('Counter ID not found for this user'))
          : _getCurrentPage(),

      bottomNavigationBar: BottomNavigation(
        selectedIndex: selectedIndex,
        showMasterSettings: UserPermission.canAccessMasterSettings(userTypeId),
        onItemTapped: (index) {
          if (index >= 3 && userTypeId == 3) {
            return;
          }

          setState(() {
            selectedIndex = index;
          });
        },
      ),
    );
  }

  Widget _getCurrentPage() {
    switch (selectedIndex) {
      case 0:
        return HomePage(key: UniqueKey(),
        userId: widget.userId,);

      case 1:
        return NewBillpage(
          key: UniqueKey(),
          userId: widget.userId,
          counterId: counterId!,
        );

     case 2:
  return reportsPage(
    key: UniqueKey(),
    userId: widget.userId,
  );

 case 3:
  if (UserPermission.canAccessMasterSettings(userTypeId)) {
    return MasterSettingsPage(
      key: UniqueKey(),
      userId: widget.userId,
    );
  }

  return HomePage(
    key: UniqueKey(),
    userId: widget.userId,
  );

default:
  return HomePage(
    key: UniqueKey(),
    userId: widget.userId,
  );
    }
  }
}
