import 'package:billbuddy/Reports/BranchWiseDonutChart.dart';
import 'package:billbuddy/Reports/ProductWiseDonutChart.dart';
import 'package:flutter/material.dart';
import 'package:billbuddy/Reports/SalesAnalysisService.dart';
import 'package:billbuddy/Reports/ProductBranchSalesTable.dart';

class SalesAnalysisPage extends StatefulWidget {
  final List<int> counterIds;

  const SalesAnalysisPage({super.key, required this.counterIds});

  @override
  State<SalesAnalysisPage> createState() => _SalesAnalysisPageState();
}

class _SalesAnalysisPageState extends State<SalesAnalysisPage> {
  final SalesAnalysisService service = SalesAnalysisService();

  DateTime fromDate = DateTime.now();
  DateTime toDate = DateTime.now();

  bool isLoading = false;

  // Sales data
  List<Map<String, dynamic>> salesData = [];

  // Branch Manager data
  List<Map<String, dynamic>> branchData = [];
  // Active Products
  List<Map<String, dynamic>> activeProducts = [];

  @override
  void initState() {
    super.initState();
    loadSalesReport();
  }

  String formatDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> selectFromDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: fromDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        fromDate = picked;
      });
    }
  }

  Future<void> selectToDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: toDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        toDate = picked;
      });
    }
  }

  // LOAD BRANCH-WISE SALES REPORT

  Future<void> loadSalesReport() async {
    debugPrint('BRANCH SALES ANALYSIS STARTED');
    debugPrint('Counter IDs: ${widget.counterIds}');

    if (fromDate.isAfter(toDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('From Date cannot be greater than To Date'),
        ),
      );
      return;
    }

    if (widget.counterIds.isEmpty) {
      setState(() {
        salesData = [];
        branchData = [];
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No counters found')));
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      // 1. Get Product-wise Branch Manager Sales

      final result = await service.getProductBranchSales(
        counterIds: widget.counterIds,
        fromDate: formatDate(fromDate),
        toDate: formatDate(toDate),
      );

      debugPrint('Sales records: ${result.length}');
      // 2. Get All Active Products

      final products = await service.getActiveItemsMenu();

      debugPrint('Active Products Count: ${products.length}');

      for (var product in products) {
        debugPrint('Active Product: ${product['Item_Name']}');
      }

      // 2. Get Branch Manager Names
      final branches = await service.getSalesMatrixBranches(widget.counterIds);

      debugPrint('========== SALES ANALYSIS DEBUG ==========');

      debugPrint('Selected Counter IDs: ${widget.counterIds}');

      debugPrint('Branch Data Count: ${branches.length}');

      for (var branch in branches) {
        debugPrint(
          'Branch Manager ID: ${branch['Branch_Manager_Id']} '
          '| Name: ${branch['Branch_Manager_Name']}',
        );
      }

      debugPrint('==========================================');

      if (!mounted) return;

      setState(() {
        salesData = result;
        branchData = branches;
          activeProducts = products;
        isLoading = false;
      });

      debugPrint('BRANCH REPORT LOADED');
    } catch (e, stackTrace) {
      debugPrint('REPORT ERROR: $e');
      debugPrint('$stackTrace');

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to load report: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 234, 234, 234),

      appBar: AppBar(
        title: const Text('Branch-wise Product Sales'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // DATE FILTER CONTAINER
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Date Filter',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                      ),
                    ),

                    const SizedBox(height: 15),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: selectFromDate,
                            icon: const Icon(Icons.calendar_month, size: 18),
                            label: Text(
                              'From: ${formatDate(fromDate)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: selectToDate,
                            icon: const Icon(Icons.calendar_month, size: 18),
                            label: Text(
                              'To: ${formatDate(toDate)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isLoading ? null : loadSalesReport,
                        icon: const Icon(Icons.analytics),
                        label: const Text('Generate Report'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              // REPORT HEADING

              const Text(
                'Product & Branch Manager Sales Summary',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              // REPORT TABLE + DONUT CHART
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),

                  child: isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : branchData.isEmpty
                      ? const Center(child: Text('No branch data available'))
                      : SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // 1. REPORT TABLE
                              ProductBranchSalesTable(
                                salesData: salesData,
                                branchData: branchData,
                                activeProducts: activeProducts,
                              ),

                              const SizedBox(height: 10),

                              // 2. DONUT CHART
                              const Text(
                                'Product Sales Analysis',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.indigo,
                                ),
                              ),

                              const SizedBox(height: 4),

                              Productwisedonutchart(
                                salesData: salesData,
                                branchData: branchData,
                              ),

                              // const SizedBox(height: 5),
                              // 2. DONUT CHART
                              const Text(
                                'Branch Sales Analysis',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.indigo,
                                ),
                              ),

                              BranchWiseDonutChart(
                                salesData: salesData,
                                branchData: branchData,
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
