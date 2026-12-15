import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class Productwisedonutchart extends StatefulWidget {
  final List<Map<String, dynamic>> salesData;
  final List<Map<String, dynamic>> branchData;

  const Productwisedonutchart({
    super.key,
    required this.salesData,
    required this.branchData,
  });

  @override
  State<Productwisedonutchart> createState() => _ProductwisedonutchartState();
}

class _ProductwisedonutchartState extends State<Productwisedonutchart> {
  Map<int, double> productTotals = {};
  Map<int, String> productNames = {};

  int? selectedProductId;

  final List<Color> chartColors = [
    Colors.blue,
    Colors.orange,
    Colors.green,
    Colors.purple,
    Colors.red,
    Colors.teal,
    Colors.pink,
  ];

  // 1. Calculate Product-wise Total Sales

  void calculateProductTotals() {
    productTotals.clear();
    productNames.clear();

    for (var row in widget.salesData) {
      final int productId = (row['Item_Menu_Id'] as num).toInt();

      final double amount = (row['TotalSales'] as num).toDouble();

      productNames[productId] = row['Item_Name'].toString();

      productTotals[productId] = (productTotals[productId] ?? 0.0) + amount;
    }
  }

  // 2. Calculate All Branch-wise Product Totals

  Map<int, Map<int, double>> calculateAllBranchProductTotals() {
    Map<int, Map<int, double>> result = {};

    // Initialize all products

    for (var row in widget.salesData) {
      final int productId = (row['Item_Menu_Id'] as num).toInt();

      productNames[productId] = row['Item_Name'].toString();
    }

    // Initialize ALL branches from branchData

    for (var branch in widget.branchData) {
      final int branchId = (branch['Branch_Manager_Id'] as num).toInt();

      result[branchId] = {};

      // Initialize all products with zero

      for (var productId in productNames.keys) {
        result[branchId]![productId] = 0.0;
      }
    }

    // Add actual sales amounts

    for (var row in widget.salesData) {
      final int branchId = (row['Branch_Manager_Id'] as num).toInt();

      final int productId = (row['Item_Menu_Id'] as num).toInt();

      final double amount = (row['TotalSales'] as num).toDouble();

      if (result.containsKey(branchId)) {
        result[branchId]![productId] =
            (result[branchId]![productId] ?? 0.0) + amount;
      }
    }

    return result;
  }

  // 3. Create Donut Chart Sections

  List<PieChartSectionData> getProductSections() {
    final productIds = productTotals.keys.toList();

    final double grandTotal = getGrandTotal();

    // Minimum visible slice = 3% of total sales
    final double minSliceValue = grandTotal * 0.03;

    return productTotals.entries.map((entry) {
      final int productId = entry.key;
      final double actualAmount = entry.value;

      final int index = productIds.indexOf(productId);

      // Small sales products get minimum visual size
      final double displayValue = actualAmount < minSliceValue
          ? minSliceValue
          : actualAmount;

      return PieChartSectionData(
        value: displayValue,

        // Product name will be shown outside the chart
        title: '',

        radius: selectedProductId == productId ? 85 : 75,

        color: chartColors[index % chartColors.length],

        borderSide: const BorderSide(color: Colors.white, width: 2),

        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  // 4. Grand Total

  double getGrandTotal() {
    return productTotals.values.fold(0.0, (total, amount) => total + amount);
  }

Widget buildProductLegend() {
  final productIds = productTotals.keys.toList();

  return Wrap(
    spacing: 15,
    runSpacing: 12,
    children: productTotals.entries.map((entry) {
      final int productId = entry.key;
      final int index = productIds.indexOf(productId);

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: chartColors[index % chartColors.length],
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${productNames[productId]} - ₹${entry.value.toStringAsFixed(0)}',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      );
    }).toList(),
  );
}


  // 5. Build

  @override
  Widget build(BuildContext context) {
    calculateProductTotals();

    if (selectedProductId != null &&
        !productTotals.containsKey(selectedProductId)) {
      selectedProductId = null;
    }

    if (productTotals.isEmpty) {
      return const SizedBox(
        height: 300,
        child: Center(
          child: Text(
            'No sales data available',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ),
      );
    }

    final allBranchProductTotals = calculateAllBranchProductTotals();

    return SizedBox(
      height: 650,
      child: Column(
        children: [
          // DONUT CHART

          SizedBox(
            height: 350,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sections: getProductSections(),
                    centerSpaceRadius: 55,
                    sectionsSpace: 3,

                    pieTouchData: PieTouchData(
                      touchCallback: (event, response) {
                        if (response == null ||
                            response.touchedSection == null) {
                          return;
                        }

                        final int index =
                            response.touchedSection!.touchedSectionIndex;

                        final productIds = productTotals.keys.toList();

                        if (index < 0 || index >= productIds.length) {
                          return;
                        }

                        setState(() {
                          selectedProductId = productIds[index];
                        });
                      },
                    ),
                  ),
                ),

                // CENTER TOTAL
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      selectedProductId == null
                          ? 'Total Sales'
                          : productNames[selectedProductId] ?? '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      '₹${(selectedProductId == null ? getGrandTotal() : productTotals[selectedProductId] ?? 0.0).toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(),
                   // PRODUCT LEGEND
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: buildProductLegend(),
          ),

          // const Divider(),

          // // BRANCH-WISE PRODUCT TOTALS HEADING
          // const Padding(
          //   padding: EdgeInsets.symmetric(vertical: 8),
          //   child: Align(
          //     alignment: Alignment.centerLeft,
          //     child: Text(
          //       'Branch-wise Product Sales',
          //       style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          //     ),
          //   ),
          // ),

          // // ALL BRANCHES
          // Expanded(
          //   child: ListView(
          //     children: widget.branchData.map((branch) {
          //       final int branchId = (branch['Branch_Manager_Id'] as num)
          //           .toInt();

          //       final String branchName = branch['Branch_Manager_Name']
          //           .toString();

          //       final productTotalsForBranch =
          //           allBranchProductTotals[branchId] ?? {};

          //       final double branchTotal = productTotalsForBranch.values.fold(
          //         0.0,
          //         (sum, amount) => sum + amount,
          //       );

          //       return Card(
          //         margin: const EdgeInsets.symmetric(
          //           vertical: 5,
          //           horizontal: 2,
          //         ),
          //         child: ExpansionTile(
          //           title: Text(
          //             branchName,
          //             style: const TextStyle(fontWeight: FontWeight.bold),
          //           ),

          //           subtitle: Text(
          //             'Branch Total: ₹${branchTotal.toStringAsFixed(2)}',
          //           ),

          //           children: productTotalsForBranch.entries.map((entry) {
          //             final int productId = entry.key;
          //             final double amount = entry.value;

          //             return ListTile(
          //               dense: true,

          //               title: Text(
          //                 productNames[productId] ?? 'Unknown Product',
          //               ),

          //               trailing: Text(
          //                 '₹${amount.toStringAsFixed(2)}',
          //                 style: const TextStyle(
          //                   fontWeight: FontWeight.bold,
          //                   color: Colors.indigo,
          //                 ),
          //               ),
          //             );
          //           }).toList(),
          //         ),
          //       );
          //     }).toList(),
          //   ),
          // ),
        ],
      ),
    );
  }
}
