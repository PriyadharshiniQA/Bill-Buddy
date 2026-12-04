
import 'package:billbuddy/UserManagement/Edituser.dart';
import 'package:billbuddy/UserManagement/User_Database.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class UserList extends StatefulWidget {
  final String searchText;

  const UserList({
    super.key,
    required this.searchText,
  });

  @override
  State<UserList> createState() => _UserListState();
}

class _UserListState extends State<UserList> {
  List<Map<String, dynamic>> userList = [];

  String searchText = '';
  bool isLoading = true;

  final TextEditingController searchController =
      TextEditingController();

  @override
  void initState() {
    super.initState();

    searchText = widget.searchText;
    searchController.text = searchText;

    loadUsers();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // Load users from database
  Future<void> loadUsers() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final users = await UserDatabase.getAllUsers();

      if (!mounted) return;

      setState(() {
        userList = users;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load users: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Search filter
    final filteredUsers = userList.where((user) {
      final name =
          (user['User_Name'] ?? '').toString().toLowerCase();

      final role =
          (user['User_TypeName'] ?? '').toString().toLowerCase();

      final counter =
          (user['Counter_Name'] ?? '').toString().toLowerCase();

      final search = searchText.trim().toLowerCase();

      return name.contains(search) ||
          role.contains(search) ||
          counter.contains(search);
    }).toList();

    return Expanded(
      child: Column(
        children: [

          // Search Field
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: SizedBox(
              width: 650,
              height: 55,
              child: TextField(
                controller: searchController,

                onChanged: (value) {
                  setState(() {
                    searchText = value;
                  });
                },

                decoration: InputDecoration(
                  fillColor: Colors.white,
                  filled: true,

                  hintText:
                      'Search User Name or User role or Counter name here ...',

                  hintStyle: GoogleFonts.poppins(
                    fontSize: 14,
                  ),

                  prefixIcon: const Icon(
                    Icons.search,
                    size: 20,
                  ),

                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.close,
                            size: 20,
                          ),
                          onPressed: () {
                            searchController.clear();

                            setState(() {
                              searchText = '';
                            });
                          },
                        )
                      : null,

                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 12,
                  ),

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),

                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(
                      color: Colors.grey.shade300,
                    ),
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(
                      color: Colors.indigo,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 5),

          // User List Container
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 700,
                ),

                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 5,
                  ),

                  padding: const EdgeInsets.all(12),

                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.grey.shade300,
                    ),
                  ),

                  child: isLoading
                      ? const Center(
                          child: CircularProgressIndicator(),
                        )

                      : filteredUsers.isEmpty
                          ? Center(
                              child: Text(
                                'No Users Found',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                            )

                          : ListView.builder(
                              itemCount: filteredUsers.length,

                              itemBuilder: (context, index) {
                                final user = filteredUsers[index];

                                final userName =
                                    (user['User_Name'] ?? '')
                                        .toString();

                                final isActive =
                                    user['Is_Active'] == 1;

                                return Card(
                                  color: Colors.white,
                                  elevation: 1,

                                  margin: const EdgeInsets.symmetric(
                                    vertical: 5,
                                    horizontal: 8,
                                  ),

                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(10),
                                    side: BorderSide(
                                      color: Colors.grey.shade200,
                                    ),
                                  ),

                                  child: ListTile(
                                    tileColor: Colors.white,

                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(10),
                                    ),

                                    // User Avatar
                                    leading: CircleAvatar(
                                      backgroundColor:
                                          Colors.indigo.shade100,

                                      child: Text(
                                        userName.trim().isNotEmpty
                                            ? userName
                                                .trim()[0]
                                                .toUpperCase()
                                            : '?',

                                        style: GoogleFonts.poppins(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.indigo.shade700,
                                        ),
                                      ),
                                    ),

                                    // User Name
                                    title: Text(
                                      userName,

                                      style: GoogleFonts.poppins(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),

                                    // Counter and Role
                                    subtitle: Padding(
                                      padding: const EdgeInsets.only(
                                        top: 5,
                                      ),

                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,

                                        children: [

                                          // Counter Name
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.store_outlined,
                                                size: 15,
                                                color: Colors.grey,
                                              ),

                                              const SizedBox(width: 6),

                                              Text(
                                                (user['Counter_Name'] ?? '')
                                                    .toString(),

                                                style: GoogleFonts.poppins(
                                                  fontSize: 12,
                                                  color: const Color.fromARGB(
                                                    255,
                                                    52,
                                                    52,
                                                    52,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),

                                          const SizedBox(height: 6),

                                          // User Role
                                          Container(
                                            padding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 4,
                                            ),

                                            decoration: BoxDecoration(
                                              color: Colors.green.shade50,

                                              borderRadius:
                                                  BorderRadius.circular(20),

                                              border: Border.all(
                                                color: Colors.green,
                                              ),
                                            ),

                                            child: Text(
                                              (user['User_TypeName'] ?? '')
                                                  .toString(),

                                              style: GoogleFonts.poppins(
                                                fontSize: 11,
                                                color: Colors.green.shade800,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // Active Status and Edit Button
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,

                                      children: [

                                        // Active / Inactive Icon
                                        Tooltip(
                                          message: isActive
                                              ? 'Active'
                                              : 'Inactive',

                                          child: Icon(
                                            isActive
                                                ? Icons.check_circle
                                                : Icons.cancel,

                                            color: isActive
                                                ? Colors.green
                                                : Colors.red,

                                            size: 22,
                                          ),
                                        ),

                                        const SizedBox(width: 10),

                                        // Edit User Button
                                        IconButton(
                                          tooltip: 'Edit User',

                                          icon: const Icon(
                                            Icons.edit,
                                            color: Colors.indigo,
                                            size: 20,
                                          ),

                                          onPressed: () async {
                                            final result =
                                                await Navigator.push(
                                              context,

                                              MaterialPageRoute(
                                                builder: (context) =>
                                                    EditUser(
                                                  userId:
                                                      user['User_Id'] as int,
                                                ),
                                              ),
                                            );

                                            if (!mounted) return;

                                            if (result == true) {
                                              await loadUsers();
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
