import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class BranchWiseDonutChart extends StatefulWidget {
  final List<Map<String, dynamic>> salesData;
  final List<Map<String, dynamic>> branchData;

  const BranchWiseDonutChart({
    super.key,
    required this.salesData,
    required this.branchData,
  });

  @override
  State<BranchWiseDonutChart> createState() => _BranchWiseDonutChartState();
}

class _BranchWiseDonutChartState extends State<BranchWiseDonutChart> {
  int? selectedBranchId;

  final List<Color> chartColors = [
    Colors.blue,
    Colors.orange,
    Colors.green,
    Colors.purple,
    Colors.red,
    Colors.teal,
    Colors.pink,
  ];

  // 1. Calculate Branch-wise Total Sales
  Map<int, double> calculateBranchTotals() {
    Map<int, double> branchTotals = {};

    // Initialize all branches with zero
    for (var branch in widget.branchData) {
      final int branchId = (branch['Branch_Manager_Id'] as num).toInt();

      branchTotals[branchId] = 0.0;
    }

    // Add sales amount branch-wise
    for (var row in widget.salesData) {
      final int branchId = (row['Branch_Manager_Id'] as num).toInt();

      final double amount = (row['TotalSales'] as num).toDouble();

      if (branchTotals.containsKey(branchId)) {
        branchTotals[branchId] = (branchTotals[branchId] ?? 0.0) + amount;
      }
    }

    return branchTotals;
  }

  // 2. Get Branch Names
  Map<int, String> getBranchNames() {
    Map<int, String> branchNames = {};

    for (var branch in widget.branchData) {
      final int branchId = (branch['Branch_Manager_Id'] as num).toInt();

      branchNames[branchId] = branch['Branch_Manager_Name'].toString();
    }

    return branchNames;
  }

  // 3. Grand Total
  double getGrandTotal(Map<int, double> totals) {
    return totals.values.fold(0.0, (sum, amount) => sum + amount);
  }

  // 4. Create Donut Chart Sections
  List<PieChartSectionData> getBranchSections(
    Map<int, double> totals,
    List<int> branchIds,
  ) {
    final double grandTotal = getGrandTotal(totals);
    final double minSliceValue = grandTotal * 0.03;

    return branchIds.map((branchId) {
      final double actualAmount = totals[branchId] ?? 0.0;

      final int index = branchIds.indexOf(branchId);

      // Minimum visual size for small sales
      final double displayValue = actualAmount < minSliceValue
          ? minSliceValue
          : actualAmount;

      return PieChartSectionData(
        value: displayValue,
        title: '',
        radius: selectedBranchId == branchId ? 85 : 75,
        color: chartColors[index % chartColors.length],
        borderSide: const BorderSide(color: Colors.white, width: 2),
      );
    }).toList();
  }

  // 5. Branch Legend

  Widget buildBranchLegend(
    Map<int, double> totals,
    Map<int, String> branchNames,
    List<int> branchIds,
  ) {
    return Wrap(
      spacing: 15,
      runSpacing: 12,
      children: branchIds.map((branchId) {
        final int index = branchIds.indexOf(branchId);
        final double amount = totals[branchId] ?? 0.0;

        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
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
            Flexible(
              child: Text(
                '${branchNames[branchId] ?? 'Unknown Branch'} - '
                '₹${amount.toStringAsFixed(0)}',
                style: const TextStyle(fontSize: 12),
                softWrap: true,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  // 6. Build
  @override
  Widget build(BuildContext context) {
    final branchTotals = calculateBranchTotals();
    final branchNames = getBranchNames();

    // Only branches with sales are displayed in the chart
    final chartBranchIds = branchTotals.entries
        .where((entry) => entry.value > 0)
        .map((entry) => entry.key)
        .toList();

    if (selectedBranchId != null &&
        !branchTotals.containsKey(selectedBranchId)) {
      selectedBranchId = null;
    }

    if (chartBranchIds.isEmpty) {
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

    return SizedBox(
      height: 500,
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
                    sections: getBranchSections(branchTotals, chartBranchIds),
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

                        if (index < 0 || index >= chartBranchIds.length) {
                          return;
                        }

                        setState(() {
                          selectedBranchId = chartBranchIds[index];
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
                      selectedBranchId == null
                          ? 'Total Sales'
                          : branchNames[selectedBranchId] ?? 'Unknown Branch',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '₹${(selectedBranchId == null ? getGrandTotal(branchTotals) : branchTotals[selectedBranchId] ?? 0.0).toStringAsFixed(2)}',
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

          // BRANCH LEGEND
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: buildBranchLegend(branchTotals, branchNames, chartBranchIds),
          ),
        ],
      ),
    );
  }
}
