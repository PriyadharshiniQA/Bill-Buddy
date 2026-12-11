import 'package:flutter/material.dart';
import 'package:billbuddy/DatabaseTable/database_table.dart';

class CounterPage extends StatefulWidget {
  final Function(int?) onCounterChanged;
  final int? initialCounterId;
  final int? excludeUserId;
  final VoidCallback? onCounterAdded;

  const CounterPage({
    super.key,
    required this.onCounterChanged,
    this.initialCounterId,
    this.excludeUserId,
    this.onCounterAdded,
  });

  @override
  State<CounterPage> createState() => _CounterPageState();
}

class _CounterPageState extends State<CounterPage> {
  List<Map<String, dynamic>> counterList = [];

  int? selectedCounterId;

  @override
  void initState() {
    super.initState();
    loadCounters();
  }

  // Load Counter List
  Future<void> loadCounters() async {
    final db = await DatabaseTable.instance.database;

    final result = await db.rawQuery(
      '''
    SELECT
      C.Counter_Id,
      C.Counter_Name,

      EXISTS (
        SELECT 1
        FROM Users U
        WHERE U.Counter_Id = C.Counter_Id
        AND U.Is_Active = 1
        AND U.User_Id != ?
      ) AS Is_Assigned

    FROM Counter C

    WHERE C.Is_Active = 1

    ORDER BY C.Counter_Name ASC
  ''',
      [widget.excludeUserId ?? -1],
    );

    if (!mounted) return;

    setState(() {
      counterList = result;

      selectedCounterId = widget.initialCounterId;

      // Select only if counter is active
      if (!counterList.any(
        (counter) => counter['Counter_Id'] == selectedCounterId,
      )) {
        selectedCounterId = null;
      }
    });

    widget.onCounterChanged(selectedCounterId);
  }

  Future<void> addCounter() async {
    final controller = TextEditingController();

    try {
      final counterName = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Add Counter'),
            content: TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Counter Name',
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final name = controller.text.trim();

                  if (name.isNotEmpty) {
                    Navigator.of(dialogContext).pop(name);
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      if (counterName == null || counterName.isEmpty) return;

      final db = await DatabaseTable.instance.database;

      final existingCounter = await db.query(
        'Counter',
        where: 'LOWER(Counter_Name) = LOWER(?)',
        whereArgs: [counterName],
      );

      if (!mounted) return;

      if (existingCounter.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Counter Name already exists!'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final id = await db.insert('Counter', {
        'Counter_Name': counterName,
        'Is_Active': 1,
      });

      if (!mounted) return;

      await loadCounters();

      if (!mounted) return;

      setState(() {
        selectedCounterId = id;
      });

      widget.onCounterChanged(id);

      // Notify User Management page
      widget.onCounterAdded?.call();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Counter added successfully'),
         backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
        
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to add Counter: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Counter',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            IconButton(
              onPressed: addCounter,
              icon: const Icon(
                Icons.add_circle,
                color: Colors.indigo,
                size: 28,
              ),
            ),
          ],
        ),
        //DropDownfield

        DropdownButtonFormField<int>(
          key: ValueKey('${counterList.length}_$selectedCounterId'),
          value: selectedCounterId,
          isExpanded: true,

          decoration: const InputDecoration(
            hintText: 'Select Counter',
            prefixIcon: Icon(Icons.store, color: Colors.indigo),
            border: OutlineInputBorder(),
          ),

          items: counterList.map((counter) {
            final isAssigned = counter['Is_Assigned'] == 1;

            return DropdownMenuItem<int>(
              value: counter['Counter_Id'] as int,

              // Disable already assigned counters
              enabled: !isAssigned,

              child: Text(
                counter['Counter_Name'].toString(),
                style: TextStyle(
                  color: isAssigned ? Colors.grey.shade400 : Colors.black,
                ),
              ),
            );
          }).toList(),

          onChanged: (value) {
            if (value == null) return;

            setState(() {
              selectedCounterId = value;
            });

            widget.onCounterChanged(value);
          },
        ),
      ],
    );
  }
}
