import 'package:billbuddy/UserManagement/AddUser.dart';
import 'package:billbuddy/UserManagement/UserListTile.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class UserManagement extends StatefulWidget {
  final int loggedInUserTypeId;

  const UserManagement({super.key, required this.loggedInUserTypeId});

  @override
  State<UserManagement> createState() => _UserManagementState();
}

class _UserManagementState extends State<UserManagement> {
  String searchText = '';
  int refreshKey = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),

      appBar: AppBar(
        title: Text(
          'User Management',
          style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Align(alignment: Alignment.topCenter, child: addButton()),

            const SizedBox(height: 15),

            // searchField(),
            // const SizedBox(height: 15),
            Expanded(
              child: UserList(
                searchText: searchText,
                key: ValueKey(refreshKey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  //Add Button
  // Add Button
  Widget addButton() {
    return Tooltip(
      message: 'Add User',
      child: ElevatedButton.icon(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  Adduser(loggedInUserTypeId: widget.loggedInUserTypeId),
            ),
          );

          if (!mounted) return;

          // Refresh User List
          setState(() {
            refreshKey++;
          });
        },
        icon: const Icon(Icons.add, color: Colors.white, size: 20),
        label: const Text('Add', style: TextStyle(color: Colors.white)),
        style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo),
      ),
    );
  }
}
