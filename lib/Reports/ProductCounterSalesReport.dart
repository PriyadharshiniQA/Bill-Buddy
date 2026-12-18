import 'package:billbuddy/Reports/ProductWiseDonutChart.dart';
import 'package:billbuddy/Reports/product_wise_donut_chartForBM.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/Reports/counter_wise_donut_chart.dart';

class ProductCounterSalesReport extends StatefulWidget {
  final int userId;
  final DateTime fromDate;
  final DateTime toDate;
  final String selectedPaymentMode;

  const ProductCounterSalesReport({
    super.key,
    required this.userId,
    required this.fromDate,
    required this.toDate,
    required this.selectedPaymentMode,
  });

  @override
  State<ProductCounterSalesReport> createState() =>
      _ProductCounterSalesReportState();
}

class _ProductCounterSalesReportState extends State<ProductCounterSalesReport> {
  bool isLoading = false;

  late DateTime fromDate;
  late DateTime toDate;

  String selectedPaymentMode = 'All';

  List<int> counterIds = [];

  List<Map<String, dynamic>> assignedCounters = [];

  List<Map<String, dynamic>> products = [];

  List<String> paymentModes = ['All'];

  Map<int, Map<int, double>> productCounterSales = {};

  Map<int, double> productTotals = {};

  Map<int, double> counterTotals = {};

  double grandTotal = 0;

  final ScrollController horizontalController = ScrollController();

  final ScrollController verticalController = ScrollController();
  

  @override
  void initState() {
    super.initState();

    fromDate = widget.fromDate;
    toDate = widget.toDate;

    selectedPaymentMode = widget.selectedPaymentMode;

    loadPaymentModes();

    loadProductCounterSales();
  }

  @override
  void dispose() {
    horizontalController.dispose();
    verticalController.dispose();

    super.dispose();
  }

  // --------------------------------------------------
  // 1. FORMAT AMOUNT
  // --------------------------------------------------

  String formatAmount(double amount) {
    if (amount == 0) {
      return '';
    }

    if (amount == amount.toInt()) {
      return '₹${amount.toInt()}';
    }

    return '₹${amount.toStringAsFixed(2)}';
  }

  // --------------------------------------------------
  // 2. FORMAT DATE
  // --------------------------------------------------

  String formatDate(DateTime date) {
    return DateFormat('dd-MM-yyyy').format(date);
  }

  // --------------------------------------------------
  // 3. LOAD PAYMENT MODES
  // --------------------------------------------------

  Future<void> loadPaymentModes() async {
    try {
      final db = await DatabaseTable.instance.database;

      final result = await db.rawQuery('''
        SELECT DISTINCT Bill_Mode_Name
        FROM Mode_of_Bill
        ORDER BY Bill_Mode_Name
      ''');

      final modes = result
          .map((e) => e['Bill_Mode_Name'].toString())
          .where((mode) => mode != 'All')
          .toList();

      if (!mounted) return;

      setState(() {
        paymentModes = ['All', ...modes];

        if (!paymentModes.contains(selectedPaymentMode)) {
          selectedPaymentMode = 'All';
        }
      });
    } catch (e) {
      debugPrint('Payment Mode Error: $e');
    }
  }

  // --------------------------------------------------
  // 4. DATE PICKER
  // --------------------------------------------------

  Future<void> selectDate({required bool isFromDate}) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: isFromDate ? fromDate : toDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (pickedDate == null || !mounted) return;

    setState(() {
      if (isFromDate) {
        fromDate = pickedDate;

        if (fromDate.isAfter(toDate)) {
          toDate = fromDate;
        }
      } else {
        toDate = pickedDate;

        if (toDate.isBefore(fromDate)) {
          fromDate = toDate;
        }
      }
    });
  }

  // --------------------------------------------------
  // 5. LOAD PRODUCT COUNTER SALES
  // --------------------------------------------------

  Future<void> loadProductCounterSales() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;

      counterIds = [];
      assignedCounters = [];
      products = [];

      productCounterSales = {};
      productTotals = {};
      counterTotals = {};

      grandTotal = 0;
    });

    try {
      final db = await DatabaseTable.instance.database;

      // Get Branch Manager assigned counter IDs

      final ids = await DatabaseTable.instance.getBranchManagerCounterIds(
        widget.userId,
      );

      final uniqueIds = List<int>.from(ids).toSet().toList();

      if (uniqueIds.isEmpty) return;

      // Get assigned counter names

      final placeholders = List.filled(uniqueIds.length, '?').join(',');

      final counterResult = await db.rawQuery('''
        SELECT Counter_Id, Counter_Name
        FROM Counter
        WHERE Counter_Id IN ($placeholders)
        AND Is_Active = 1
        ORDER BY Counter_Name
      ''', uniqueIds);

      assignedCounters = List<Map<String, dynamic>>.from(counterResult);

      counterIds = assignedCounters
          .map((counter) => (counter['Counter_Id'] as num).toInt())
          .toList();

      // Get all active products

      final productResult = await db.rawQuery('''
        SELECT Item_Menu_Id, Item_Name
        FROM Items_Menu
        WHERE Is_Active = 1
        ORDER BY Item_Name
      ''');

      products = List<Map<String, dynamic>>.from(productResult);

      if (counterIds.isEmpty) return;

      // Get product sales

      final salesData = await DatabaseTable.instance.getProductSales(
        counterIds: counterIds,
        fromDate: fromDate,
        toDate: toDate,
        paymentMode: selectedPaymentMode,
      );

      // Prepare product-counter sales matrix

      for (final row in salesData) {
        final int productId = (row['Item_Menu_Id'] as num).toInt();

        final int counterId = (row['Counter_Id'] as num).toInt();

        final double amount = (row['Product_Sales'] as num).toDouble();

        productCounterSales.putIfAbsent(productId, () => {});

        productCounterSales[productId]![counterId] = amount;
      }

      // Sort products by name

      products.sort(
        (a, b) =>
            a['Item_Name'].toString().compareTo(b['Item_Name'].toString()),
      );

      // Calculate totals

      calculateTotals();
    } catch (e) {
      debugPrint('Product Counter Sales Error: $e');

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Unable to load sales: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // 6. CALCULATE TOTALS
  // --------------------------------------------------

  void calculateTotals() {
    productTotals = {};

    counterTotals = {for (var id in counterIds) id: 0};

    grandTotal = 0;

    for (final product in products) {
      final int productId = (product['Item_Menu_Id'] as num).toInt();

      double productTotal = 0;

      for (final counterId in counterIds) {
        final amount = productCounterSales[productId]?[counterId] ?? 0;

        productTotal += amount;

        counterTotals[counterId] = (counterTotals[counterId] ?? 0) + amount;
      }

      productTotals[productId] = productTotal;

      grandTotal += productTotal;
    }
  }

  // --------------------------------------------------
  // 7. DATE FILTER WIDGET
  // --------------------------------------------------

  Widget dateFilter({
    required String label,
    required DateTime date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 170,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_month, size: 18, color: Colors.indigo.shade700),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  Text(
                    formatDate(date),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // 8. FILTER SECTION
  // --------------------------------------------------

  Widget buildFilters() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Wrap(
        spacing: 15,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          dateFilter(
            label: 'From Date',
            date: fromDate,
            onTap: () => selectDate(isFromDate: true),
          ),

          dateFilter(
            label: 'To Date',
            date: toDate,
            onTap: () => selectDate(isFromDate: false),
          ),

          SizedBox(
            width: 170,
            child: DropdownButtonFormField<String>(
              value: selectedPaymentMode,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Payment Mode',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
              items: paymentModes.map((mode) {
                return DropdownMenuItem<String>(value: mode, child: Text(mode));
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedPaymentMode = value;
                  });
                }
              },
            ),
          ),

          ElevatedButton.icon(
            onPressed: isLoading ? null : loadProductCounterSales,
            icon: const Icon(Icons.search, size: 18),
            label: const Text('Search'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),

          OutlinedButton.icon(
            onPressed: isLoading
                ? null
                : () {
                    setState(() {
                      fromDate = DateTime.now();
                      toDate = DateTime.now();
                      selectedPaymentMode = 'All';
                    });

                    loadProductCounterSales();
                  },
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // 9. PRODUCT ROWS - LEFT
  // --------------------------------------------------

  List<DataRow> buildProductRows() {
    final rows = products.map((product) {
      return DataRow(
        cells: [
          DataCell(
            SizedBox(
              width: 78,
              child: Text(
                product['Item_Name'].toString(),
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

    // Counter Total row

    rows.add(
      DataRow(
        color: WidgetStateProperty.all(Colors.indigo.shade50),
        cells: const [
          DataCell(
            Text(
              'Counter Total',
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

    return rows;
  }

  // --------------------------------------------------
  // 10. COUNTER ROWS - MIDDLE
  // --------------------------------------------------

  List<DataRow> buildCounterRows(double counterColumnWidth) {
    final rows = products.map((product) {
      final int productId = (product['Item_Menu_Id'] as num).toInt();

      return DataRow(
        cells: counterIds.isEmpty
            ? [const DataCell(Text('-'))]
            : counterIds.map((counterId) {
                final amount = productCounterSales[productId]?[counterId] ?? 0;

                return DataCell(
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(formatAmount(amount)),
                  ),
                );
              }).toList(),
      );
    }).toList();

    // Counter Total row

    rows.add(
      DataRow(
        color: WidgetStateProperty.all(Colors.indigo.shade50),
        cells: counterIds.isEmpty
            ? [const DataCell(Text('-'))]
            : counterIds.map((counterId) {
                return DataCell(
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(formatAmount(counterTotals[counterId] ?? 0)),
                  ),
                );
              }).toList(),
      ),
    );

    return rows;
  }

  // --------------------------------------------------
  // 11. PRODUCT TOTAL ROWS - RIGHT
  // --------------------------------------------------

  List<DataRow> buildProductTotalRows() {
    final rows = products.map((product) {
      final int productId = (product['Item_Menu_Id'] as num).toInt();

      return DataRow(
        cells: [
          DataCell(
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                formatAmount(productTotals[productId] ?? 0),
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

    // Grand Total row

    rows.add(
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

    return rows;
  }

  // --------------------------------------------------
  // 12. MAIN SALES TABLE + DONUT CHART
  // --------------------------------------------------

  Widget buildSalesTable() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Dynamic Counter Column Width

        final double availableCounterWidth = constraints.maxWidth - 120 - 125;

        final double calculatedWidth = counterIds.isEmpty
            ? 120
            : (availableCounterWidth - 8 - ((counterIds.length - 1) * 4)) /
                  counterIds.length;

        final double counterColumnWidth = calculatedWidth < 120
            ? 120
            : calculatedWidth;

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Scrollbar(
            controller: verticalController,
            thumbVisibility: true,
            trackVisibility: true,
            child: SingleChildScrollView(
              controller: verticalController,
              scrollDirection: Axis.vertical,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // TABLE

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // LEFT: PRODUCTS - STATIC

                      SizedBox(
                        width: 150,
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
                              columnWidth: FixedColumnWidth(142),
                              label: Text(
                                'Products',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                          rows: buildProductRows(),
                        ),
                      ),

                      // MIDDLE: COUNTERS - HORIZONTAL SCROLL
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
                              border: TableBorder.all(
                                color: Colors.grey.shade300,
                              ),
                              columnSpacing: 4,
                              horizontalMargin: 4,
                              headingRowHeight: 45,
                              dataRowMinHeight: 40,
                              dataRowMaxHeight: 40,
                              columns: counterIds.isEmpty
                                  ? [
                                      const DataColumn(
                                        label: SizedBox(
                                          width: 120,
                                          child: Text('No Counters'),
                                        ),
                                      ),
                                    ]
                                  : assignedCounters.map((counter) {
                                      return DataColumn(
                                        numeric: false,
                                        label: SizedBox(
                                          width: counterColumnWidth,
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              counter['Counter_Name']
                                                  .toString(),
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
                              rows: buildCounterRows(counterColumnWidth),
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
                          headingRowHeight:45,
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
                          rows: buildProductTotalRows(),
                        ),
                      ),
                    ],
                  ),

                  // DONUT CHART SECTION
                  const SizedBox(height: 10),
                  // const Divider(),

                  // FIRST CHART HEADING
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Counter Sales Analysis',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                      ),
                    ),
                  ),

                  const SizedBox(height: 4),

                  // COUNTER WISE DONUT CHART
                  CounterWiseDonutChart(
                    assignedCounters: assignedCounters,
                    counterTotals: counterTotals,
                    grantTotal: grandTotal,
                  ),

                  // const Divider(),

                  // SECOND CHART HEADING
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Product Sales Analysis',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                      ),
                    ),
                  ),

                  const SizedBox(height: 4),

                  // PRODUCT WISE DONUT CHART
                  ProductWiseDonutChartBM(
                    products: products,
                    productTotals: productTotals,
                    grantTotal: grandTotal,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // --------------------------------------------------
  // 13. MAIN BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Product Counter Sales'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildFilters(),

          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : counterIds.isEmpty
                ? const Center(
                    child: Text('No counters assigned to this Branch Manager'),
                  )
                : buildSalesTable(),
          ),
        ],
      ),
    );
  }
}
