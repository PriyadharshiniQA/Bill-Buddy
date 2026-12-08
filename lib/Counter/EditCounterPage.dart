
import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class EditCounterPage extends StatefulWidget {
  final int counterId;

  const EditCounterPage({
    super.key,
    required this.counterId,
  });

  @override
  State<EditCounterPage> createState() => _EditCounterPageState();
}

class _EditCounterPageState extends State<EditCounterPage> {
  final TextEditingController counterNameController =
      TextEditingController();

  bool isActive = true;
  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    fetchCounterDetails();
  }

  // FETCH EXISTING COUNTER DETAILS
  Future<void> fetchCounterDetails() async {
    final db = await DatabaseTable.instance.database;

    final result = await db.query(
      'Counter',
      where: 'Counter_Id = ?',
      whereArgs: [widget.counterId],
    );

    if (!mounted) return;

    if (result.isNotEmpty) {
      counterNameController.text =
          result.first['Counter_Name'].toString();

      isActive = result.first['Is_Active'] == 1;
    }

    setState(() {
      isLoading = false;
    });
  }

  // UPDATE COUNTER
  Future<void> updateCounter() async {
    final counterName = counterNameController.text.trim();

    if (counterName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter counter name')),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final db = await DatabaseTable.instance.database;

      // CHECK DUPLICATE COUNTER NAME
      final duplicate = await db.rawQuery(
        '''
        SELECT Counter_Id
        FROM Counter
        WHERE LOWER(TRIM(Counter_Name)) = LOWER(TRIM(?))
        AND Counter_Id != ?
        ''',
        [counterName, widget.counterId],
      );

      if (duplicate.isNotEmpty) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Counter name already exists'),
          ),
        );
        return;
      }

      await db.update(
        'Counter',
        {
          'Counter_Name': counterName,
          'Is_Active': isActive ? 1 : 0,
        },
        where: 'Counter_Id = ?',
        whereArgs: [widget.counterId],
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Counter updated successfully'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    counterNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 234, 234, 234),
      appBar: AppBar(
        title: Text(
          'Edit Counter',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: const Color(0xFF3949AB),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: isLoading
            ? const CircularProgressIndicator()
            : Container(
                width: 450,
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Counter Name',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 8),

                    TextField(
                      controller: counterNameController,
                      decoration: InputDecoration(
                        hintText: 'Enter counter name',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Counter Status',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Switch(
                          value: isActive,
                          activeColor: Colors.green,
                          onChanged: (value) {
                            setState(() {
                              isActive = value;
                            });
                          },
                        ),
                      ],
                    ),

                    Text(
                      isActive ? 'Active' : 'Inactive',
                      style: GoogleFonts.poppins(
                        color: isActive
                            ? Colors.green
                            : Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 25),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isSaving ? null : updateCounter,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              const Color(0xFF3949AB),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: isSaving
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : Text(
                                'Update Counter',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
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
