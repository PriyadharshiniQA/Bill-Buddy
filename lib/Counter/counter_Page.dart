
import 'package:billbuddy/Counter/AddCounterPage.dart';
import 'package:billbuddy/Counter/CounterList.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Counters extends StatefulWidget {
  const Counters({super.key});

  @override
  State<Counters> createState() => _CountersState();
}

class _CountersState extends State<Counters> {

  final GlobalKey<CounterListState> counterListKey =
      GlobalKey<CounterListState>();

  // ADD BUTTON
  Widget addButton() {
    return Tooltip(
      message: 'Add Counter',
      child: ElevatedButton.icon(
        onPressed: () async {

          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddCounter(),
            ),
          );

          if (!mounted) return;

          if (result == true) {
            counterListKey.currentState?.loadCounters();
          }
        },

        icon: const Icon(
          Icons.add,
          color: Colors.white,
          size: 20,
        ),

        label: const Text(
          'Add',
          style: TextStyle(color: Colors.white),
        ),

        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.indigo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),

      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F5F7),
        title: Text(
          'Counter',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(10),

        child: Column(
          children: [

            // ADD BUTTON
            Align(
              alignment: Alignment.center,
              
              child: addButton(),
            ),

            const SizedBox(height: 15),

            // COUNTER LIST
            Expanded(
              child: CounterList(
                key: counterListKey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
