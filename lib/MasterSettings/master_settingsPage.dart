import 'package:billbuddy/Counter/counter_Page.dart';
import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/ItemMenu/item_menu_page.dart';
import 'package:billbuddy/PaymentMode/paymentModeList.dart';
import 'package:billbuddy/UserManagement/userManagement.dart';
import 'package:billbuddy/backup_page.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:googleapis/alloydb/v1.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MasterSettingsPage extends StatefulWidget {
  final int userId;

  const MasterSettingsPage({super.key, required this.userId});

  @override
  State<MasterSettingsPage> createState() => _MasterSettingsPageState();
}

class _MasterSettingsPageState extends State<MasterSettingsPage> {
  String userMode = '';
  String userRole = '';

  int? userTypeId;

  @override
  void initState() {
    super.initState();
    checkUserAccess();
  }

  //Check user access
  Future<void> checkUserAccess() async {
    final prefs = await SharedPreferences.getInstance();

    final mode = prefs.getString('user_mode') ?? '';

    final db = await DatabaseTable.instance.database;

    final result = await db.rawQuery(
      '''
    SELECT UT.User_TypeName, UT.User_TypeId
    FROM Users U
    INNER JOIN User_Type UT
    ON U.User_TypeId = UT.User_TypeId
    WHERE U.User_Id = ?
  ''',
      [widget.userId],
    );

    if (!mounted) return;

    setState(() {
      userMode = mode;

      userRole = result.isNotEmpty
          ? result.first['User_TypeName'].toString()
          : '';

      userTypeId = result.isNotEmpty
          ? result.first['User_TypeId'] as int
          : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 234, 234, 234),

      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 234, 234, 234),

        title: Text(
          'Master Settings',
          style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            //Item menu tile
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color.fromARGB(255, 237, 237, 237),
                  child: const Icon(
                    Icons.restaurant,
                    color: Colors.indigo,
                    size: 25,
                  ),
                ),

                title: const Text('Item Menu Settings'),

                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ItemMenuListPage(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            //Payment Mode Tile
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color.fromARGB(255, 237, 237, 237),
                  child: const Icon(
                    Icons.payment,
                    color: Colors.indigo,
                    size: 25,
                  ),
                ),
                title: const Text('Payment Mode Settings'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const PaymentModelList(),
                    ),
                  );
                },
              ),
            ),
            // Counter Settings Tile
            if (userMode == 'Multi Users' &&
                (userRole == 'Admin' || userRole == 'Manager')) ...[
              const SizedBox(height: 12),

              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color.fromARGB(255, 237, 237, 237),
                    child: const Icon(
                      Icons.store,
                      color: Colors.indigo,
                      size: 25,
                    ),
                  ),
                  title: const Text('Counter Settings'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => Counters()),
                    );
                  },
                ),
              ),
            ],

            if ((userMode == 'Multi Users') &&
                (userRole == 'Admin' || userRole == 'Manager')) ...[
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color.fromARGB(255, 237, 237, 237),
                    child: const Icon(Icons.group_add, color: Colors.indigo),
                  ),
                  title: const Text('Users'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            UserManagement(loggedInUserTypeId: userTypeId!),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // Backup Settings Tile
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color.fromARGB(255, 237, 237, 237),
                    child: const Icon(
                      Icons.backup,
                      color: Colors.indigo,
                      size: 25,
                    ),
                  ),
                  title: const Text('Backup Settings'),
                  subtitle: const Text('Create and view database backups'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>  const BackupPage(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
