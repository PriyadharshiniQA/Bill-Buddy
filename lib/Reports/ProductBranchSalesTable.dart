import 'package:flutter/material.dart';

class ProductBranchSalesTable extends StatefulWidget {
  final List<Map<String, dynamic>> salesData;
  final List<Map<String, dynamic>> branchData;
  final List<Map<String, dynamic>> activeProducts;

  const ProductBranchSalesTable({
    super.key,
    required this.salesData,
    required this.branchData,
    required this.activeProducts,
  });

  @override
  State<ProductBranchSalesTable> createState() =>
      _ProductBranchSalesTableState();
}

class _ProductBranchSalesTableState extends State<ProductBranchSalesTable> {
  final ScrollController horizontalController = ScrollController();
  final ScrollController verticalController = ScrollController();

  @override
  void dispose() {
    horizontalController.dispose();
    verticalController.dispose();
    super.dispose();
  }

  //Amount format

  String formatAmount(double amount) {
    if (amount == 0) {
      return '';
    }
    if (amount == amount.toInt()) {
      return '₹${amount.toInt()}';
    }
    return '₹${amount.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    // 1. Get Branch Managers

    final Map<int, String> branches = {};

    for (var branch in widget.branchData) {
      final int branchId = (branch['Branch_Manager_Id'] as num).toInt();

      branches[branchId] = branch['Branch_Manager_Name'].toString();
    }

    final branchIds = branches.keys.toList();

    // 2. Product Sales Matrix

   // 1. Get all active products
final Map<int, String> products = {};

for (var product in widget.activeProducts) {
  final int productId =
      (product['Item_Menu_Id'] as num).toInt();

  final String productName =
      product['Item_Name'].toString();

  products[productId] = productName;
}

// 2. Get sales details
final Map<int, Map<int, double>> salesMatrix = {};

for (var row in widget.salesData) {
  final int productId =
      (row['Item_Menu_Id'] as num).toInt();

  final int branchId =
      (row['Branch_Manager_Id'] as num).toInt();

  final double amount =
      (row['TotalSales'] as num).toDouble();

  salesMatrix.putIfAbsent(productId, () => {});

  salesMatrix[productId]![branchId] =
      (salesMatrix[productId]![branchId] ?? 0) + amount;
}

    // 3. Sort Products

    final productIds = products.keys.toList()
      ..sort((a, b) => products[a]!.compareTo(products[b]!));

    // 4. Calculate Branch-wise Total

    final Map<int, double> branchTotals = {for (var id in branchIds) id: 0};

    double grandTotal = 0;

    for (var productId in productIds) {
      for (var branchId in branchIds) {
        final amount = salesMatrix[productId]?[branchId] ?? 0;

        branchTotals[branchId] = (branchTotals[branchId] ?? 0) + amount;

        grandTotal += amount;
      }
    }

    // 5. Products Rows

    final productRows = productIds.map((productId) {
      return DataRow(
        cells: [
          DataCell(
            SizedBox(
              width: 78,
              child: Text(
                products[productId]!,
                maxLines: 3,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
        ],
      );
    }).toList();

    // 6. Branch Rows

    final branchRows = productIds.map((productId) {
      return DataRow(
        cells: branchIds.isEmpty
            ? [const DataCell(Text('-'))]
            : branchIds.map((branchId) {
                final amount = salesMatrix[productId]?[branchId] ?? 0;
                return DataCell(
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(formatAmount(amount)),
                  ),
                );
              }).toList(),
      );
    }).toList();

    // 7. Product Total Rows

    final totalRows = productIds.map((productId) {
      double productTotal = 0;

      for (var branchId in branchIds) {
        productTotal += salesMatrix[productId]?[branchId] ?? 0;
      }

      return DataRow(
        cells: [
          DataCell(
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                formatAmount(productTotal),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.indigo,
                ),
              ),
            ),
          ),
        ],
      );
    }).toList();

    // 8. Add Branch Total - Products

    productRows.add(
      DataRow(
        color: WidgetStateProperty.all(Colors.indigo.shade50),
        cells: const [
          DataCell(
            Text(
              'Branch Total',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.indigo,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );

    // 9. Add Branch Total - Branches

    branchRows.add(
      DataRow(
        color: WidgetStateProperty.all(Colors.indigo.shade50),
        cells: branchIds.isEmpty
            ? [const DataCell(Text('-'))]
            : branchIds.map((branchId) {
                return DataCell(
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(formatAmount(branchTotals[branchId] ?? 0)),
                  ),
                );
              }).toList(),
      ),
    );

    // 10. Add Grand Total - Product Total

    totalRows.add(
      DataRow(
        color: WidgetStateProperty.all(Colors.indigo.shade50),
        cells: [
          DataCell(
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                formatAmount(grandTotal),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.indigo,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    // 11. Final UI

    return LayoutBuilder(
      builder: (context, constraints) {
        // Dynamic Branch Column Width

        final double availableBranchWidth = constraints.maxWidth - 90 - 125;

        final double calculatedWidth = branchIds.isEmpty
            ? 120
            : (availableBranchWidth - 8 - ((branchIds.length - 1) * 4)) /
                  branchIds.length;

        final double branchColumnWidth = calculatedWidth < 120
            ? 120
            : calculatedWidth;

        return Scrollbar(
          controller: verticalController,
          thumbVisibility: true,
          trackVisibility: true,
          child: SingleChildScrollView(
            controller: verticalController,
            scrollDirection: Axis.vertical,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // LEFT: PRODUCTS - STATIC

                SizedBox(
                  width: 90,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                      Colors.indigo.shade50,
                    ),
                    border: TableBorder.all(color: Colors.grey.shade300),
                    columnSpacing: 0,
                    horizontalMargin: 4,
                    headingRowHeight: 45,
                    dataRowMinHeight: 40,
                    dataRowMaxHeight: 40,
                    columns: const [
                      DataColumn(
                        columnWidth: FixedColumnWidth(82),
                        label: Text(
                          'Products',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                    rows: productRows,
                  ),
                ),

                // MIDDLE: BRANCHES - HORIZONTAL SCROLL
                Expanded(
                  child: Scrollbar(
                    controller: horizontalController,
                    thumbVisibility: true,
                    trackVisibility: true,
                    child: SingleChildScrollView(
                      controller: horizontalController,
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(
                          Colors.indigo.shade50,
                        ),
                        border: TableBorder.all(color: Colors.grey.shade300),
                        columnSpacing: 4,
                        horizontalMargin: 4,
                        headingRowHeight: 45,
                        dataRowMinHeight: 40,
                        dataRowMaxHeight: 40,
                        columns: branchIds.isEmpty
                            ? [
                                const DataColumn(
                                  label: SizedBox(
                                    width: 120,
                                    child: Text('No Branch Managers'),
                                  ),
                                ),
                              ]
                            : branchIds.map((branchId) {
                                return DataColumn(
                                  numeric: false,
                                  label: SizedBox(
                                    width: branchColumnWidth,
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        branches[branchId] ?? '',
                                        maxLines: 3,
                                        softWrap: true,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.left,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                        rows: branchRows,
                      ),
                    ),
                  ),
                ),

                // RIGHT: PRODUCT TOTAL - STATIC
                SizedBox(
                  width: 125,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                      Colors.indigo.shade50,
                    ),
                    border: TableBorder.all(color: Colors.grey.shade300),
                    columnSpacing: 0,
                    horizontalMargin: 4,
                    headingRowHeight: 45,
                    dataRowMinHeight: 40,
                    dataRowMaxHeight: 40,
                    columns: const [
                      DataColumn(
                        columnWidth: FixedColumnWidth(117),
                        numeric: false,
                        label: Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            'Product Total',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.indigo,
                            ),
                          ),
                        ),
                      ),
                    ],
                    rows: totalRows,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
