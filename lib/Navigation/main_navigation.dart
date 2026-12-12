import 'package:billbuddy/DatabaseTable/database_table.dart';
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
  final bool isSingleUser;

  const MainNavigationPage({
    super.key,
    required this.counterName,
    required this.userId,
    required this.isSingleUser,
  });

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  //Managers loaded in Dropdown in Appbar
  List<Map<String, dynamic>> managerList = [];
  int? selectedManagerId;

  //Branch Managers loaded in DropDown in Appbar
  List<Map<String, dynamic>> branchManagerList = [];
  int? selectedBranchManagerId;

  // Branch Manager - Mapped Counters
  List<Map<String, dynamic>> branchCounterList = [];
  int? selectedCounterId;

  int? counterId;
  int selectedIndex = 0;
  bool isLoading = true;

  //for User permission
  int? userTypeId;

  bool get canAccessMasterSettings {
    return userTypeId == 1 || userTypeId == 2 || userTypeId == 3;
  }

  //new bill permission
  bool get canCreateBill {
    if (widget.isSingleUser) {
      return userTypeId == 1; // Single User Admin
    }

    return userTypeId == 3 || userTypeId == 4;
  }

  @override
  void initState() {
    super.initState();
    loadCounterId();
  }
  Future<void> loadBranchManagers(int? managerId) async {

  List<Map<String, dynamic>> list;

  if (managerId == null) {
    // All Managers selected
    list = await DatabaseTable.instance.getAllBranchManagers();
  } else {
    // Particular Manager selected
    list = await DatabaseTable.instance.getManagerBranchManagers(
      managerId,
    );
  }

  if (!mounted) return;

  setState(() {
    branchManagerList = list;
    selectedBranchManagerId = null;
  });
}

  // Future<void> loadBranchManagers(int? managerId) async {
  //   if (managerId == null) {
  //     setState(() {
  //       selectedBranchManagerId = null;
  //       branchManagerList = [];
  //     });
  //     return;
  //   }

  //   final list = await DatabaseTable.instance.getManagerBranchManagers(
  //     managerId,
  //   );

  //   if (!mounted) return;

  //   setState(() {
  //     branchManagerList = list;
  //     selectedBranchManagerId = null;
  //   });
  // }
  // Future<void> loadCounterId() async {
  //   final typeId = await DatabaseTable.instance.getUserTypeId(widget.userId);

  //   int? id;

  //   //Admin - Load All Managers
  //   if (typeId == 1) {
  //     managerList = await DatabaseTable.instance.getAllManagers();
  //   }

  //   // Manager - Load Mapped Branch Managers
  //   if (typeId == 2) {
  //     branchManagerList = await DatabaseTable.instance.getManagerBranchManagers(
  //       widget.userId,
  //     );
  //   }

  //   // Branch Manager - Load Mapped Counters
  //   if (typeId == 3) {
  //     branchCounterList = await DatabaseTable.instance.getBranchManagerCounters(
  //       widget.userId,
  //     );
  //   }

  //   // User Counter - Single Counter
  //   if (typeId == 4) {
  //     id = await DatabaseTable.instance.getUserCounterId(widget.userId);

  //     if (id == null) {
  //       debugPrint('User Counter ID not found');
  //     }
  //   }

  //   // Branch Manager - Multiple Counters
  //   // Admin & Manager - Counter ID not required

  //   if (!mounted) return;

  //   setState(() {
  //     counterId = id;
  //     userTypeId = typeId;
  //     selectedIndex = 0;
  //     isLoading = false;
  //   });

  //   debugPrint('Logged User ID: ${widget.userId}');
  //   debugPrint('Logged Counter ID: $counterId');
  //   debugPrint('Logged User Type ID: $userTypeId');
  // }

  Future<void> loadCounterId() async {
    int? typeId;
    int? id;

    // SINGLE USER
    if (!widget.isSingleUser) {
      typeId = await DatabaseTable.instance.getUserTypeId(widget.userId);

      // Admin
      if (typeId == 1) {
        managerList = await DatabaseTable.instance.getAllManagers();
        // Initially load all Branch Managers
        branchManagerList =  await DatabaseTable.instance.getAllBranchManagers();
      }

      // Manager
      if (typeId == 2) {
        branchManagerList = await DatabaseTable.instance
            .getManagerBranchManagers(widget.userId);
      }

      // Branch Manager
      if (typeId == 3) {
        branchCounterList = await DatabaseTable.instance
            .getBranchManagerCounters(widget.userId);
      }

      // User Counter
      if (typeId == 4) {
        id = await DatabaseTable.instance.getUserCounterId(widget.userId);

        if (id == null) {
          debugPrint('User Counter ID not found');
        }
      }
    } else {
      // Single User
      typeId = 1;
    }

    if (!mounted) return;

    setState(() {
      counterId = id;
      userTypeId = typeId;
      selectedIndex = 0;
      isLoading = false;
    });

    debugPrint('Logged User ID: ${widget.userId}');
    debugPrint('Logged Counter ID: $counterId');
    debugPrint('Logged User Type ID: $userTypeId');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.indigo,

        title: const Text('Bill Buddy', style: TextStyle(color: Colors.white)),

        actions: [
          // Admin - Manager Dropdown
          if (!widget.isSingleUser && userTypeId == 1)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              margin: const EdgeInsets.symmetric(vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButton<int?>(
                value: selectedManagerId,
                hint: const Text(
                  'All Managers',
                  style: TextStyle(color: Colors.black),
                ),
                dropdownColor: Colors.white,
                underline: const SizedBox(),
                icon: const Icon(Icons.arrow_drop_down, color: Colors.black),
                style: const TextStyle(color: Colors.black, fontSize: 14),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text(
                      'All Managers',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...managerList.map((manager) {
                    return DropdownMenuItem<int?>(
                      value: manager['User_Id'] as int, //this UserId is stored in selectedManagerId
                      child: Text(
                        manager['User_Name'].toString(),
                        style: const TextStyle(color: Colors.black),
                      ),
                    );
                  }),
                ],
                onChanged: (value) async {
                  setState(() {
                    selectedManagerId = value;
                    selectedBranchManagerId = null;
                    branchManagerList = [];
                  });

                  await loadBranchManagers(value);
                },
              ),
            ),

          // Manager - Branch Manager Dropdown
          if (!widget.isSingleUser && (userTypeId == 1 || userTypeId == 2))
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              margin: const EdgeInsets.symmetric(vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
              ),
              child: DropdownButton<int?>(
                value: selectedBranchManagerId,
                hint: const Text(
                  'All Branch Managers',
                  style: TextStyle(color: Colors.black),
                ),
                dropdownColor: Colors.white,
                underline: const SizedBox(),
                icon: const Icon(Icons.arrow_drop_down, color: Colors.black),
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text(
                      'All Branch Managers',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...branchManagerList.map((branchManager) {
                    return DropdownMenuItem<int?>(
                      value: branchManager['User_Id'] as int,
                      child: Text(
                        branchManager['User_Name'].toString(),
                        style: const TextStyle(color: Colors.black),
                      ),
                    );
                  }),
                ],
                onChanged: (value) {
                  setState(() {
                    selectedBranchManagerId = value;
                  });
                },
              ),
            ),
          // Branch Manager - Counter Dropdown
          if (!widget.isSingleUser && userTypeId == 3)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              margin: const EdgeInsets.symmetric(vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButton<int?>(
                value: selectedCounterId,
                hint: const Text(
                  'All Counters',
                  style: TextStyle(color: Colors.black),
                ),
                dropdownColor: Colors.white,
                underline: const SizedBox(),
                icon: const Icon(Icons.arrow_drop_down, color: Colors.black),
                style: const TextStyle(color: Colors.black, fontSize: 14),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text(
                      'All Counters',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...branchCounterList.map((counter) {
                    return DropdownMenuItem<int?>(
                      value: counter['Counter_Id'] as int,
                      child: Text(
                        counter['Counter_Name'].toString(),
                        style: const TextStyle(color: Colors.black),
                      ),
                    );
                  }),
                ],
                onChanged: (value) {
                  setState(() {
                    selectedCounterId = value;
                  });
                },
              ),
            ),

          //Padding - Space inside the box
          //Margin - Space outside the box
          // Show Counter Name only for Counter User
          if (!widget.isSingleUser && userTypeId == 4)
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
          : (userTypeId == 4 && counterId == null)
          ? const Center(child: Text('Counter ID not found for this user'))
          : _getCurrentPage(),

      bottomNavigationBar: BottomNavigation(
        selectedIndex: selectedIndex,
        showMasterSettings: canAccessMasterSettings,
        showNewBill: canCreateBill,
        onItemTapped: (index) {
          if (index == 3 && !canAccessMasterSettings) {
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
    int index = 0;

    if (selectedIndex == 0) {
      return HomePage(
        key: const ValueKey('HomePage'),
        userId: widget.userId,
        isSingleUser: widget.isSingleUser,
        selectedManagerId: selectedManagerId,
        selectedBranchManagerId: selectedBranchManagerId,
        selectedCounterId: selectedCounterId,
      );
    }

    if (canCreateBill) {
      index++;

      if (selectedIndex == index) {
        return NewBillpage(
          key: UniqueKey(),
          userId: widget.userId,
          isSingleUser: widget.isSingleUser,
        );
      }
    }

    index++;

    if (selectedIndex == index) {
      return reportsPage(
        key: UniqueKey(),
        userId: widget.userId,
        isSingleUser: widget.isSingleUser,
      );
    }

    if (canAccessMasterSettings) {
      index++;

      if (selectedIndex == index) {
        return MasterSettingsPage(key: UniqueKey(), userId: widget.userId);
      }
    }

    return HomePage(
      key: UniqueKey(),

      userId: widget.userId,
      isSingleUser: widget.isSingleUser,
      selectedManagerId: selectedManagerId,
      selectedBranchManagerId: selectedBranchManagerId,
      selectedCounterId: selectedCounterId,
    );
  }
}
