import 'package:billbuddy/DatabaseTable/database_table.dart';

class UserDatabase {
  // =========================================================
  // ADD USER
  // =========================================================

  static Future<int> addUser({
    required String userName,
    required String email,
    required String password,
    required String confirmPassword,
    required int? counterId,
    required int userTypeId,
    required int isActive,
    List<int>? selectedCounterIds,
    List<int>? selectedBranchManagerIds,
  }) async {
    final db = await DatabaseTable.instance.database;

    return await db.transaction((txn) async {
      // Check duplicate username
      final existingUser = await txn.query(
        'Users',
        where: 'LOWER(User_Name) = LOWER(?)',
        whereArgs: [userName.trim()],
      );

      if (existingUser.isNotEmpty) {
        throw Exception(
          'Username already exists. Please use another username.',
        );
      }

      // Check duplicate email
      final existingEmail = await txn.query(
        'Users',
        where: 'LOWER(Email_Id) = LOWER(?)',
        whereArgs: [email.trim()],
      );

      if (existingEmail.isNotEmpty) {
        throw Exception('Email ID already exists. Please use another email.');
      }

      // Get selected role name
      final roleResult = await txn.query(
        'User_Type',
        columns: ['User_TypeName'],
        where: 'User_TypeId = ?',
        whereArgs: [userTypeId],
      );

      if (roleResult.isEmpty) {
        throw Exception('Invalid user role.');
      }

      final roleName = roleResult.first['User_TypeName']
          .toString()
          .trim()
          .toLowerCase();

      final counterIds = selectedCounterIds ?? [];
      final branchManagerIds = selectedBranchManagerIds ?? [];

      int? assignedCounterId;

      // User Counter
      if (roleName == 'user counter') {
        if (counterId == null) {
          throw Exception('Please select a counter.');
        }

        assignedCounterId = counterId;
      }
      // Branch Manager
      else if (roleName == 'branch manager') {
        if (counterIds.isEmpty) {
          throw Exception('Please select at least one counter.');
        }

        assignedCounterId = null;
      }
      // Manager
      else if (roleName == 'manager') {
        if (branchManagerIds.isEmpty) {
          throw Exception('Please select at least one Branch Manager.');
        }

        assignedCounterId = null;
      }
      // Admin
      else {
        assignedCounterId = null;
      }

      // Insert User
      final userId = await txn.insert('Users', {
        'User_Name': userName.trim(),
        'Email_Id': email.trim(),
        'PassWord': password,
        'Confirm_Password': confirmPassword,
        'Counter_Id': assignedCounterId,
        'User_TypeId': userTypeId,
        'Is_Active': isActive,
      });

      // Branch Manager - Duplicate Counter Validation
      if (roleName == 'branch manager') {
        final uniqueCounterIds = counterIds.toSet().toList();

        final placeholders = List.filled(
          uniqueCounterIds.length,
          '?',
        ).join(',');

        final assignedCounters = await txn.rawQuery('''
          SELECT DISTINCT
            C.Counter_Name,
            U.User_Name

          FROM BM_Mapping BM

          INNER JOIN Users U
            ON U.User_Id = BM.User_Id

          INNER JOIN Counter C
            ON C.Counter_Id = BM.Counter_Id

          WHERE BM.Counter_Id IN ($placeholders)
            AND U.User_TypeId = 3
            AND U.Is_Active = 1

        ''', uniqueCounterIds);

        if (assignedCounters.isNotEmpty) {
          final names = assignedCounters
              .map(
                (row) =>
                    '${row['Counter_Name']} (Assigned to ${row['User_Name']})',
              )
              .join('\n');

          throw Exception(
            'Some counters are already assigned to another Branch Manager:\n$names',
          );
        }
      }

      // Branch Manager - Counter Mapping
      if (roleName == 'branch manager') {
        for (final counterId in counterIds.toSet()) {
          await txn.insert('BM_Mapping', {
            'User_Id': userId,
            'Counter_Id': counterId,
          });
        }
      }

      // Manager - Branch Manager Mapping
      if (roleName == 'manager') {
        for (final branchManagerId in branchManagerIds.toSet()) {
          // Get BM_Id from BM_Mapping
          final bmMappings = await txn.query(
            'BM_Mapping',
            columns: ['BM_Id'],
            where: 'User_Id = ?',
            whereArgs: [branchManagerId],
          );

          if (bmMappings.isEmpty) {
            throw Exception(
              'No counters assigned to Branch Manager: $branchManagerId',
            );
          }

          for (final bm in bmMappings) {
            final bmId = bm['BM_Id'] as int;

            // Check whether BM is already assigned
            final existingMapping = await txn.query(
              'Manager_Mapping',
              where: 'BM_Id = ?',
              whereArgs: [bmId],
            );

            if (existingMapping.isNotEmpty) {
              throw Exception(
                'This Branch Manager is already assigned to another Manager.',
              );
            }

            await txn.insert('Manager_Mapping', {
              'User_Id': userId,
              'BM_Id': bmId,
            });
          }
        }
      }

      return userId;
    });
  }

  // =========================================================
  // GET ALL USERS
  // =========================================================

  static Future<List<Map<String, dynamic>>> getAllUsers() async {
    final db = await DatabaseTable.instance.database;

    return await db.rawQuery('''
      SELECT
        U.User_Id,
        U.User_Name,
        U.Email_Id,
        U.Is_Active,
        U.User_TypeId,
        UT.User_TypeName,

        (
          SELECT GROUP_CONCAT(C.Counter_Name, '|||')
          FROM Counter C
          WHERE C.Counter_Id IN (
            SELECT BM.Counter_Id
            FROM BM_Mapping BM
            WHERE BM.User_Id = U.User_Id

            UNION

            SELECT U.Counter_Id
            WHERE U.Counter_Id IS NOT NULL
          )
        ) AS Counter_Names

      FROM Users U

      LEFT JOIN User_Type UT
        ON U.User_TypeId = UT.User_TypeId

      ORDER BY U.User_Id DESC
    ''');
  }

  // =========================================================
  // GET USER DETAILS BY USER ID
  // =========================================================

  static Future<Map<String, dynamic>?> getUserById(int userId) async {
    final db = await DatabaseTable.instance.database;

    final result = await db.rawQuery(
      '''
      SELECT
        U.User_Id,
        U.User_Name,
        U.Email_Id,
        U.PassWord,
        U.Confirm_Password,
        U.Counter_Id,
        U.User_TypeId,
        U.Is_Active,
        C.Counter_Name,
        T.User_TypeName,

        (
          SELECT GROUP_CONCAT(BM.Counter_Id)
          FROM BM_Mapping BM
          WHERE BM.User_Id = U.User_Id
        ) AS Assigned_Counter_Ids,

        (
          SELECT GROUP_CONCAT(C2.Counter_Name, ', ')
          FROM BM_Mapping BM
          INNER JOIN Counter C2
            ON BM.Counter_Id = C2.Counter_Id
          WHERE BM.User_Id = U.User_Id
        ) AS Assigned_Counters

      FROM Users U

      LEFT JOIN Counter C
        ON U.Counter_Id = C.Counter_Id

      LEFT JOIN User_Type T
        ON U.User_TypeId = T.User_TypeId

      WHERE U.User_Id = ?
    ''',
      [userId],
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first;
  }

  // =========================================================
  // GET ACTIVE COUNTERS
  // =========================================================

  static Future<List<Map<String, dynamic>>> getActiveCounters() async {
    final db = await DatabaseTable.instance.database;

    return await db.query(
      'Counter',
      where: 'Is_Active = ?',
      whereArgs: [1],
      orderBy: 'Counter_Name ASC',
    );
  }
  // GET ACTIVE COUNTERS WITH ASSIGNMENT STATUS

  static Future<List<Map<String, dynamic>>> getCountersWithAssignmentStatus({
    int? excludeUserId,
  }) async {
    final db = await DatabaseTable.instance.database;

    return await db.rawQuery(
      '''
    SELECT
      C.Counter_Id,
      C.Counter_Name,

      CASE
        WHEN EXISTS (
          SELECT 1
          FROM BM_Mapping BM
          WHERE BM.Counter_Id = C.Counter_Id
            AND (? IS NULL OR BM.User_Id != ?)
        )
        THEN 1
        ELSE 0
      END AS Is_Assigned

    FROM Counter C

    WHERE C.Is_Active = 1
      AND (
        EXISTS (
          SELECT 1
          FROM Users U
          WHERE U.Counter_Id = C.Counter_Id
            AND U.User_TypeId = 4
            AND U.Is_Active = 1
        )
        OR EXISTS (
          SELECT 1
          FROM BM_Mapping BM2
          WHERE BM2.Counter_Id = C.Counter_Id
            AND BM2.User_Id = ?
        )
      )

    ORDER BY C.Counter_Name ASC
  ''',
      [excludeUserId, excludeUserId, excludeUserId],
    );
  }
  // =========================================================
  // GET BRANCH MANAGER ASSIGNED COUNTER IDS
  // =========================================================

  static Future<List<int>> getAssignedCounterIds(int userId) async {
    final db = await DatabaseTable.instance.database;

    final result = await db.query(
      'BM_Mapping',
      columns: ['Counter_Id'],
      where: 'User_Id = ?',
      whereArgs: [userId],
    );

    return result.map((row) => row['Counter_Id'] as int).toList();
  }

  // =========================================================
  // GET MANAGER ASSIGNED BRANCH MANAGER IDS
  // =========================================================

  static Future<List<int>> getAssignedBranchManagerIds(
    int managerUserId,
  ) async {
    final db = await DatabaseTable.instance.database;

    final result = await db.rawQuery(
      '''
      SELECT DISTINCT BM.User_Id
      FROM Manager_Mapping MM

      INNER JOIN BM_Mapping BM
        ON MM.BM_Id = BM.BM_Id

      WHERE MM.User_Id = ?
    ''',
      [managerUserId],
    );

    return result.map((row) => row['User_Id'] as int).toList();
  }

  // =========================================================
  // GET USER ACCESSIBLE COUNTER IDS FOR SALES REPORT
  // =========================================================

  static Future<List<int>> getSalesReportCounterIds(
    int userId,
    int userTypeId,
  ) async {
    final db = await DatabaseTable.instance.database;

    // Admin - All Counters
    if (userTypeId == 1) {
      final result = await db.query('Counter', columns: ['Counter_Id']);

      return result.map((row) => row['Counter_Id'] as int).toList();
    }

    // Manager - Counters under mapped Branch Managers
    if (userTypeId == 2) {
      final result = await db.rawQuery(
        '''
      SELECT DISTINCT BM.Counter_Id
      FROM Manager_Mapping MM

      INNER JOIN BM_Mapping BM
        ON MM.BM_Id = BM.BM_Id

      WHERE MM.User_Id = ?
    ''',
        [userId],
      );

      return result.map((row) => row['Counter_Id'] as int).toList();
    }

    // Branch Manager - All assigned Counters
    if (userTypeId == 3) {
      final result = await db.query(
        'BM_Mapping',
        columns: ['Counter_Id'],
        where: 'User_Id = ?',
        whereArgs: [userId],
      );

      return result.map((row) => row['Counter_Id'] as int).toList();
    }

    // Normal User - Single Counter
    if (userTypeId == 4) {
      final result = await db.query(
        'Users',
        columns: ['Counter_Id'],
        where: 'User_Id = ?',
        whereArgs: [userId],
      );

      if (result.isEmpty || result.first['Counter_Id'] == null) {
        return [];
      }

      return [result.first['Counter_Id'] as int];
    }

    return [];
  }

  // =========================================================
  // UPDATE USER
  // =========================================================

  static Future<int> updateUser({
    required int userId,
    required String userName,
    required String email,
    required int? counterId,
    required int userTypeId,
    required int isActive,
    List<int>? selectedCounterIds,
    List<int>? selectedBranchManagerIds,
    String? password,
    String? confirmPassword,
  }) async {
    final db = await DatabaseTable.instance.database;

    return await db.transaction((txn) async {
      // Get selected role name
      final roleResult = await txn.query(
        'User_Type',
        columns: ['User_TypeName'],
        where: 'User_TypeId = ?',
        whereArgs: [userTypeId],
      );

      if (roleResult.isEmpty) {
        throw Exception('Invalid user role.');
      }

      final roleName = roleResult.first['User_TypeName']
          .toString()
          .trim()
          .toLowerCase();

      final counterIds = selectedCounterIds ?? [];
      final branchManagerIds = selectedBranchManagerIds ?? [];

      int? assignedCounterId;

      // User Counter
      if (roleName == 'user counter') {
        if (counterId == null) {
          throw Exception('Please select a counter.');
        }

        assignedCounterId = counterId;
      }
      // Branch Manager
      else if (roleName == 'branch manager') {
        if (counterIds.isEmpty) {
          throw Exception('Please select at least one counter.');
        }

        assignedCounterId = null;
      }
      // Manager
      else if (roleName == 'manager') {
        if (branchManagerIds.isEmpty) {
          throw Exception('Please select at least one Branch Manager.');
        }

        assignedCounterId = null;
      }
      // Admin
      else {
        assignedCounterId = null;
      }

      // Update User Details
      final updateData = <String, dynamic>{
        'User_Name': userName.trim(),
        'Email_Id': email.trim(),
        'Counter_Id': assignedCounterId,
        'User_TypeId': userTypeId,
        'Is_Active': isActive,
      };
      print('========== UPDATE USER DEBUG ==========');
      print('USER ID: $userId');
      print('IS ACTIVE VALUE RECEIVED: $isActive');

      // Update password only when entered
      if (password != null && password.isNotEmpty) {
        updateData['PassWord'] = password;
        updateData['Confirm_Password'] = confirmPassword;
      }

      final updatedRows = await txn.update(
        'Users',
        updateData,
        where: 'User_Id = ?',
        whereArgs: [userId],
      );
      
      print('UPDATED ROWS: $updatedRows');

      final verifyUser = await txn.query(
        'Users',
        columns: ['User_Id', 'User_Name', 'Is_Active'],
        where: 'User_Id = ?',
        whereArgs: [userId],
      );

      print('USER DATABASE AFTER UPDATE: $verifyUser');

      // Get existing Managers assigned to this Branch Manager
      final previousManagerRows = await txn.rawQuery(
        '''
        SELECT DISTINCT MM.User_Id
        FROM Manager_Mapping MM

        INNER JOIN BM_Mapping BM
          ON MM.BM_Id = BM.BM_Id

        WHERE BM.User_Id = ?
      ''',
        [userId],
      );

      final previousManagerIds = previousManagerRows
          .map((row) => row['User_Id'] as int)
          .toSet();

      // Delete old Manager mappings that reference this
      // Branch Manager's BM_Mapping rows
      await txn.delete(
        'Manager_Mapping',
        where: '''
          BM_Id IN (
            SELECT BM_Id
            FROM BM_Mapping
            WHERE User_Id = ?
          )
        ''',
        whereArgs: [userId],
      );

      // Delete old Branch Manager Counter mappings
      await txn.delete('BM_Mapping', where: 'User_Id = ?', whereArgs: [userId]);

      // Insert new Branch Manager Counter mappings
      if (roleName == 'branch manager') {
        for (final id in counterIds.toSet()) {
          await txn.insert('BM_Mapping', {'User_Id': userId, 'Counter_Id': id});
        }

        // Restore previous Manager assignments
        // to the new BM_Mapping rows
        if (previousManagerIds.isNotEmpty) {
          final newBmMappings = await txn.query(
            'BM_Mapping',
            columns: ['BM_Id'],
            where: 'User_Id = ?',
            whereArgs: [userId],
          );

          for (final managerId in previousManagerIds) {
            for (final bm in newBmMappings) {
              await txn.insert('Manager_Mapping', {
                'User_Id': managerId,
                'BM_Id': bm['BM_Id'],
              });
            }
          }
        }
      }

      // Delete old Branch Managers assigned to this Manager
      await txn.delete(
        'Manager_Mapping',
        where: 'User_Id = ?',
        whereArgs: [userId],
      );

      // Insert new Manager - Branch Manager mappings
      if (roleName == 'manager') {
        for (final branchManagerId in branchManagerIds.toSet()) {
          final bmMappings = await txn.query(
            'BM_Mapping',
            columns: ['BM_Id'],
            where: 'User_Id = ?',
            whereArgs: [branchManagerId],
          );

          if (bmMappings.isEmpty) {
            throw Exception(
              'No counters assigned to Branch Manager: $branchManagerId',
            );
          }

          for (final bm in bmMappings) {
            await txn.insert('Manager_Mapping', {
              'User_Id': userId,
              'BM_Id': bm['BM_Id'],
            });
          }
        }
      }

      return updatedRows;
    });
  }

  // =========================================================
  // GET ALL ACTIVE BRANCH MANAGERS
  // =========================================================

  // Active Branch Managers with assignment status
  static Future<List<Map<String, dynamic>>>
  getBranchManagersWithAssignmentStatus({int? excludeManagerUserId}) async {
    final db = await DatabaseTable.instance.database;

    return await db.rawQuery(
      '''
    SELECT
      U.User_Id,
      U.User_Name,
      U.Email_Id,

      CASE
        WHEN EXISTS (
          SELECT 1
          FROM BM_Mapping BM
          INNER JOIN Manager_Mapping MM
            ON MM.BM_Id = BM.BM_Id
          WHERE BM.User_Id = U.User_Id
            AND (? IS NULL OR MM.User_Id != ?)
        )
        THEN 1
        ELSE 0
      END AS Is_Assigned

    FROM Users U

    INNER JOIN User_Type UT
      ON U.User_TypeId = UT.User_TypeId

    WHERE LOWER(UT.User_TypeName) = 'branch manager'
      AND U.Is_Active = 1

    ORDER BY U.User_Name ASC
  ''',
      [excludeManagerUserId, excludeManagerUserId],
    );
  }
  // =========================================================
  // GET ALREADY ASSIGNED COUNTERS
  // =========================================================

  static Future<List<Map<String, dynamic>>> getAlreadyAssignedCounters(
    List<int> counterIds, {
    int? excludeUserId,
  }) async {
    final db = await DatabaseTable.instance.database;

    if (counterIds.isEmpty) return [];

    final placeholders = List.filled(counterIds.length, '?').join(',');

    return await db.rawQuery(
      '''
    SELECT DISTINCT
      C.Counter_Id,
      C.Counter_Name,
      U.User_Name

    FROM Counter C

    INNER JOIN BM_Mapping BM
      ON BM.Counter_Id = C.Counter_Id

    INNER JOIN Users U
      ON U.User_Id = BM.User_Id

    WHERE C.Counter_Id IN ($placeholders)
      AND (? IS NULL OR U.User_Id != ?)

  ''',
      [...counterIds, excludeUserId, excludeUserId],
    );
  }

  // Check whether Branch Managers are already assigned
  static Future<List<Map<String, dynamic>>> getAlreadyAssignedBranchManagers(
    List<int> branchManagerIds, {
    int? excludeManagerUserId,
  }) async {
    final db = await DatabaseTable.instance.database;

    if (branchManagerIds.isEmpty) return [];

    final placeholders = List.filled(branchManagerIds.length, '?').join(',');

    final args = <dynamic>[...branchManagerIds];

    String excludeCondition = '';

    if (excludeManagerUserId != null) {
      excludeCondition = 'AND MM.User_Id != ?';
      args.add(excludeManagerUserId);
    }

    return await db.rawQuery('''
    SELECT DISTINCT
      BM_User.User_Id,
      BM_User.User_Name
    FROM BM_Mapping BM
    INNER JOIN Manager_Mapping MM
      ON BM.BM_Id = MM.BM_Id
    INNER JOIN Users BM_User
      ON BM.User_Id = BM_User.User_Id
    WHERE BM.User_Id IN ($placeholders)
      $excludeCondition
  ''', args);
  }
}
