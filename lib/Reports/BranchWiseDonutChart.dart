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
  int? hoveredBranchId;

  final List<Color> chartColors = [
    Colors.blue,
    Colors.orange,
    Colors.green,
    Colors.purple,
    Colors.red,
    Colors.teal,
    Colors.pink,
    Colors.lime,
    Colors.teal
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
    Map<int, String> branchNames,
    List<int> branchIds,
  ) {
    final double grandTotal = getGrandTotal(totals);
    final double minSliceValue = grandTotal * 0.03;

    return branchIds.map((branchId) {
      final double actualAmount = totals[branchId] ?? 0.0;
      final int index = branchIds.indexOf(branchId);

      final double displayValue = actualAmount < minSliceValue
          ? minSliceValue
          : actualAmount;

      final bool isHovered = hoveredBranchId == branchId;

      return PieChartSectionData(
        value: displayValue,
        title: '',
        radius: isHovered ? 95 : 75,
        color: chartColors[index % chartColors.length],
        borderSide: const BorderSide(color: Colors.white, width: 2),
      );
    }).toList();
  }

  String wrapBranchName(String name) {
    const int maxChars = 9;

    final words = name.split(' ');
    final lines = <String>[];
    String currentLine = '';

    for (final word in words) {
      if (currentLine.isEmpty) {
        currentLine = word;
      } else if ('$currentLine $word'.length <= maxChars) {
        currentLine = '$currentLine $word';
      } else {
        lines.add(currentLine);
        currentLine = word;
      }
    }

    if (currentLine.isNotEmpty) {
      lines.add(currentLine);
    }

    return lines.join('\n');
  }
  // 5. Branch Legend

  Widget buildBranchLegend(
    Map<int, double> totals,
    Map<int, String> branchNames,
    List<int> branchIds,
  ) {
    return Wrap(
      spacing: 20,
      runSpacing: 14,
      alignment: WrapAlignment.center,
      children: branchIds.map((branchId) {
        final int index = branchIds.indexOf(branchId);
        final double amount = totals[branchId] ?? 0.0;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Branch Color
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: chartColors[index % chartColors.length],
                shape: BoxShape.circle,
              ),
            ),

            const SizedBox(width: 7),

            // Branch Name
            Text(
              branchNames[branchId] ?? 'Unknown Branch',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),

            const SizedBox(width: 5),

            // Sales Amount
            Text(
              '- ₹${amount.toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 12,
                // fontWeight: FontWeight.bold,
                color: Colors.black,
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
                MouseRegion(
                  onExit: (_) {
                    if (hoveredBranchId != null) {
                      setState(() {
                        hoveredBranchId = null;
                      });
                    }
                  },
                  child: PieChart(
                    PieChartData(
                      sections: getBranchSections(
                        branchTotals,
                        branchNames,
                        chartBranchIds,
                      ),
                      centerSpaceRadius: 55,
                      sectionsSpace: 3,
                      pieTouchData: PieTouchData(
                        touchCallback: (event, response) {
                          if (event is FlPointerHoverEvent) {
                            final int? index =
                                response?.touchedSection?.touchedSectionIndex;

                            int? newHoveredBranchId;

                            if (index != null &&
                                index >= 0 &&
                                index < chartBranchIds.length) {
                              newHoveredBranchId = chartBranchIds[index];
                            }

                            if (hoveredBranchId != newHoveredBranchId) {
                              setState(() {
                                hoveredBranchId = newHoveredBranchId;
                              });
                            }
                          }
                        },
                      ),
                    ),
                  ),
                ),
                // CENTER TOTAL
                // CENTER TOTAL
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Total Sales',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      '₹${getGrandTotal(branchTotals).toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                      ),
                    ),
                  ],
                ),
                // 👇 இங்கே paste பண்ணுங்க
                if (hoveredBranchId != null)
                  Positioned(
                    top: 5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 5,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            branchNames[hoveredBranchId] ?? 'Unknown',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          Text(
                            '₹${branchTotals[hoveredBranchId]!.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // BRANCH LEGEND
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            child: buildBranchLegend(branchTotals, branchNames, chartBranchIds),
          ),
        ],
      ),
    );
  }
}
