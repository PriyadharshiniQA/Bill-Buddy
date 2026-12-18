import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart' as mobile;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

class DatabaseTable {
  /*Singleton object - means create one object from the entitre class using internal constructor . 
  beginning with _ means private to that library._internal() is a private constructor.*/
  static final DatabaseTable instance = DatabaseTable._internal();
  DatabaseTable._internal();

  /*? → Initially nullable. _database → Private variable.*/
  static mobile.Database? _database;
  // Network database folder path for multi user
  static String? networkDatabasePath;

  Future<void> setNetworkDatabasePath(String? path) async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }

    networkDatabasePath = (path == null || path.trim().isEmpty)
        ? null
        : path.trim();
  }

  /*Database access . If the Database is already have , it can be reusable or can be initialize.
  Check already have database, 'yes' means returning the existing database or move next step.
  */

  Future<mobile.Database> get database async {
    if (_database != null) {
      debugPrint('Loading Existing Database');
      return _database!;
    }

    _database = await _initDatabase();

    return _database!;
  }

  Future<mobile.Database> _initDatabase() async {
    if (defaultTargetPlatform == TargetPlatform.windows) {
      ffi.sqfliteFfiInit();
      ffi.databaseFactory = ffi.databaseFactoryFfi;

      late String dbPath;

      // MULTI USER
      if (networkDatabasePath != null) {
        final dbFolder = Directory(networkDatabasePath!);

        if (!await dbFolder.exists()) {
          throw Exception('Network folder is not accessible');
        }

        dbPath = join(dbFolder.path, 'billbox.db');

        debugPrint('Multi User DB: $dbPath');
      }
      // SINGLE USER
      else {
        final dbFolder = Directory(r'dataNew\database');

        if (!await dbFolder.exists()) {
          await dbFolder.create(recursive: true);
        }

        dbPath = join(dbFolder.path, 'billbox.db');

        debugPrint('Single User DB: $dbPath');
      }

      return await ffi.databaseFactory.openDatabase(
        dbPath,
        options: mobile.OpenDatabaseOptions(
          version: 1,
          onConfigure: (db) async {
            await db.execute('PRAGMA foreign_keys = ON');
          },
          onCreate: _createTables,
          // onUpgrade: (db, oldVersion, newVersion) async {
          //   if (oldVersion < 2) {
          //     await db.execute(
          //       'ALTER TABLE Bill_Header ADD COLUMN User_Id INTEGER',
          //     );
          //   }
          // },
        ),
      );
    }
    // ANDROID
    else {
      final dbFolder = await mobile.getDatabasesPath();

      final dbPath = join(dbFolder, 'billbox.db');

      debugPrint('Mobile DB: $dbPath');

      return await mobile.openDatabase(
        dbPath,
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createTables,
        // onUpgrade: (db, oldVersion, newVersion) async {
        //   if (oldVersion < 2) {
        //     await db.execute(
        //       'ALTER TABLE Bill_Header ADD COLUMN User_Id INTEGER',
        //     );
        //   }
        // },
      );
    }
  }

  //create all tables
  Future<void> _createTables(mobile.Database db, int version) async {
    // 1. Items Menu Table
    await db.execute('''
      CREATE TABLE Items_Menu (

        Item_Menu_Id INTEGER PRIMARY KEY AUTOINCREMENT,

        Item_Name TEXT NOT NULL unique,

        Price NUMERIC NOT NULL,

        GST_Perc NUMERIC(4,2)Null,

        Is_Active Integer NOT NULL default 1
        

      )
    ''');

    // 2. Mode of Bill Table
    await db.execute('''
      CREATE TABLE Mode_of_Bill (

        Bill_Mode_Id INTEGER PRIMARY KEY AUTOINCREMENT,

        Bill_Mode_Name TEXT NOT NULL unique,

        Bill_Prefix TEXT NOT NULL,
        Is_Active Integer not null default 1

      )
    ''');

    //User Type

    await db.execute('''Create Table User_Type(
    User_TypeId integer Primary Key AutoIncrement,
    User_TypeName Text ,
    Is_Active integer not null default 1
    
    )''');

    //Counter
    await db.execute('''Create Table Counter(
    Counter_Id integer Primary Key AutoIncrement,
    Counter_Name Text Unique Not null,
    Is_Active integer not null default 1
    
    )''');

    //User Table
    await db.execute('''Create Table Users(
      User_Id integer Primary Key AutoIncrement,
      User_Name Text Unique not null,
      Email_Id Text Unique not null,
      PassWord Text  not null,
      Confirm_Password Text not null,
      Counter_Id integer null,
      Is_Active integer not null default 1,
      User_TypeId integer null,
      Foreign key (Counter_Id)
      References Counter (Counter_Id),
      Foreign key (User_TypeId)
      references User_Type (User_TypeId)
      
      )''');

    // Branch Manager Mapping Table
    await db.execute('''Create Table BM_Mapping(
    BM_Id integer Primary Key AutoIncrement,
    User_Id integer not null,
     Counter_Id integer not null Unique,
     Foreign Key (User_Id)
     references Users (User_Id),

     Foreign key (Counter_Id)
     references Counter(Counter_Id)
     
     )''');

    //Manager Mapping Table
    await db.execute('''Create Table Manager_Mapping(
     MM_Id integer Primary key AutoIncrement,
     User_Id integer not null,
     BM_Id integer not null Unique,

     Foreign key (User_Id)
     references Users (User_Id),

     Foreign Key (BM_Id)
     references BM_Mapping (BM_Id)
     
     )''');

    // 3. Bill Header Table
    await db.execute('''
      CREATE TABLE Bill_Header (

        Bill_Id INTEGER PRIMARY KEY AUTOINCREMENT,

        Bill_No TEXT NOT NULL UNIQUE,

        Customer_Name TEXT null,

        Contact_No TEXT null,
        User_Id INTEGER NOT NULL,

        Total_Amount NUMERIC(10,2) NOT NULL,

        Bill_Date TEXT  NOT NULL,

        Bill_Mode_Id INTEGER NOT NULL,
        Counter_Id integer null,

        FOREIGN KEY (Bill_Mode_Id)
        REFERENCES Mode_of_Bill(Bill_Mode_Id),

        Foreign key (Counter_Id)
        references Counter(Counter_Id),

        FOREIGN KEY (User_Id)
REFERENCES Users(User_Id)

      )
    ''');

    // 4. Bill Details Table
    await db.execute('''
      CREATE TABLE Bill_Details (

        Bill_Detail_Id INTEGER PRIMARY KEY AUTOINCREMENT,

        Bill_Id INTEGER NOT NULL,

        Item_Menu_Id INTEGER NOT NULL,

        Quantity INTEGER NOT NULL,

        Price NUMERIC(10,2) NOT NULL,

        GST_Perc NUMERIC(4,2)null,

        Tax_Amount NUMERIC(10,2) null,

        Line_Total NUMERIC(10,2) NOT NULL,

        FOREIGN KEY (Bill_Id)
        REFERENCES Bill_Header(Bill_Id),

        FOREIGN KEY (Item_Menu_Id)       
         REFERENCES Items_Menu(Item_Menu_Id)

      )
    ''');
    // Insert default User Roles
    await insertDefaultUserRoles(db);
  }

  //Insert Default User Roles
  Future<void> insertDefaultUserRoles(mobile.Database db) async {
    final defaultRoles = ['Admin', 'Manager', 'Branch Manager', 'User Counter'];
    for (final role in defaultRoles) {
      final existingRole = await db.query(
        'User_Type',
        where: 'User_TypeName=?',
        whereArgs: [role],
      );
      if (existingRole.isEmpty) {
        await db.insert('User_Type', {'User_TypeName': role, 'Is_Active': 1});
      }
    }
  }

  // Get Active User Roles
  Future<List<Map<String, dynamic>>> getUserRoles() async {
    final db = await database;

    final result = await db.query(
      'User_Type',
      where: 'Is_Active = ?',
      whereArgs: [1],
      orderBy: 'User_TypeId ASC',
    );

    return result;
  }

  // //Insert Default Admin Role
  // await db.insert('User_Type', {
  //   'User_TypeId': 1,
  //   'User_TypeName': 'Admin',
  //   'Is_Active': 1,
  // }, conflictAlgorithm: mobile.ConflictAlgorithm.ignore);

  // Get all Items_Menu records
  Future<List<Map<String, dynamic>>> getItemsMenu() async {
    final db = await database;

    final records = await db.query('Items_Menu');

    return records;
  }
  // Get All Active Products
Future<List<Map<String, dynamic>>> getActiveItemsMenu() async {
  final db = await database;

  final records = await db.query(
    'Items_Menu',
    where: 'Is_Active = ?',
    whereArgs: [1],
    orderBy: 'Item_Name ASC',
  );

  return records;
}

  // Get Logged-in User Counter Name
  Future<String?> getUserCounterName(int userId) async {
    final db = await database;

    final result = await db.rawQuery(
      '''
    SELECT C.Counter_Name
    FROM Users U
    INNER JOIN Counter C
    ON U.Counter_Id = C.Counter_Id
    WHERE U.User_Id = ?
    AND U.Is_Active = 1
    AND C.Is_Active = 1
  ''',
      [userId],
    );

    if (result.isNotEmpty) {
      return result.first['Counter_Name'].toString();
    }

    return null;
  }

  /*Get Today's Total Bills and Total Amount.COALESCE() - Purpose of coalesce , the sum result is having null means it stores 0
   . rawQuery is used to select the data*/

  Future<Map<String, dynamic>> getTodayDashboardSummary({
    int? counterId,
    List<int>? counterIds,
    int? userId,
    bool isSingleUser = false,
  }) async {
    final db = await database;

    String counterCondition = '';
    List<dynamic> args = [];

    // SINGLE USER: Filter using User_Id
    if (isSingleUser && userId != null) {
      counterCondition = 'AND User_Id = ?';
      args.add(userId);
    }
    // MULTI USER: Existing counter filtering
    else if (counterIds != null) {
      if (counterIds.isEmpty) {
        return {'TotalBills': 0, 'TotalAmount': 0};
      }

      final placeholders = List.filled(counterIds.length, '?').join(',');
      counterCondition = 'AND Counter_Id IN ($placeholders)';
      args.addAll(counterIds);
    } else if (counterId != null) {
      counterCondition = 'AND Counter_Id = ?';
      args.add(counterId);
    }

    final result = await db.rawQuery('''
    SELECT
      COUNT(Bill_Id) AS TotalBills,
      COALESCE(SUM(Total_Amount), 0) AS TotalAmount
    FROM Bill_Header
    WHERE date(Bill_Date) = date('now', 'localtime')
    $counterCondition
  ''', args);

    return result.first;
  }

  //Get Payment Summary

  Future<List<Map<String, dynamic>>> getTodayPaymentSummary({
    int? counterId,
    List<int>? counterIds,
    int? userId,
    bool isSingleUser = false,
  }) async {
    final db = await database;

    String counterCondition = '';
    List<dynamic> args = [];

    // SINGLE USER: Filter using User_Id
    if (isSingleUser && userId != null) {
      counterCondition = 'AND H.User_Id = ?';
      args.add(userId);
    }
    // MULTI USER: Existing counter filtering
    else if (counterIds != null) {
      if (counterIds.isEmpty) return [];

      final placeholders = List.filled(counterIds.length, '?').join(',');
      counterCondition = 'AND H.Counter_Id IN ($placeholders)';
      args.addAll(counterIds);
    } else if (counterId != null) {
      counterCondition = 'AND H.Counter_Id = ?';
      args.add(counterId);
    }

    final result = await db.rawQuery('''
    SELECT
      M.Bill_Mode_Name AS PaymentMode,
      COUNT(H.Bill_Id) AS BillCount,
      COALESCE(SUM(H.Total_Amount), 0) AS TotalAmount
    FROM Bill_Header H
    INNER JOIN Mode_of_Bill M
      ON H.Bill_Mode_Id = M.Bill_Mode_Id
    WHERE date(H.Bill_Date) = date('now', 'localtime')
    $counterCondition
    GROUP BY M.Bill_Mode_Id, M.Bill_Mode_Name
  ''', args);

    return result;
  }

  //Get User Counter ID
  Future<int?> getUserCounterId(int userId) async {
    final db = await database;

    final result = await db.rawQuery(
      '''
    SELECT Counter_Id
    FROM Users
    WHERE User_Id = ?
    AND Is_Active = 1
    ''',
      [userId],
    );

    if (result.isNotEmpty) {
      return result.first['Counter_Id'] as int?;
    }

    return null;
  }

  //getBranchManagerCounterIds
  Future<List<int>> getBranchManagerCounterIds(int userId) async {
    final db = await database;

    final result = await db.query(
      'BM_Mapping',
      columns: ['Counter_Id'],
      where: 'User_Id = ?',
      whereArgs: [userId],
    );

    return result.map((row) => row['Counter_Id'] as int).toList();
  }

  Future<int?> getUserTypeId(int userId) async {
    final db = await database; // Database Connection

    final result = await db.query(
      'Users',
      columns: ['User_TypeId'],
      where: 'User_Id = ? AND Is_Active = ?',
      whereArgs: [userId, 1],
    );

    if (result.isNotEmpty) {
      return result.first['User_TypeId'] as int?;
    }

    return null;
  }

  //getAllManagers
  Future<List<Map<String, dynamic>>> getAllManagers() async {
    final db = await database;
    final result = await db.query(
      'Users',
      columns: ['User_Id', 'User_Name', 'User_TypeId'],
      where: 'User_TypeId=? And Is_Active=?',
      whereArgs: [2, 1],
      orderBy: 'User_Name Asc',
    );
    return result;
  }

  Future<List<Map<String, dynamic>>> getManagerBranchManagers(
    int managerId,
  ) async {
    final db = await database;

    return await db.rawQuery(
      '''
    SELECT DISTINCT
      U.User_Id,
      U.User_Name
    FROM Manager_Mapping MM
    INNER JOIN BM_Mapping BM
      ON MM.BM_Id = BM.BM_Id
    INNER JOIN Users U
      ON BM.User_Id = U.User_Id
    WHERE MM.User_Id = ?
      AND U.User_TypeId = 3
      AND U.Is_Active = 1
    ORDER BY U.User_Name
  ''',
      [managerId],
    );
  }

  Future<List<int>> getManagerCounterIds(int managerId) async {
    final db = await database;

    final result = await db.rawQuery(
      '''
    SELECT DISTINCT BM.Counter_Id
    FROM Manager_Mapping MM
    INNER JOIN BM_Mapping BM
      ON MM.BM_Id = BM.BM_Id
    INNER JOIN Users U
      ON BM.User_Id = U.User_Id
    WHERE MM.User_Id = ?
      AND U.User_TypeId = 3
      AND U.Is_Active = 1
  ''',
      [managerId],
    );

    return result.map((row) => (row['Counter_Id'] as num).toInt()).toList();
  }

 // Get All Active Branch Manager Counter IDs
Future<List<int>> getAllBranchManagerCounterIds() async {
  final db = await database;

  final result = await db.rawQuery('''
    SELECT DISTINCT BM.Counter_Id
    FROM BM_Mapping BM

    INNER JOIN Users U
      ON BM.User_Id = U.User_Id

    INNER JOIN Counter C
      ON BM.Counter_Id = C.Counter_Id

    WHERE U.User_TypeId = 3
      AND U.Is_Active = 1
      AND C.Is_Active = 1

    ORDER BY BM.Counter_Id
  ''');

  return result
      .map((row) => (row['Counter_Id'] as num).toInt())
      .toList();
}

  Future<List<Map<String, dynamic>>> getBranchManagerCounters(
    int branchManagerId,
  ) async {
    final db = await database;

    return await db.rawQuery(
      '''
    SELECT
      C.Counter_Id,
      C.Counter_Name
    FROM BM_Mapping BM
    INNER JOIN Counter C
      ON BM.Counter_Id = C.Counter_Id
    WHERE BM.User_Id = ?
      AND C.Is_Active = 1
    ORDER BY C.Counter_Name
  ''',
      [branchManagerId],
    );
  }

  Future<List<Map<String, dynamic>>> getAllBranchManagers() async {
    final db = await database;

    return await db.rawQuery('''
    SELECT DISTINCT
      U.User_Id,
      U.User_Name
    FROM Users U
    INNER JOIN BM_Mapping BM
      ON BM.User_Id = U.User_Id
    WHERE U.User_TypeId = 3
      AND U.Is_Active = 1
    ORDER BY U.User_Name
  ''');
  }

  Future<void> debugManagerMapping() async {
    final db = await database;

    final result = await db.rawQuery('''
    SELECT
      MM.MM_Id,
      MM.User_Id AS Manager_Id,
      Manager.User_Name AS Manager_Name,
      BM.BM_Id,
      BM.User_Id AS Branch_Manager_Id,
      BranchManager.User_Name AS Branch_Manager_Name,
      BM.Counter_Id,
      C.Counter_Name
    FROM Manager_Mapping MM
    INNER JOIN Users Manager
      ON MM.User_Id = Manager.User_Id
    INNER JOIN BM_Mapping BM
      ON MM.BM_Id = BM.BM_Id
    INNER JOIN Users BranchManager
      ON BM.User_Id = BranchManager.User_Id
    INNER JOIN Counter C
      ON BM.Counter_Id = C.Counter_Id
    ORDER BY Manager.User_Name
  ''');

    debugPrint('========== MANAGER MAPPING ==========');

    for (final row in result) {
      debugPrint(row.toString());
    }

    debugPrint('=====================================');
  }


  Future<List<Map<String, dynamic>>> getProductBranchSales({
  required List<int> counterIds,
  required String fromDate,
  required String toDate,
}) async {
  final db = await database;

  if (counterIds.isEmpty) return [];

  final placeholders =
      List.filled(counterIds.length, '?').join(',');

  final result = await db.rawQuery('''
    SELECT
      IM.Item_Menu_Id,
      IM.Item_Name,
      IM.Is_Active,

      BM.User_Id AS Branch_Manager_Id,
      U.User_Name AS Branch_Manager_Name,

      COALESCE(SUM(BD.Quantity), 0) AS TotalQuantity,
      COALESCE(SUM(BD.Line_Total), 0) AS TotalSales

    FROM Bill_Header BH

    INNER JOIN Bill_Details BD
      ON BH.Bill_Id = BD.Bill_Id

    INNER JOIN Items_Menu IM
      ON IM.Item_Menu_Id = BD.Item_Menu_Id

    INNER JOIN BM_Mapping BM
      ON BM.Counter_Id = BH.Counter_Id

    INNER JOIN Users U
      ON U.User_Id = BM.User_Id

    WHERE BH.Counter_Id IN ($placeholders)
      AND date(BH.Bill_Date) >= date(?)
      AND date(BH.Bill_Date) <= date(?)
      AND IM.Is_Active = 1 
      AND U.User_TypeId = 3
      AND U.Is_Active = 1

    GROUP BY
      IM.Item_Menu_Id,
      IM.Item_Name,
      BM.User_Id,
      U.User_Name

    ORDER BY U.User_Name, IM.Item_Name

  ''', [...counterIds, fromDate, toDate]);

  return result;
}


// GET BRANCH MANAGERS FOR SALES MATRIX

Future<List<Map<String, dynamic>>> getSalesMatrixBranches(
  List<int> counterIds,
) async {
  final db = await database;

  if (counterIds.isEmpty) return [];

  final placeholders =
      List.filled(counterIds.length, '?').join(',');

  return await db.rawQuery('''
    SELECT DISTINCT
      U.User_Id AS Branch_Manager_Id,
      U.User_Name AS Branch_Manager_Name

    FROM BM_Mapping BM

    INNER JOIN Users U
      ON U.User_Id = BM.User_Id

    WHERE BM.Counter_Id IN ($placeholders)
      AND U.User_TypeId = 3
      AND U.Is_Active = 1

    ORDER BY U.User_Name ASC

  ''', counterIds);
}

Future<List<Map<String, dynamic>>> getProductSales({
  required List<int> counterIds,
  required DateTime fromDate,
  required DateTime toDate,
  required String paymentMode,
}) async {
  final db = await DatabaseTable.instance.database;

  if (counterIds.isEmpty) {
    return [];
  }

  // Start date
  final startDate = DateTime(
    fromDate.year,
    fromDate.month,
    fromDate.day,
  );

  // End date - next day
  final endDate = DateTime(
    toDate.year,
    toDate.month,
    toDate.day,
  ).add(const Duration(days: 1));

 
  final placeholders = List.filled(
    counterIds.length,
    '?',
  ).join(',');

  String paymentCondition = '';

  final List<dynamic> queryArgs = [
    startDate.toIso8601String(),
    endDate.toIso8601String(),
    ...counterIds,
  ];

  // Payment mode filter
  if (paymentMode != 'All') {
    paymentCondition = 'AND M.Bill_Mode_Name = ?';
    queryArgs.add(paymentMode);
  }

  // Product-wise and Counter-wise sales
  final result = await db.rawQuery('''
    SELECT
      I.Item_Menu_Id,
      I.Item_Name,
      B.Counter_Id,
      C.Counter_Name,
      SUM(D.Line_Total) AS Product_Sales

    FROM Bill_Details D

    INNER JOIN Bill_Header B
      ON D.Bill_Id = B.Bill_Id

    INNER JOIN Items_Menu I
      ON D.Item_Menu_Id = I.Item_Menu_Id

    INNER JOIN Counter C
      ON B.Counter_Id = C.Counter_Id

    INNER JOIN Mode_of_Bill M
      ON B.Bill_Mode_Id = M.Bill_Mode_Id

    WHERE B.Bill_Date >= ?
      AND B.Bill_Date < ?
      AND B.Counter_Id IN ($placeholders)

      $paymentCondition

    GROUP BY
      I.Item_Menu_Id,
      I.Item_Name,
      B.Counter_Id,
      C.Counter_Name

    ORDER BY
      I.Item_Name,
      C.Counter_Name

  ''', queryArgs);

  return result;
}


}
