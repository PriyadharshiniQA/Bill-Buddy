
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class CounterWiseDonutChart extends StatefulWidget {
  final List<Map<String, dynamic>> assignedCounters;
  final Map<int, double> counterTotals;
  final double grantTotal;

  const CounterWiseDonutChart({
    super.key,
    required this.assignedCounters,
    required this.counterTotals,
    required this.grantTotal,
  });

  @override
  State<CounterWiseDonutChart> createState() =>
      _CounterWiseDonutChartState();
}

class _CounterWiseDonutChartState extends State<CounterWiseDonutChart> {
  int? hoveredCounterId;

  final List<Color> chartColors = [
    Colors.blue,
    Colors.orange,
    Colors.green,
    Colors.purple,
    Colors.red,
    Colors.teal,
    Colors.pink,
    Colors.lime,
    Colors.brown,
    Colors.cyan,
  ];

  // 1. Counter Names and Sales Amount

  Map<int, String> counterNames = {};

  void calculateCounterTotals() {
    counterNames.clear();

    for (var counter in widget.assignedCounters) {
      final int counterId =
          (counter['Counter_Id'] as num).toInt();

      counterNames[counterId] =
          counter['Counter_Name'].toString();
    }
  }

  // 2. Create Donut Chart Sections

  List<PieChartSectionData> getCounterSections() {
    final counterIds = widget.counterTotals.keys
        .where((id) => widget.counterTotals[id]! > 0)
        .toList();

    return counterIds.map((counterId) {
      final int index = counterIds.indexOf(counterId);

      final double amount =
          widget.counterTotals[counterId] ?? 0;

      return PieChartSectionData(
        value: amount,
        title: '',
        radius: hoveredCounterId == counterId ? 110 : 75,
        color: chartColors[index % chartColors.length],
        borderSide: const BorderSide(
          color: Colors.white,
          width: 2,
        ),
      );
    }).toList();
  }

  // 3. Counter Legend

  Widget buildCounterLegend() {
    final counterIds = widget.counterTotals.keys
        .where((id) => widget.counterTotals[id]! > 0)
        .toList();

    return Wrap(
      spacing: 15,
      runSpacing: 12,
      children: counterIds.map((counterId) {
        final int index = counterIds.indexOf(counterId);

        final double amount =
            widget.counterTotals[counterId] ?? 0;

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
              '${counterNames[counterId]} - ₹${amount.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        );
      }).toList(),
    );
  }

  // 4. Build

  @override
  Widget build(BuildContext context) {
    calculateCounterTotals();

    final counterIds = widget.counterTotals.keys
        .where((id) => widget.counterTotals[id]! > 0)
        .toList();

    if (counterIds.isEmpty) {
      return const SizedBox(
        height: 300,
        child: Center(
          child: Text(
            'No sales data available',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 475,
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
                    if (hoveredCounterId != null) {
                      setState(() {
                        hoveredCounterId = null;
                      });
                    }
                  },
                  child: PieChart(
                    PieChartData(
                      sections: getCounterSections(),
                      centerSpaceRadius: 55,
                      sectionsSpace: 3,
                      pieTouchData: PieTouchData(
                        touchCallback: (event, response) {
                          if (event is FlPointerHoverEvent) {
                            final int? index = response
                                ?.touchedSection
                                ?.touchedSectionIndex;

                            int? newHoveredCounterId;

                            if (index != null &&
                                index >= 0 &&
                                index < counterIds.length) {
                              newHoveredCounterId = counterIds[index];
                            }

                            if (hoveredCounterId !=
                                newHoveredCounterId) {
                              setState(() {
                                hoveredCounterId =
                                    newHoveredCounterId;
                              });
                            }
                          }
                        },
                      ),
                    ),
                  ),
                ),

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
                      '₹${widget.grantTotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                      ),
                    ),
                  ],
                ),

                // HOVER DETAILS OUTSIDE DONUT

                if (hoveredCounterId != null)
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
                            counterNames[hoveredCounterId] ??
                                'Unknown Counter',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          Text(
                            '₹${(widget.counterTotals[hoveredCounterId] ?? 0.0).toStringAsFixed(2)}',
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

          // COUNTER LEGEND

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: buildCounterLegend(),
          ),
        ],
      ),
    );
  }
}
