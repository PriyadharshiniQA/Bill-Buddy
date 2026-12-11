
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:billbuddy/DatabaseTable/database_table.dart';

class AddCounter extends StatefulWidget {
  const AddCounter({super.key});

  @override
  State<AddCounter> createState() => _AddCounterState();
}

class _AddCounterState extends State<AddCounter> {

  final TextEditingController counterNameController =
      TextEditingController();

  bool isActive = true;
  bool isSaving = false;

  @override
  void dispose() {
    counterNameController.dispose();
    super.dispose();
  }

  // ADD COUNTER TO SQLITE DATABASE
  Future<void> addCounter() async {

    final counterName = counterNameController.text.trim();

    if (counterName.isEmpty) {
      showMessage('Please enter Counter Name');
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final db = await DatabaseTable.instance.database;

      // CHECK DUPLICATE COUNTER
      final existingCounter = await db.rawQuery(
        '''
        SELECT Counter_Id
        FROM Counter
        WHERE LOWER(TRIM(Counter_Name)) = LOWER(TRIM(?))
        ''',
        [counterName],
      );

      if (existingCounter.isNotEmpty) {
        showMessage('Counter already exists!', isError: true);
        return;
      }

      // INSERT COUNTER
      await db.insert(
        'Counter',
        {
          'Counter_Name': counterName,
          'Is_Active': isActive ? 1 : 0,
        },
      );
      if (!mounted) return;

Navigator.pop(context, true);

      counterNameController.clear();

      setState(() {
        isActive = true;
      });

      showMessage('Counter added successfully');

    } catch (e) {
      showMessage('Error adding counter: $e');

    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // SNACKBAR
  void showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(color: Colors.white),
        ),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ADD COUNTER CONTAINER WIDGET
  Widget buildAddCounterWidget() {
    return Container(
    
      width: 700,
      height: 400,
     
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            blurRadius: 5,
            spreadRadius: 1,
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // COUNTER NAME
          Text(
            'Counter Name',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          TextField(
            controller: counterNameController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'Enter Counter Name',
              prefixIcon: const Icon(
                Icons.store,
                color: Colors.indigo,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
            ),
          ),

          const SizedBox(height: 18),

          // ACTIVE / INACTIVE
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [

              Text(
                'Status',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),

              Row(
                children: [

                  Text(
                    isActive ? 'Active' : 'Inactive',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: isActive ? Colors.green : Colors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(width: 8),

                  Switch(
                    value: isActive,
                    activeThumbColor: Colors.indigo,
                    onChanged: (value) {
                      setState(() {
                        isActive = value;
                      });
                    },
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 18),

          // ADD COUNTER BUTTON
          SizedBox(
            width: double.infinity,
            height: 45,

            child: ElevatedButton.icon(
              onPressed: isSaving ? null : addCounter,

              icon: const Icon(Icons.add),

              label: Text(
                isSaving ? 'Saving...' : 'Add Counter',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                ),
              ),

              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 234, 234, 234),

      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 234, 234, 234),
        title: Text(
          'Add Counter',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),

     body: Center(
  child: SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: buildAddCounterWidget(),
  ),
),
    );
  }
}
