
import 'dart:io';

import 'package:billbuddy/CheckUsers/UserModePage.dart';
import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/Login/login.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as p;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Widget initialPage = const UserMode();

  try {
    final prefs = await SharedPreferences.getInstance();

    // Get previously saved User Mode
    final selectedMode = prefs.getString('user_mode');

    // First time opening the app
    if (selectedMode == null) {
      runApp(MyApp(initialPage: initialPage));
      return;
    }

    // MULTI USER
    if (selectedMode == 'Multi Users') {
      final networkPath = prefs.getString('network_path') ?? '';

      if (networkPath.isEmpty) {
        runApp(MyApp(initialPage: initialPage));
        return;
      }

      // Check network folder
      final folder = Directory(networkPath);

      if (!await folder.exists()) {
        runApp(MyApp(initialPage: initialPage));
        return;
      }

      // Check database file
      final dbFile = File(p.join(networkPath, 'billbox.db'));

      if (!await dbFile.exists()) {
        runApp(MyApp(initialPage: initialPage));
        return;
      }

      // Set network database path BEFORE opening database
      await DatabaseTable.instance.setNetworkDatabasePath(
        networkPath,
      );
    } else {
      // SINGLE USER
      await DatabaseTable.instance.setNetworkDatabasePath(null);
    }

    // Open the correct database
    final db = await DatabaseTable.instance.database;

    // Check whether Admin registration is completed
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS UserCount FROM Users',
    );

    final userCount = result.first['UserCount'] as int;

    if (userCount > 0) {
      // Registration completed → Login
      initialPage = const LoginPage();
    } else {
      // Registration incomplete → User Mode
      initialPage = const UserMode();
    }
  } catch (e) {
    debugPrint('App Startup Error: $e');

    // If database cannot be accessed, show User Mode
    initialPage = const UserMode();
  }

  runApp(MyApp(initialPage: initialPage));
}

class MyApp extends StatelessWidget {
  final Widget initialPage;

  const MyApp({
    super.key,
    required this.initialPage,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: initialPage,
    );
  }
}
