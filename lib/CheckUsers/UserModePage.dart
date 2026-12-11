// ignore_for_file: deprecated_member_use

import 'dart:io';

import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/Login/login.dart';
import 'package:billbuddy/SignUp/sign_up.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as p;

class UserMode extends StatefulWidget {
  const UserMode({super.key});

  @override
  State<UserMode> createState() => _UserModeState();
}

class _UserModeState extends State<UserMode> {
  String selectedMode = 'Single User';

  final TextEditingController networkPathController = TextEditingController();
  final FocusNode tryAgainFocusNode = FocusNode();

  bool isLoading = true;

  // SharedPreferences keys
  static const String modeKey = 'user_mode';
  static const String pathKey = 'network_path';

  @override
  void initState() {
    super.initState();
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;

    loadSavedSettings();
  }

  // STEP 1: Load previously saved settings
  Future<void> loadSavedSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      selectedMode = prefs.getString(modeKey) ?? 'Single User';

      networkPathController.text = prefs.getString(pathKey) ?? '';

      isLoading = false;
    });
  }

  // STEP 2: Save settings locally
  Future<void> saveSettings() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(modeKey, selectedMode);

    if (selectedMode == 'Multi Users') {
      await prefs.setString(pathKey, networkPathController.text.trim());
    }

    debugPrint('User Mode Saved: $selectedMode');

    debugPrint('Network Path Saved: ${networkPathController.text}');
  }

  @override
  void dispose() {
    networkPathController.dispose();
    tryAgainFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 234, 234, 234),

      appBar: AppBar(
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        title: Text(
          'Bill Buddy',
          style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),

      body: Center(
        child: SizedBox(
          width: 400,

          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Center(
                child: Text(
                  'User Mode',
                  style: GoogleFonts.poppins(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: Colors.indigo,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              buildUserModeSelection(),

              // Show Network Path only for Multi Users
              if (selectedMode == 'Multi Users') ...[
                const SizedBox(height: 15),

                Text(
                  'Network Database Path',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 8),

                TextField(
                  controller: networkPathController,

                  decoration: InputDecoration(
                    hintText: 'Enter the Newtork path here',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),

                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),

                    prefixIcon: const Icon(Icons.folder_shared),
                  ),
                ),
              ],

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                height: 45,

                child: ElevatedButton(
                  onPressed: continueButton,

                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                  ),

                  child: Text(
                    'Continue',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // User Mode Selection
  Widget buildUserModeSelection() {
    return Column(
      children: [
        RadioListTile<String>(
          title: Text('Single User', style: GoogleFonts.poppins(fontSize: 16)),

          value: 'Single User',

          groupValue: selectedMode,
          activeColor: Colors.indigo,

          onChanged: (value) {
            setState(() {
              selectedMode = value!;
            });
          },
        ),

        RadioListTile<String>(
          title: Text('Multi Users', style: GoogleFonts.poppins(fontSize: 16)),

          value: 'Multi Users',
          groupValue: selectedMode,
          activeColor: Colors.indigo,

          onChanged: (value) {
            setState(() {
              selectedMode = value!;
            });
          },
        ),
      ],
    );
  }

  // Continue Button
  Future<void> continueButton() async {
    // MULTI USER
    if (selectedMode == 'Multi Users') {
      final folderPath = networkPathController.text.trim();

      // 1. Check empty path
      if (folderPath.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter Network Database Path'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      try {
        // 2. Check Network Folder Exists
        final dbFolder = Directory(folderPath);

        if (!await dbFolder.exists()) {
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Network folder is not accessible. Check the path and sharing permissions.',
              ),
              backgroundColor: Colors.red,
            ),
          );

          return;
        }

        // 3. Check Database File Exists
        final dbFile = File(p.join(folderPath, 'billbox.db'));

        final bool databaseExists = await dbFile.exists();

        // 4. Configure Network Database Path
        await DatabaseTable.instance.setNetworkDatabasePath(folderPath);

        // 5. If Database Does Not Exist
        if (!databaseExists) {
          if (!mounted) return;

          final bool? createDatabase = await showDialog<bool>(
            context: context,
            barrierDismissible: false,

            builder: (dialogContext) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (tryAgainFocusNode.context != null &&
                    tryAgainFocusNode.canRequestFocus) {
                  tryAgainFocusNode.requestFocus();

                  debugPrint('Try Again Focus: ${tryAgainFocusNode.hasFocus}');
                }
              });

              return AlertDialog(
                title: const Text('Database Not Found'),
                icon: Icon(Icons.error_outline, size: 30, color: Colors.orange),

                content: const Text(
                  'Database does not exist in the given Network Path.\n\n'
                  'Do you want to create a new database?',
                ),

                actions: [
                  // OK
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext, true);
                    },
                    child: const Text('OK'),
                  ),
                  // Try Again Later
                  TextButton(
                    focusNode: tryAgainFocusNode,
                    autofocus: true,

                    onPressed: () {
                      Navigator.pop(dialogContext, false);
                    },
                    child: const Text('Try Again Later'),
                  ),
                ],
              );
            },
          );

          // User selected Try Again Later
          if (createDatabase != true) {
            return;
          }
        }

        // 6. Open Existing Database or Create New Database
        final db = await DatabaseTable.instance.database;

        // 7. Check whether Admin registration is completed
        final result = await db.rawQuery(
          'SELECT COUNT(*) AS UserCount FROM Users',
        );

        final userCount = (result.first['UserCount'] as num?)?.toInt() ?? 0;
        final bool isRegistered = userCount > 0;

        // 8. Save Settings
        await saveSettings();

        if (!mounted) return;

        // 9. Navigate based on registration status
        if (isRegistered) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginPage()),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SignUpPage()),
          );
        }
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Database Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
    // SINGLE USER
    //   else {
    //     // Reset Network Database Path
    //     await DatabaseTable.instance.setNetworkDatabasePath(null);
    //     await saveSettings();
    //     if (!mounted) return;
    //     Navigator.push(
    //       context,
    //       MaterialPageRoute(builder: (context) => const LoginPage()),
    //     );
    //   }
    // SINGLE USER
    else {
      try {
        await DatabaseTable.instance.setNetworkDatabasePath(null);

        final db = await DatabaseTable.instance.database;

        final result = await db.rawQuery(
          'SELECT COUNT(*) AS UserCount FROM Users',
        );

        final userCount = (result.first['UserCount'] as num?)?.toInt() ?? 0;

        await saveSettings();

        if (!mounted) return;

        if (userCount > 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginPage()),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SignUpPage()),
          );
        }
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Database Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
