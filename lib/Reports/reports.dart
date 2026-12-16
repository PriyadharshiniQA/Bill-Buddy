import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/Reports/ProductCounterSalesReport.dart';
import 'package:billbuddy/Reports/SalesAnalysisPage.dart';
import 'package:billbuddy/Reports/SalesReportPage.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class reportsPage extends StatefulWidget {
  final int userId;
  final bool isSingleUser;

  const reportsPage({
    super.key,
    required this.userId,
    required this.isSingleUser,
  });

  @override
  State<reportsPage> createState() => _reportsPageState();
}

class _reportsPageState extends State<reportsPage> {
  int? userTypeId;
  @override
  void initState() {
    super.initState();
    loadUserType();
  }

  Future<void> loadUserType() async {
    final db = DatabaseTable.instance;
    final typeId = await db.getUserTypeId(widget.userId);

    if (!mounted) return;

    setState(() {
      userTypeId = typeId;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 234, 234, 234),

      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 234, 234, 234),

        title: Text(
          'Reports',
          style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              elevation: 2,
              child: ListTile(
                leading: CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color.fromARGB(255, 238, 238, 238),
                  child: const Icon(
                    Icons.bar_chart,
                    color: Colors.indigo,
                    size: 25,
                  ),
                ),
                title: const Text('Sales Report'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SalesReportPage(
                        userId: widget.userId,
                        isSingleUser: widget.isSingleUser,
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 15),

            if (userTypeId == 1 || userTypeId == 2)
              Card(
                elevation: 2,
                child: ListTile(
                  leading: CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color.fromARGB(255, 238, 238, 238),
                    child: const Icon(
                      Icons.trending_up,
                      color: Colors.indigo,
                      size: 25,
                    ),
                  ),
                  title: const Text('Sales Analysis'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    final db = DatabaseTable.instance;

                    List<int> counterIds = [];

                    if (userTypeId == 1) {
                      counterIds = await db.getAllBranchManagerCounterIds();
                    } else if (userTypeId == 2) {
                      counterIds = await db.getManagerCounterIds(widget.userId);
                    }

                    if (!mounted) return;

                    if (counterIds.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('No mapped counters found'),
                        ),
                      );
                      return;
                    }

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            SalesAnalysisPage(counterIds: counterIds),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 15),
            if (userTypeId == 3)
              Card(
                elevation: 2,
                child: ListTile(
                  leading: CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color.fromARGB(255, 238, 238, 238),
                    child: const Icon(
                      Icons.trending_up,
                      color: Colors.indigo,
                      size: 25,
                    ),
                  ),
                  title: const Text('Sales Analysis'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProductCounterSalesReport(
                          userId: widget.userId,

                          fromDate: DateTime.now(),

                          toDate: DateTime.now(),

                          selectedPaymentMode: 'All',
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
