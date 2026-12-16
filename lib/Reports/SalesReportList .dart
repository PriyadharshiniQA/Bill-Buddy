import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/UserManagement/User_Database.dart';
import 'package:billbuddy/Reports/BillDetailPage.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SalesReportList extends StatefulWidget {
  final DateTime fromDate;
  final DateTime toDate;
  final String selectedPaymentMode;
  final int userId;
  final int? selectedManagerId;
  final int? selectedBranchManagerId;
  final int? selectedCounterId;
  final bool isSingleUser;

  const SalesReportList({
    super.key,
    required this.fromDate,
    required this.toDate,
    required this.selectedPaymentMode,
    required this.userId,
    required this.isSingleUser,

    this.selectedManagerId,
    required this.selectedBranchManagerId,
    required this.selectedCounterId,
  });

  @override
  State<SalesReportList> createState() => _SalesReportListState();
}

class _SalesReportListState extends State<SalesReportList> {
  List<Map<String, dynamic>> billHeaderList = [];

  bool isLoading = false;

  double totalSalesAmount = 0;

  @override
  void initState() {
    super.initState();

    getSalesReport(
      fromDate: widget.fromDate,
      toDate: widget.toDate,
      paymentMode: widget.selectedPaymentMode,
    );
  }

  @override
  void didUpdateWidget(covariant SalesReportList oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.isSingleUser != widget.isSingleUser ||
        oldWidget.selectedManagerId != widget.selectedManagerId ||
        oldWidget.selectedBranchManagerId != widget.selectedBranchManagerId ||
        oldWidget.selectedCounterId != widget.selectedCounterId ||
        oldWidget.fromDate != widget.fromDate ||
        oldWidget.toDate != widget.toDate ||
        oldWidget.selectedPaymentMode != widget.selectedPaymentMode) {
      getSalesReport(
        fromDate: widget.fromDate,
        toDate: widget.toDate,
        paymentMode: widget.selectedPaymentMode,
      );
    }
  }
  // =========================================================
  // GET SALES REPORT - ROLE BASED COUNTER FILTER
  // =========================================================

  // Future<void> getSalesReport({
  //   required DateTime fromDate,
  //   required DateTime toDate,
  //   required String paymentMode,
  // }) async {
  //   setState(() {
  //     isLoading = true;
  //   });

  //   try {
  //     // Get Logged-in User Role
  //     final userTypeId = await DatabaseTable.instance.getUserTypeId(
  //       widget.userId,
  //     );

  //     if (userTypeId == null || ![1, 2, 3, 4].contains(userTypeId)) {
  //       throw Exception('Invalid user type');
  //     }

  //     final db = await DatabaseTable.instance.database;

  //     // Get Accessible Counter IDs
  //     List<int> counterIds = [];

  //     if (userTypeId == 1) {
  //       // ADMIN
  //       if (widget.selectedManagerId != null) {
  //         counterIds = await DatabaseTable.instance.getManagerCounterIds(
  //           widget.selectedManagerId!,
  //         );
  //       } else {
  //         counterIds = await DatabaseTable.instance.getAllManagerCounterIds();
  //       }
  //     } else if (userTypeId == 2) {
  //       // MANAGER

  //       // Get all counters accessible to this Manager
  //       counterIds = await UserDatabase.getSalesReportCounterIds(
  //         widget.userId,
  //         userTypeId,
  //       );

  //       // If a Branch Manager is selected
  //       if (widget.selectedBranchManagerId != null) {
  //         // Get counters belonging to selected Branch Manager
  //         final branchCounterIds = await UserDatabase.getSalesReportCounterIds(
  //           widget.selectedBranchManagerId!,
  //           3,
  //         );

  //         // Keep only counters accessible through selected Branch Manager
  //         counterIds = counterIds
  //             .where((id) => branchCounterIds.contains(id))
  //             .toList();
  //       }
  //     } else if (userTypeId == 3) {
  //       // BRANCH MANAGER
  //       counterIds = await UserDatabase.getSalesReportCounterIds(
  //         widget.userId,
  //         userTypeId,
  //       );

  //       if (widget.selectedCounterId != null) {
  //         counterIds = counterIds
  //             .where((id) => id == widget.selectedCounterId)
  //             .toList();
  //       }
  //     } else if (userTypeId == 4) {
  //       // COUNTER USER
  //       counterIds = await UserDatabase.getSalesReportCounterIds(
  //         widget.userId,
  //         userTypeId,
  //       );
  //     }

  //     // Start Date
  //     final startDate = DateTime(fromDate.year, fromDate.month, fromDate.day);

  //     // End Date
  //     final endDate = DateTime(
  //       toDate.year,
  //       toDate.month,
  //       toDate.day,
  //     ).add(const Duration(days: 1));

  //     // Counter Filter
  //     String counterCondition = '';

  //     final List<dynamic> queryArgs = [
  //       startDate.toIso8601String(),
  //       endDate.toIso8601String(),
  //     ];

  //     if (counterIds.isEmpty) {
  //       counterCondition = 'AND 1 = 0';
  //     } else {
  //       final uniqueCounterIds = counterIds.toSet().toList();

  //       final placeholders = List.filled(
  //         uniqueCounterIds.length,
  //         '?',
  //       ).join(',');

  //       counterCondition = 'AND B.Counter_Id IN ($placeholders)';

  //       queryArgs.addAll(uniqueCounterIds);
  //     }

  //     // Payment Mode Filter
  //     String paymentCondition = '';

  //     if (paymentMode != 'All') {
  //       paymentCondition = 'AND M.Bill_Mode_Name = ?';
  //       queryArgs.add(paymentMode);
  //     }

  //     // SQL Query
  //     final result = await db.rawQuery('''
  //       SELECT
  //         B.Bill_Id,
  //         B.Bill_No,
  //         B.Total_Amount,
  //         B.Bill_Date,
  //         B.Bill_Mode_Id,
  //         M.Bill_Mode_Name,
  //         M.Bill_Prefix

  //       FROM Bill_Header B

  //       INNER JOIN Mode_of_Bill M
  //         ON B.Bill_Mode_Id = M.Bill_Mode_Id

  //       WHERE B.Bill_Date >= ?
  //         AND B.Bill_Date < ?

  //         $counterCondition

  //         $paymentCondition

  //       ORDER BY B.Bill_Date DESC
  //       ''', queryArgs);

  //     if (!mounted) return;

  //     // Calculate Total Sales Amount
  //     double amount = 0;

  //     for (final bill in result) {
  //       amount += double.tryParse(bill['Total_Amount'].toString()) ?? 0;
  //     }

  //     setState(() {
  //       billHeaderList = result;
  //       totalSalesAmount = amount;
  //     });
  //   } catch (e) {
  //     debugPrint('Sales Report Error: $e');

  //     if (mounted) {
  //       ScaffoldMessenger.of(context)
  //           .showSnackBar(SnackBar(content: Text('Sales Report Error: $e')));
  //     }
  //   } finally {
  //     if (mounted) {
  //       setState(() {
  //         isLoading = false;
  //       });
  //     }
  //   }
  // }

  Future<void> getSalesReport({
    required DateTime fromDate,
    required DateTime toDate,
    required String paymentMode,
  }) async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final db = await DatabaseTable.instance.database;

      // Date Filter
      final startDate = DateTime(fromDate.year, fromDate.month, fromDate.day);

      final endDate = DateTime(
        toDate.year,
        toDate.month,
        toDate.day,
      ).add(const Duration(days: 1));

      String counterCondition = '';
      final List<dynamic> queryArgs = [
        startDate.toIso8601String(),
        endDate.toIso8601String(),
      ];

      // SINGLE USER
      if (widget.isSingleUser) {
        counterCondition = 'AND B.User_Id = ?';
        queryArgs.add(widget.userId);
      }
      // MULTI USER - EXISTING ROLE BASED FILTER
      else {
        final userTypeId = await DatabaseTable.instance.getUserTypeId(
          widget.userId,
        );

        if (userTypeId == null || ![1, 2, 3, 4].contains(userTypeId)) {
          throw Exception('Invalid user type');
        }

        List<int> counterIds = [];

        if (userTypeId == 1) {
          // ADMIN - MANAGER + BRANCH MANAGER FILTER

          if (widget.selectedBranchManagerId != null) {
            // Step 1: Get selected Branch Manager's counters
            counterIds = await UserDatabase.getSalesReportCounterIds(
              widget.selectedBranchManagerId!,
              3,
            );

            // Step 2: If Manager selected, restrict to that Manager's counters
            if (widget.selectedManagerId != null) {
              final managerCounterIds = await DatabaseTable.instance
                  .getManagerCounterIds(widget.selectedManagerId!);

              counterIds = counterIds
                  .where((id) => managerCounterIds.contains(id))
                  .toList();
            }
          } else if (widget.selectedManagerId != null) {
            // Only selected Manager's complete sales
            counterIds = await DatabaseTable.instance.getManagerCounterIds(
              widget.selectedManagerId!,
            );
          } else {
            // All Managers + All Branch Managers
            counterIds = await DatabaseTable.instance.getAllBranchManagerCounterIds();
          }
        } else if (userTypeId == 2) {
          // MANAGER

          // Step 1: Get all counters mapped to this Manager
          counterIds = await DatabaseTable.instance.getManagerCounterIds(
            widget.userId,
          );

          // Step 2: If a Branch Manager is selected
          if (widget.selectedBranchManagerId != null) {
            final branchCounterIds = await DatabaseTable.instance
                .getBranchManagerCounterIds(widget.selectedBranchManagerId!);

            // Step 3: Filter only selected Branch Manager's counters
            counterIds = counterIds
                .where((id) => branchCounterIds.contains(id))
                .toList();
          }
        } else if (userTypeId == 3) {
          // BRANCH MANAGER
          counterIds = await UserDatabase.getSalesReportCounterIds(
            widget.userId,
            userTypeId,
          );

          if (widget.selectedCounterId != null) {
            counterIds = counterIds
                .where((id) => id == widget.selectedCounterId)
                .toList();
          }
        } else if (userTypeId == 4) {
          // COUNTER USER
          counterIds = await UserDatabase.getSalesReportCounterIds(
            widget.userId,
            userTypeId,
          );
        }

        if (counterIds.isEmpty) {
          counterCondition = 'AND 1 = 0';
        } else {
          final uniqueCounterIds = counterIds.toSet().toList();

          final placeholders = List.filled(
            uniqueCounterIds.length,
            '?',
          ).join(',');

          counterCondition = 'AND B.Counter_Id IN ($placeholders)';

          queryArgs.addAll(uniqueCounterIds);
        }
      }

      // PAYMENT MODE FILTER
      String paymentCondition = '';

      if (paymentMode != 'All') {
        paymentCondition = 'AND M.Bill_Mode_Name = ?';
        queryArgs.add(paymentMode);
      }

      // SQL QUERY
      final result = await db.rawQuery('''
      SELECT
        B.Bill_Id,
        B.Bill_No,
        B.Total_Amount,
        B.Bill_Date,
        B.Bill_Mode_Id,
        M.Bill_Mode_Name,
        M.Bill_Prefix

      FROM Bill_Header B

      INNER JOIN Mode_of_Bill M
        ON B.Bill_Mode_Id = M.Bill_Mode_Id

      WHERE B.Bill_Date >= ?
        AND B.Bill_Date < ?

        $counterCondition

        $paymentCondition

      ORDER BY B.Bill_Date DESC
    ''', queryArgs);

      if (!mounted) return;

      double amount = 0;

      for (final bill in result) {
        amount += double.tryParse(bill['Total_Amount'].toString()) ?? 0;
      }

      setState(() {
        billHeaderList = result;
        totalSalesAmount = amount;
      });

      debugPrint('Sales Report Bills: ${result.length}');
      debugPrint('Sales Report Amount: $totalSalesAmount');
    } catch (e, stackTrace) {
      debugPrint('Sales Report Error: $e');
      debugPrint('Stack Trace: $stackTrace');

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Sales Report Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // =========================================================
  // SALES REPORT LIST UI
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          // Search Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: isLoading
                    ? null
                    : () {
                        getSalesReport(
                          fromDate: widget.fromDate,
                          toDate: widget.toDate,
                          paymentMode: widget.selectedPaymentMode,
                        );
                      },
                icon: const Icon(Icons.search),
                label: Text(
                  'Search',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Loading
          if (isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          // No Bills
          else if (billHeaderList.isEmpty)
            const Expanded(child: Center(child: Text('No Bills Found')))
          // Bill List
          else
            Expanded(
              child: ListView.builder(
                itemCount: billHeaderList.length,
                itemBuilder: (context, index) {
                  final bill = billHeaderList[index];

                  final billNo = '${bill['Bill_Prefix']}${bill['Bill_Id']}';

                  final billDate = DateTime.parse(bill['Bill_Date'].toString());

                  final totalAmount =
                      double.tryParse(bill['Total_Amount'].toString()) ?? 0;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      // Bill Number and Amount
                      title: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => BillDetailPage(
                                      billId: int.parse(
                                        bill['Bill_Id'].toString(),
                                      ),
                                    ),
                                  ),
                                );
                              },
                              child: Text(
                                billNo,
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.indigo,
                                ),
                              ),
                            ),
                          ),
                          Text(
                            '₹${totalAmount.toStringAsFixed(2)}',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.indigo.shade700,
                            ),
                          ),
                        ],
                      ),

                      // Date and Payment Mode
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.calendar_month, size: 15),
                                const SizedBox(width: 10),
                                Text(
                                  '${billDate.day}-${billDate.month}-${billDate.year}',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              bill['Bill_Mode_Name'].toString(),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

          // Bottom Total Amount
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.indigo.shade50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Sales Amount',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '₹${totalSalesAmount.toStringAsFixed(2)}',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 5),
        ],
      ),
    );
  }
}
