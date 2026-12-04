import 'package:billbuddy/DatabaseTable/database_table.dart';

class UserDatabase {
  static Future<int> addUser({
    required String userName,
    required String email,
    required String password,
    required String confirmPassword,
    required int counterId,
    required int userTypeId,
    required int isActive,
  }) async {
    final db = await DatabaseTable.instance.database;

    // Check duplicate username
    final existingUser = await db.query(
      'Users',
      where: 'LOWER(User_Name) = LOWER(?)',
      whereArgs: [userName.trim()],
    );

    if (existingUser.isNotEmpty) {
      throw Exception('Username already exists. Please use another username.');
    }

    // Check duplicate email
    final existingEmail = await db.query(
      'Users',
      where: 'LOWER(Email_Id) = LOWER(?)',
      whereArgs: [email.trim()],
    );

    if (existingEmail.isNotEmpty) {
      throw Exception('Email ID already exists. Please use another email.');
    }

    // Insert user
    return await db.insert('Users', {
      'User_Name': userName.trim(),
      'Email_Id': email.trim(),
      'PassWord': password,
      'Confirm_Password': confirmPassword,
      'Counter_Id': counterId,
      'User_TypeId': userTypeId,
      'Is_Active': isActive,
    });
  }

  // Get All Users
  static Future<List<Map<String, dynamic>>> getAllUsers() async {
    final db = await DatabaseTable.instance.database;

    final result = await db.rawQuery('''
    SELECT
      U.User_Id,
      U.User_Name,
      U.Email_Id,
      U.Is_Active,
      UT.User_TypeName,
      C.Counter_Name
    FROM Users U

    LEFT JOIN User_Type UT
      ON U.User_TypeId = UT.User_TypeId

    LEFT JOIN Counter C
      ON U.Counter_Id = C.Counter_Id

    ORDER BY U.User_Id DESC
  ''');

    return result;
  }

  // Get User Details by User ID
  // Get User Details by User ID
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
      T.User_TypeName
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

  // Get Active Counters
  static Future<List<Map<String, dynamic>>> getActiveCounters() async {
    final db = await DatabaseTable.instance.database;

    return await db.query(
      'Counter',
      where: 'Is_Active = ?',
      whereArgs: [1],
      orderBy: 'Counter_Name ASC',
    );
  }
  // Update Existing User

  static Future<int> updateUser({
    required int userId,
    required String userName,
    required String email,
    required int counterId,
    required int userTypeId,
    required int isActive,
    String? password,
    String? confirmPassword,
  }) async {
    final db = await DatabaseTable.instance.database;

    Map<String, dynamic> updateData = {
      'User_Name': userName,
      'Email_Id': email,
      'Counter_Id': counterId,
      'User_TypeId': userTypeId,
      'Is_Active': isActive,
    };

    // Update password only when entered
    if (password != null && password.isNotEmpty) {
      updateData['PassWord'] = password;
      updateData['Confirm_Password'] = confirmPassword;
    }

    return await db.update(
      'Users',
      updateData,
      where: 'User_Id = ?',
      whereArgs: [userId],
    );
  }
}
