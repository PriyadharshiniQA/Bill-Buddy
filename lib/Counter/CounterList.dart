
import 'package:billbuddy/Counter/EditCounterPage.dart';
import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CounterList extends StatefulWidget {
  const CounterList({super.key});

  @override
  State<CounterList> createState() => CounterListState();
}

class CounterListState extends State<CounterList> {
  final TextEditingController searchController = TextEditingController();

List<Map<String, dynamic>> filteredCounterList = [];
  List<Map<String, dynamic>> counterList = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadCounters();
  }
  @override
void dispose() {
  searchController.dispose();
  super.dispose();
}

  // LOAD COUNTERS FROM SQLITE
  Future<void> loadCounters() async {
    try {
      final db = await DatabaseTable.instance.database;

      final result = await db.query(
        'Counter',
        orderBy: 'Counter_Id DESC',
      );

      if (!mounted) return;

      setState(() {
  counterList = result;
  filteredCounterList = result;
  isLoading = false;
});
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      debugPrint('Counter loading error: $e');
    }
  }
  void searchCounters(String value) {
  setState(() {
    filteredCounterList = counterList.where((counter) {
      final counterName =
          counter['Counter_Name']?.toString().toLowerCase() ?? '';

      return counterName.contains(value.toLowerCase().trim());
    }).toList();
  });
}

  // COUNTER CARD
  Widget counterTile(Map<String, dynamic> counter) {
    final bool isActive = counter['Is_Active'] == 1;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(
        horizontal: 5,
        vertical: 7,
      ),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        child: Row(
          children: [
            // STORE ICON
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8EAF6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.store_rounded,
                color: Color(0xFF3949AB),
                size: 25,
              ),
            ),

            const SizedBox(width: 15),

            // COUNTER NAME
            Expanded(
              child: Text(
                counter['Counter_Name']?.toString() ?? '',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ),

            // EDIT BUTTON
            IconButton(
              tooltip: 'Edit Counter',
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EditCounterPage(
                      counterId: counter['Counter_Id'] as int,
                    ),
                  ),
                );

                if (result == true) {
                  await loadCounters();
                }
              },
              icon: const Icon(
                Icons.edit_rounded,
                color: Color(0xFF3949AB),
                size: 22,
              ),
            ),

            const SizedBox(width: 8),

            // ACTIVE / INACTIVE SYMBOL
            Icon(
              isActive
                  ? Icons.check_circle
                  : Icons.cancel,
              color: isActive
                  ? Colors.green
                  : Colors.red,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }


 
  // MAIN BUILD
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // SEARCH FIELD ABOVE CONTAINER
          SizedBox(
            width: 700,
            child: TextField(
              controller: searchController,
              onChanged: searchCounters,
              decoration: InputDecoration(
                hintText: 'Search Counter...',
                hintStyle: GoogleFonts.poppins(
                  fontSize: 13,
                  color: Colors.grey,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: Color(0xFF3949AB),
                ),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          searchController.clear();
                          searchCounters('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: Color(0xFFDDDDDD),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: Color(0xFFDDDDDD),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 15),

          // COUNTER CONTAINER
          Container(
            width: 700,
            height: 500,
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
            child: SizedBox(
              height: 350,
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : filteredCounterList.isEmpty
                      ? Center(
                          child: Text(
                            searchController.text.isNotEmpty
                                ? 'No Matching Counters Found'
                                : 'No Counters Added Yet',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: filteredCounterList.length,
                          itemBuilder: (context, index) {
                            return counterTile(
                              filteredCounterList[index],
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }

}
