
import 'package:flutter/material.dart';

class ProductBranchSalesTable extends StatefulWidget {
  final List<Map<String, dynamic>> salesData;
  final List<Map<String, dynamic>> branchData;

  const ProductBranchSalesTable({
    super.key,
    required this.salesData,
    required this.branchData,
  });

  @override
  State<ProductBranchSalesTable> createState() =>
      _ProductBranchSalesTableState();
}

class _ProductBranchSalesTableState
    extends State<ProductBranchSalesTable> {
  final ScrollController horizontalController = ScrollController();
  final ScrollController verticalController = ScrollController();

  @override
  void dispose() {
    horizontalController.dispose();
    verticalController.dispose();
    super.dispose();
  }

  String formatAmount(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {

    // 1. Get Branch Managers

    final Map<int, String> branches = {};

    for (var branch in widget.branchData) {
      final int branchId =
          (branch['Branch_Manager_Id'] as num).toInt();

      branches[branchId] =
          branch['Branch_Manager_Name'].toString();
    }

    final branchIds = branches.keys.toList();

    // 2. Product Sales Matrix

    final Map<int, String> products = {};

    final Map<int, Map<int, double>> salesMatrix = {};

    for (var row in widget.salesData) {

      final int productId =
          (row['Item_Menu_Id'] as num).toInt();

      final int branchId =
          (row['Branch_Manager_Id'] as num).toInt();

      final String productName =
          row['Item_Name'].toString();

      final double amount =
          (row['TotalSales'] as num).toDouble();

      products[productId] = productName;

      salesMatrix.putIfAbsent(productId, () => {});

      salesMatrix[productId]![branchId] =
          (salesMatrix[productId]![branchId] ?? 0.0) + amount;
    }

    // 3. Sort Products

    final productIds = products.keys.toList()
      ..sort((a, b) =>
          products[a]!.compareTo(products[b]!));

    // 4. Branch-wise Total

    final Map<int, double> branchTotals = {
      for (var id in branchIds) id: 0.0,
    };

    double grandTotal = 0.0;

    for (var productId in productIds) {
      for (var branchId in branchIds) {

        final amount =
            salesMatrix[productId]?[branchId] ?? 0.0;

        branchTotals[branchId] =
            (branchTotals[branchId] ?? 0.0) + amount;

        grandTotal += amount;
      }
    }

    
return LayoutBuilder(
  builder: (context, constraints) {
    return Scrollbar(
      controller: horizontalController,
      thumbVisibility: true,
      trackVisibility: true,
      child: SingleChildScrollView(
        controller: horizontalController,
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: constraints.maxWidth,
          ),
          child: Scrollbar(
            controller: verticalController,
            thumbVisibility: true,
            trackVisibility: true,
            child: SingleChildScrollView(
              controller: verticalController,
              scrollDirection: Axis.vertical,
              child: DataTable(
                headingRowColor:
                    WidgetStateProperty.all(
                  Colors.indigo.shade50,
                ),
                border: TableBorder.all(
                  color: Colors.grey.shade300,
                ),
                columnSpacing: 25,
                headingRowHeight: 55,

                // Keep your existing columns
                columns: [
                  const DataColumn(
                    label: Text(
                      'Products',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...branchIds.map((branchId) {
                    return DataColumn(
                      numeric: true,
                      label: Text(
                        branches[branchId] ?? '',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }),
                  const DataColumn(
                    numeric: true,
                    label: Text(
                      'Product Total',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                      ),
                    ),
                  ),
                ],

                // Keep your existing rows
                rows: [
                  ...productIds.map((productId) {
                    double productTotal = 0.0;

                    final cells = branchIds.map((branchId) {
                      final double amount =
                          salesMatrix[productId]?[branchId] ?? 0.0;

                      productTotal += amount;

                      return DataCell(
                        Text(formatAmount(amount)),
                      );
                    }).toList();

                    return DataRow(
                      cells: [
                        DataCell(
                          Text(products[productId]!),
                        ),
                        ...cells,
                        DataCell(
                          Text(
                            formatAmount(productTotal),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.indigo,
                            ),
                          ),
                        ),
                      ],
                    );
                  }),

                  DataRow(
                    color: WidgetStateProperty.all(
                      Colors.indigo.shade50,
                    ),
                    cells: [
                      const DataCell(
                        Text(
                          'Branch Total',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.indigo,
                          ),
                        ),
                      ),
                      ...branchIds.map((branchId) {
                        return DataCell(
                          Text(
                            formatAmount(
                              branchTotals[branchId] ?? 0.0,
                            ),
                          ),
                        );
                      }),
                      DataCell(
                        Text(
                          formatAmount(grandTotal),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.indigo,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  },
);
  }
    }
