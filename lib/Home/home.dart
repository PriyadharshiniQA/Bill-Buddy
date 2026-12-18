import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/Reports/SalesReportPage.dart';
import 'package:billbuddy/Sounds/achievement_sound.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'payment_summary.dart';

class HomePage extends StatefulWidget {
  final int userId;
  final bool isSingleUser;
  final int? selectedManagerId;
  final int? selectedBranchManagerId;
  final int? selectedCounterId;

  const HomePage({
    super.key,
    required this.userId,
    required this.isSingleUser,
    this.selectedManagerId,
    this.selectedBranchManagerId,
    this.selectedCounterId,
  });

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  int totalBills = 0;
  double totalAmount = 0;

  List<Map<String, dynamic>> paymentSummary = [];
  String userName = '';
  String userRole = '';

  @override
  void initState() {
    super.initState();
    loadDashboard();
    loadUserName();
    loadUserRole();
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.isSingleUser != widget.isSingleUser ||
        oldWidget.selectedManagerId != widget.selectedManagerId ||
        oldWidget.selectedBranchManagerId != widget.selectedBranchManagerId ||
        oldWidget.selectedCounterId != widget.selectedCounterId) {
      loadDashboard();
    }
  }

  Future<void> loadDashboard() async {
    try {
      debugPrint('Logged User ID: ${widget.userId}');
      debugPrint('Is Single User: ${widget.isSingleUser}');

      int? counterId;
      List<int>? counterIds;
      int? userTypeId;

      // SINGLE USER
      if (widget.isSingleUser) {
        debugPrint('Single User Dashboard: ${widget.userId}');
      }
      // MULTI USER
      else {
        userTypeId = await DatabaseTable.instance.getUserTypeId(widget.userId);
        await DatabaseTable.instance.debugManagerMapping();

        debugPrint('User Type: $userTypeId');
        debugPrint('Selected Manager: ${widget.selectedManagerId}');
        debugPrint(
          'Selected Branch Manager: ${widget.selectedBranchManagerId}',
        );
        // ADMIN
        if (userTypeId == 1) {
          if (widget.selectedManagerId != null) {
            // Selected Manager:
            // All Branch Managers under this Manager
            counterIds = await DatabaseTable.instance.getManagerCounterIds(
              widget.selectedManagerId!,
            );

            // If a particular Branch Manager is selected
            if (widget.selectedBranchManagerId != null) {
              final branchCounterIds = await DatabaseTable.instance
                  .getBranchManagerCounterIds(widget.selectedBranchManagerId!);

              counterIds = counterIds!
                  .where((id) => branchCounterIds.contains(id))
                  .toList();
            }
          } else if (widget.selectedBranchManagerId != null) {
            // All Managers + One selected Branch Manager
            counterIds = await DatabaseTable.instance
                .getBranchManagerCounterIds(widget.selectedBranchManagerId!);
          } else {
            // All Managers + All Branch Managers
            counterIds = await DatabaseTable.instance
                .getAllBranchManagerCounterIds();
          }
        }
        // MANAGER
        else if (userTypeId == 2) {
          if (widget.selectedBranchManagerId != null) {
            counterIds = await DatabaseTable.instance
                .getBranchManagerCounterIds(widget.selectedBranchManagerId!);
          } else {
            counterIds = await DatabaseTable.instance.getManagerCounterIds(
              widget.userId,
            );
          }
        }
        // BRANCH MANAGER
        else if (userTypeId == 3) {
          if (widget.selectedCounterId != null) {
            counterId = widget.selectedCounterId;
          } else {
            counterIds = await DatabaseTable.instance
                .getBranchManagerCounterIds(widget.userId);
          }
        }
        // COUNTER USER
        else if (userTypeId == 4) {
          counterId = await DatabaseTable.instance.getUserCounterId(
            widget.userId,
          );

          if (counterId == null) {
            throw Exception('User counter not found');
          }
        } else {
          throw Exception('Invalid user type: $userTypeId');
        }
      }

      debugPrint('========== DASHBOARD FILTER ==========');
      debugPrint('User Type: $userTypeId');
      debugPrint('Selected Manager: ${widget.selectedManagerId}');
      debugPrint('Selected Branch Manager: ${widget.selectedBranchManagerId}');
      debugPrint('Selected Counter: ${widget.selectedCounterId}');
      debugPrint('Counter IDs: $counterIds');
      debugPrint('======================================');

      // IMPORTANT: These queries must be OUTSIDE the else block.
      final billData = await DatabaseTable.instance.getTodayDashboardSummary(
        counterId: counterId,
        counterIds: counterIds,
        userId: widget.userId,
        isSingleUser: widget.isSingleUser,
      );

      final paymentData = await DatabaseTable.instance.getTodayPaymentSummary(
        counterId: counterId,
        counterIds: counterIds,
        userId: widget.userId,
        isSingleUser: widget.isSingleUser,
      );

      if (!mounted) return;

      setState(() {
        totalBills = (billData['TotalBills'] as num).toInt();
        totalAmount = (billData['TotalAmount'] as num).toDouble();
        paymentSummary = paymentData;
      });

      debugPrint('Total Bills: $totalBills');
      debugPrint('Total Amount: $totalAmount');
    } catch (e, stackTrace) {
      debugPrint('Dashboard Error: $e');
      debugPrint('Stack Trace: $stackTrace');
    }
  }

  Future<void> loadUserName() async {
    final db = await DatabaseTable.instance.database;

    final result = await db.query(
      'Users',
      columns: ['User_Name'],
      where: 'User_Id = ?',
      whereArgs: [widget.userId],
    );

    if (result.isNotEmpty && mounted) {
      setState(() {
        userName = result.first['User_Name'].toString();
      });
    }
  }

  Future<void> loadUserRole() async {
    final db = await DatabaseTable.instance.database;

    final result = await db.rawQuery(
      '''
    SELECT UT.User_TypeName
    FROM Users U
    INNER JOIN User_Type UT
    ON U.User_TypeId = UT.User_TypeId
    WHERE U.User_Id = ?
  ''',
      [widget.userId],
    );

    if (result.isNotEmpty && mounted) {
      setState(() {
        userRole = result.first['User_TypeName'].toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),

      body: RefreshIndicator(
        onRefresh: loadDashboard,

        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good to see you, $userName! 👋',
                style: GoogleFonts.poppins(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.indigo,
                ),
              ),

              const SizedBox(height: 10),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8EAF6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 15,
                      color: Colors.indigo,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      userRole,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.indigo,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'Today\'s  Overview',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                DateFormat('dd-MM-yyyy').format(DateTime.now()),
                style: const TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SalesReportPage(
                              userId: widget.userId,
                              isSingleUser: widget.isSingleUser,
                              selectedManagerId: widget.selectedManagerId,
                              selectedBranchManagerId:
                                  widget.selectedBranchManagerId,
                              selectedCounterId: widget.selectedCounterId,
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(15),
                      child: summaryCard(
                        'Total Bills',
                        totalBills.toString(),
                        Icons.receipt_long,
                        Colors.indigo,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SalesReportPage(
                              userId: widget.userId,
                              isSingleUser: widget.isSingleUser,
                              selectedManagerId: widget.selectedManagerId,
                              selectedBranchManagerId:
                                  widget.selectedBranchManagerId,
                              selectedCounterId: widget.selectedCounterId,
                            ),
                          ),
                        );
                      },

                      borderRadius: BorderRadius.circular(15),

                      child: summaryCard(
                        'Total Amount',
                        '₹${totalAmount.toStringAsFixed(2)}',
                        Icons.currency_rupee,
                        Colors.green,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Payment Summary Separate File
              PaymentSummary(
                paymentSummary: paymentSummary,
                onPaymentTap: (mode) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SalesReportPage(
                        userId: widget.userId,
                        isSingleUser: widget.isSingleUser,
                        selectedManagerId: widget.selectedManagerId,
                        selectedBranchManagerId: widget.selectedBranchManagerId,
                        selectedCounterId: widget.selectedCounterId,
                        initialPaymentMode: mode,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // ElevatedButton.icon(
              //   onPressed: () async {
              //     await AchievementSound.play();
              //   },
              //   icon: const Icon(Icons.music_note),
              //   label: const Text('Test Achievement Sound'),
              // ),
            ],
          ),
        ),
      ),
    );
  }

  Widget summaryCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color),
            ),

            const SizedBox(height: 12),

            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.grey.shade700,
              ),
            ),

            const SizedBox(height: 5),

            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
