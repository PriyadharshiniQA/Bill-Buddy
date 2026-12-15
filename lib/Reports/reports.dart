import 'package:billbuddy/DatabaseTable/database_table.dart';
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
                  backgroundColor: const Color.fromARGB(255, 237, 237, 237),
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

            Card(
              elevation: 2,
              child: ListTile(
                leading: CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color.fromARGB(255, 237, 237, 237),
                  child: const Icon(
                    Icons.trending_up,
                    color: Colors.indigo,
                    size: 25,
                  ),
                ),
                title: const Text('Sales Report Analysis'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () async {
                  // Step 1: Declare counterIds
                  List<int> counterIds = [];

                  final db = DatabaseTable.instance;

                  // Step 2: Get user role
                  final userTypeId = await db.getUserTypeId(widget.userId);

                  // Step 3: Get counters based on role
                  if (userTypeId == 1) {
                    counterIds = await db.getAllManagerCounterIds();
                  } else if (userTypeId == 2) {
                    counterIds = await db.getManagerCounterIds(widget.userId);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Only Admin and Manager can access Sales Analysis',
                        ),
                        backgroundColor: Colors.red,
                        behavior: SnackBarBehavior.floating,
                      ),
                      
                    );
                    return;
                  }

                  if (!mounted) return;

                  // Step 4: Check counter list
                  if (counterIds.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('No mapped counters found')),
                    );
                    return;
                  }

                  // Step 5: Navigate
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
          ],
        ),
      ),
    );
  }
}
