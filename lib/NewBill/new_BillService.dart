
import 'package:billbuddy/DatabaseTable/database_table.dart';

class NewBillService {

  Future<List<Map<String, dynamic>>> getActiveItems() async {
    final items = await DatabaseTable.instance.getItemsMenu();

    return items.where((item) => item['Is_Active'] == 1).toList();
  }

  Future<int> getNextBillNo() async {
    final db = await DatabaseTable.instance.database;

    final result = await db.rawQuery(
      'SELECT COALESCE(MAX(Bill_Id), 0) + 1 AS NextId FROM Bill_Header',
    );

    return result.first['NextId'] as int;
  }

  int getTotalCombination(Map<int, int> quantities) {
    return quantities.values.where((q) => q > 0).length;
  }

  int getTotalQuantity(Map<int, int> quantities) {
    return quantities.values.fold(0, (sum, q) => sum + q);
  }

  double getTotalAmount(
    List<Map<String, dynamic>> items,
    Map<int, int> quantities,
  ) {
    double total = 0;

    for (var item in items) {
      int id = item['Item_Menu_Id'];
      int quantity = quantities[id] ?? 0;
      double price = (item['Price'] as num).toDouble();

      total += price * quantity;
    }

    return total;
  }

  // Get counters based on logged-in user role
Future<List<Map<String, dynamic>>> getAvailableCounters(
  int userId,
) async {
  final db = await DatabaseTable.instance.database;

  final userTypeId =
      await DatabaseTable.instance.getUserTypeId(userId);

  if (userTypeId == null) {
    throw Exception('User role not found');
  }

  // Admin & Manager - All active counters
  if (userTypeId == 1 || userTypeId == 2) {
    return await db.query(
      'Counter',
      where: 'Is_Active = ?',
      whereArgs: [1],
      orderBy: 'Counter_Name ASC',
    );
  }

  // Branch Manager - Assigned active counters only
  if (userTypeId == 3) {
    return await db.rawQuery('''
      SELECT C.Counter_Id, C.Counter_Name
      FROM BM_Mapping BM
      INNER JOIN Counter C
        ON BM.Counter_Id = C.Counter_Id
      WHERE BM.User_Id = ?
      AND C.Is_Active = 1
      ORDER BY C.Counter_Name ASC
    ''', [userId]);
  }

  // User Counter - Single assigned counter
  if (userTypeId == 4) {
    final counterId =
        await DatabaseTable.instance.getUserCounterId(userId);

    if (counterId == null) return [];

    return await db.query(
      'Counter',
      where: 'Counter_Id = ? AND Is_Active = ?',
      whereArgs: [counterId, 1],
    );
  }

  return [];
}
}