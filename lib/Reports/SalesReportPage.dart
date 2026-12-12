import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/Reports/SalesReportList%20.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SalesReportPage extends StatefulWidget {
  final int userId;
  final int? selectedManagerId;
  final int? selectedBranchManagerId;
  final int? selectedCounterId;
  final String? initialPaymentMode;
  final bool isSingleUser;
  const SalesReportPage({
    super.key,
    required this.userId,
    this.selectedManagerId,
    this.selectedBranchManagerId,
    this.selectedCounterId,
    this.initialPaymentMode,
    required this.isSingleUser,
  });

  @override
  State<SalesReportPage> createState() => _SalesReportPageState();
}

class _SalesReportPageState extends State<SalesReportPage> {
  int? userTypeId;
  int? counterId;
  // Variables
  DateTime fromDate = DateTime.now();
  DateTime toDate = DateTime.now();

  String selectedPaymentMode = 'All';

  List<String> paymentModes = ['All'];
  //Manager Dropdown in Sales report
  List<Map<String, dynamic>> managerList = [];
  int? selectedManagerId;

  //Branch Manager Dropdown in Sales report

  List<Map<String, dynamic>> branchManagerList = [];
  int? selectedBranchManagerId;

  // Branch Manager - Counter Dropdown
  List<Map<String, dynamic>> counterList = [];
  int? selectedCounterId;
  @override
  void initState() {
    super.initState();

    selectedManagerId = widget.selectedManagerId;
    selectedBranchManagerId = widget.selectedBranchManagerId;
    selectedCounterId = widget.selectedCounterId;

    selectedPaymentMode = widget.initialPaymentMode?.trim().isNotEmpty == true
        ? widget.initialPaymentMode!.trim()
        : 'All';

    // First build-லேயே selected mode dropdown-ல் இருக்க வேண்டும்
    paymentModes = [
      'All',
      if (selectedPaymentMode != 'All') selectedPaymentMode,
    ];

    getPaymentModes();
    getUserDetails();
  }

  // Future<void> getUserDetails() async {
  //   final userType = await DatabaseTable.instance.getUserTypeId(widget.userId);

  //   int? counter;
  //   List<Map<String, dynamic>> managers = [];
  //   List<Map<String, dynamic>> branchManagers = [];
  //   List<Map<String, dynamic>> counters = [];

  //   if (userType == 4) {
  //     counter = await DatabaseTable.instance.getUserCounterId(widget.userId);
  //   }

  //   // Admin - Load all Managers
  //   if (userType == 1) {
  //     managers = await DatabaseTable.instance.getAllManagers();
  //   }

  //   // Manager - Load mapped Branch Managers
  //   if (userType == 2) {
  //     branchManagers = await DatabaseTable.instance.getManagerBranchManagers(
  //       widget.userId,
  //     );
  //   }

  //   // Branch Manager - Load mapped Counters
  //   if (userType == 3) {
  //     counters = await DatabaseTable.instance.getBranchManagerCounters(
  //       widget.userId,
  //     );
  //   }

  //   if (!mounted) return;

  //   setState(() {
  //     userTypeId = userType;
  //     counterId = counter;
  //     managerList = managers;
  //     branchManagerList = branchManagers;
  //     counterList = counters;
  //   });
  // }

  Future<void> getUserDetails() async {
    int? userType;
    int? counter;
    List<Map<String, dynamic>> managers = [];
    List<Map<String, dynamic>> branchManagers = [];
    List<Map<String, dynamic>> counters = [];

    if (widget.isSingleUser) {
      // Single User - no counter mapping needed
      userType = 1;
    } else {
      userType = await DatabaseTable.instance.getUserTypeId(widget.userId);

      if (userType == 4) {
        counter = await DatabaseTable.instance.getUserCounterId(widget.userId);
      }

      if (userType == 1) {
        managers = await DatabaseTable.instance.getAllManagers();

        branchManagers = await DatabaseTable.instance.getAllBranchManagers();
      }

      if (userType == 2) {
        branchManagers = await DatabaseTable.instance.getManagerBranchManagers(
          widget.userId,
        );
      }

      if (userType == 3) {
        counters = await DatabaseTable.instance.getBranchManagerCounters(
          widget.userId,
        );
      }
    }

    if (!mounted) return;

    setState(() {
      userTypeId = userType;
      counterId = counter;
      managerList = managers;
      branchManagerList = branchManagers;
      counterList = counters;
    });
  }

  Future<void> getPaymentModes() async {
    final db = await DatabaseTable.instance.database;

    final result = await db.query(
      'Mode_of_Bill',
      columns: ['Bill_Mode_Name'],
      where: 'Is_Active = ?',
      whereArgs: [1],
    );

    if (!mounted) return;

    final allModes = [
      'All',
      ...result.map((item) => item['Bill_Mode_Name'].toString().trim()),
      selectedPaymentMode,
    ];

    // Remove duplicate values (case-insensitive)
    final uniqueModes = <String>[];

    for (final mode in allModes) {
      if (mode.isNotEmpty &&
          !uniqueModes.any(
            (existing) => existing.toLowerCase() == mode.toLowerCase(),
          )) {
        uniqueModes.add(mode);
      }
    }

    setState(() {
      paymentModes = uniqueModes;
    });
  }

  // From Date
  Future<void> selectedFromDate() async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: fromDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (pickedDate != null) {
      setState(() {
        fromDate = pickedDate;

        if (toDate.isBefore(fromDate)) {
          toDate = fromDate;
        }
      });
    }
  }

  // To Date
  Future<void> selectToDate() async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: toDate.isBefore(fromDate) ? fromDate : toDate,
      firstDate: fromDate,
      lastDate: DateTime.now(),
    );

    if (pickedDate != null) {
      setState(() {
        toDate = pickedDate;
      });
    }
  }

  // Date Picker Field
  Widget datePickerField({
    required String label,
    required DateTime selectedDate,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.calendar_month),
        ),
        child: Text(
          '${selectedDate.day}-${selectedDate.month}-${selectedDate.year}',
        ),
      ),
    );
  }

  Widget managerDropdown() {
    return DropdownButtonFormField<int?>(
      value: selectedManagerId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Select Manager',
        border: OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem<int?>(value: null, child: Text('All Managers')),
        ...managerList.map((manager) {
          return DropdownMenuItem<int?>(
            value: manager['User_Id'] as int,
            child: Text(manager['User_Name'].toString()),
          );
        }),
      ],
      onChanged: (value) async {
        setState(() {
          selectedManagerId = value;
          selectedBranchManagerId = null;
          branchManagerList = [];
        });

        final updatedList = value == null
            ? await DatabaseTable.instance.getAllBranchManagers()
            : await DatabaseTable.instance.getManagerBranchManagers(value);

        if (!mounted || selectedManagerId != value) return;

        setState(() {
          branchManagerList = updatedList;
        });
      },
    );
  }

  Widget branchManagerDropdown() {
    return DropdownButtonFormField<int?>(
      value: selectedBranchManagerId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Select Branch Manager',
        border: OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem<int?>(
          value: null,
          child: Text('All Branch Managers'),
        ),
        ...branchManagerList.map((manager) {
          return DropdownMenuItem<int?>(
            value: manager['User_Id'] as int,
            child: Text(manager['User_Name'].toString()),
          );
        }),
      ],
      onChanged: (value) {
        setState(() {
          selectedBranchManagerId = value;
        });
      },
    );
  }

  Widget counterDropdown() {
    return DropdownButtonFormField<int?>(
      value: selectedCounterId,
      decoration: const InputDecoration(
        labelText: 'Select Counter',
        border: OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem<int?>(value: null, child: Text('All Counters')),
        ...counterList.map((counter) {
          return DropdownMenuItem<int?>(
            value: counter['Counter_Id'] as int,
            child: Text(counter['Counter_Name'].toString()),
          );
        }),
      ],
      onChanged: (value) {
        setState(() {
          selectedCounterId = value;
        });
      },
    );
  }

  // Payment Mode Dropdown
  Widget paymentModeDropdown() {
    return DropdownButtonFormField<String>(
      value: selectedPaymentMode,

      decoration: const InputDecoration(
        labelText: 'Payment Mode',
        border: OutlineInputBorder(),
      ),

      items: paymentModes.map((mode) {
        return DropdownMenuItem<String>(value: mode, child: Text(mode));
      }).toList(),

      onChanged: (value) {
        if (value == null) return;

        setState(() {
          selectedPaymentMode = value;
        });
      },
    );
  }

  // Main UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 234, 234, 234),

      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 234, 234, 234),

        title: Text(
          'Sales Report',
          style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          children: [
            // From Date and To Date
            Row(
              children: [
                Expanded(
                  child: datePickerField(
                    label: 'From Date',
                    selectedDate: fromDate,
                    onTap: selectedFromDate,
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: datePickerField(
                    label: 'To Date',
                    selectedDate: toDate,
                    onTap: selectToDate,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),
            // Admin - Manager Dropdown
            if (!widget.isSingleUser && userTypeId == 1) ...[
              managerDropdown(),
              const SizedBox(height: 15),
            ],
            // Admin - Branch Manager Dropdown
            if (!widget.isSingleUser && userTypeId == 1) ...[
              branchManagerDropdown(),
              const SizedBox(height: 15),
            ],

            // Manager - Branch Manager Dropdown
            if (!widget.isSingleUser && userTypeId == 2) ...[
              branchManagerDropdown(),
              const SizedBox(height: 15),
            ],

            // Branch Manager - Counter Dropdown
            if (!widget.isSingleUser && userTypeId == 3) ...[
              counterDropdown(),
              const SizedBox(height: 15),
            ],

            // Payment Mode
            paymentModeDropdown(),

            const SizedBox(height: 15),

            // Sales Report List
            SalesReportList(
              fromDate: fromDate,
              toDate: toDate,
              selectedPaymentMode: selectedPaymentMode,
              userId: widget.userId,
              isSingleUser: widget.isSingleUser,
              selectedManagerId: selectedManagerId,
              selectedBranchManagerId: selectedBranchManagerId,
              selectedCounterId: selectedCounterId,
            ),
          ],
        ),
      ),
    );
  }
}
