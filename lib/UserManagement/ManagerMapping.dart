
import 'package:billbuddy/DatabaseTable/database_table.dart';

class ManagerBranchManagerDatabase {

  // Fetch Active Branch Managers
  static Future<List<Map<String, dynamic>>> getBranchManagers() async {
    final db = await DatabaseTable.instance.database;

    return await db.query(
      'Users',
      columns: ['User_Id', 'User_Name'],
      where: 'User_TypeId = ? AND Is_Active = ?',
      whereArgs: [3, 1],
    );
  }

  // Check already assigned Branch Managers
  static Future<List<Map<String, dynamic>>> getAlreadyAssignedBranchManagers(
    List<int> branchManagerIds,
  ) async {
    final db = await DatabaseTable.instance.database;

    if (branchManagerIds.isEmpty) return [];

    final placeholders = List.filled(
      branchManagerIds.length,
      '?',
    ).join(',');

    return await db.rawQuery('''
      SELECT DISTINCT
        U.User_Id,
        U.User_Name
      FROM Users U
      INNER JOIN Manager_BranchManager M
        ON U.User_Id = M.BranchManager_User_Id
      WHERE U.User_Id IN ($placeholders)
    ''', branchManagerIds);
  }

  // Save Manager - Branch Manager Mapping
  static Future<void> addBranchManagerMapping({
    required int managerUserId,
    required List<int> branchManagerIds,
  }) async {
    final db = await DatabaseTable.instance.database;

    await db.transaction((txn) async {
      for (final branchManagerId in branchManagerIds) {
        await txn.insert(
          'Manager_BranchManager',
          {
            'Manager_User_Id': managerUserId,
            'BranchManager_User_Id': branchManagerId,
          },
        );
      }
    });
  }

  // Get mapped Branch Managers
  static Future<List<Map<String, dynamic>>> getMappedBranchManagers(
    int managerUserId,
  ) async {
    final db = await DatabaseTable.instance.database;

    return await db.rawQuery('''
      SELECT
        U.User_Id,
        U.User_Name
      FROM Users U
      INNER JOIN Manager_BranchManager M
        ON U.User_Id = M.BranchManager_User_Id
      WHERE M.Manager_User_Id = ?
    ''', [managerUserId]);
  }
}
