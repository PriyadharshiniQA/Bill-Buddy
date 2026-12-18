
import 'package:billbuddy/DatabaseTable/database_table.dart';

class SalesAnalysisService {
  final DatabaseTable dbHelper = DatabaseTable.instance;

  // Product-wise Branch Manager Sales
  Future<List<Map<String, dynamic>>> getProductBranchSales({
    required List<int> counterIds,
    required String fromDate,
    required String toDate,
  }) async {
    return await dbHelper.getProductBranchSales(
      counterIds: counterIds,
      fromDate: fromDate,
      toDate: toDate,
    );
  }

  // Get Branch Managers
  Future<List<Map<String, dynamic>>> getSalesMatrixBranches(
    List<int> counterIds,
  ) async {
    return await dbHelper.getSalesMatrixBranches(counterIds);
  }
  // Get All Active Products
Future<List<Map<String, dynamic>>> getActiveItemsMenu() async {
  return await dbHelper.getActiveItemsMenu();
}
}
