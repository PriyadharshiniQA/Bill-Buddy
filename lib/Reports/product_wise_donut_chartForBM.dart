
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class ProductWiseDonutChartBM extends StatefulWidget {
  final List<Map<String, dynamic>> products;
  final Map<int, double> productTotals;
  final double grantTotal;

  const ProductWiseDonutChartBM({
    super.key,
    required this.products,
    required this.productTotals,
    required this.grantTotal,
  });

  @override
  State<ProductWiseDonutChartBM> createState() =>
      _ProductWiseDonutChartState();
}

class _ProductWiseDonutChartState
    extends State<ProductWiseDonutChartBM> {

  int? hoveredProductId;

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

  // 1. Product Names and Sales Amount

  Map<int, String> productNames = {};

  void calculateProductTotals() {
    productNames.clear();

    for (var product in widget.products) {
      final int productId =
          (product['Item_Menu_Id'] as num).toInt();

      productNames[productId] =
          product['Item_Name'].toString();
    }
  }

  // 2. Create Donut Chart Sections

  List<PieChartSectionData> getProductSections() {
    final productIds = widget.productTotals.keys
        .where((id) => widget.productTotals[id]! > 0)
        .toList();

    return productIds.map((productId) {
      final int index = productIds.indexOf(productId);

      final double amount =
          widget.productTotals[productId] ?? 0;

      return PieChartSectionData(
        value: amount,
        title: '',
        radius: hoveredProductId == productId ? 110 : 75,
        color: chartColors[index % chartColors.length],
        borderSide: const BorderSide(
          color: Colors.white,
          width: 2,
        ),
      );
    }).toList();
  }

  // 3. Product Legend

  Widget buildProductLegend() {
    final productIds = widget.productTotals.keys
        .where((id) => widget.productTotals[id]! > 0)
        .toList();

    return Wrap(
      spacing: 15,
      runSpacing: 12,
      children: productIds.map((productId) {
        final int index = productIds.indexOf(productId);

        final double amount =
            widget.productTotals[productId] ?? 0;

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
              '${productNames[productId]} - ₹${amount.toStringAsFixed(0)}',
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
    calculateProductTotals();

    final productIds = widget.productTotals.keys
        .where((id) => widget.productTotals[id]! > 0)
        .toList();

    if (productIds.isEmpty) {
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
      height: 650,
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
                    if (hoveredProductId != null) {
                      setState(() {
                        hoveredProductId = null;
                      });
                    }
                  },
                  child: PieChart(
                    PieChartData(
                      sections: getProductSections(),
                      centerSpaceRadius: 55,
                      sectionsSpace: 3,
                      pieTouchData: PieTouchData(
                        touchCallback: (event, response) {
                          if (event is FlPointerHoverEvent) {
                            final int? index = response
                                ?.touchedSection
                                ?.touchedSectionIndex;

                            int? newHoveredProductId;

                            if (index != null &&
                                index >= 0 &&
                                index < productIds.length) {
                              newHoveredProductId =
                                  productIds[index];
                            }

                            if (hoveredProductId !=
                                newHoveredProductId) {
                              setState(() {
                                hoveredProductId =
                                    newHoveredProductId;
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

                if (hoveredProductId != null)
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
                            productNames[hoveredProductId] ??
                                'Unknown Product',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          Text(
                            '₹${(widget.productTotals[hoveredProductId] ?? 0.0).toStringAsFixed(2)}',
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

          // PRODUCT LEGEND

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: buildProductLegend(),
          ),
        ],
      ),
    );
  }
}
