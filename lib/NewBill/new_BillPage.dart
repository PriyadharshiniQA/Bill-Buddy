import 'package:billbuddy/NewBill/new_BillList.dart';
import 'package:billbuddy/NewBill/new_BillService.dart';
import 'package:billbuddy/ReviewBill/review_BillPage.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class NewBillpage extends StatefulWidget {
  final int userId;
  final bool isSingleUser;

  const NewBillpage({
    super.key,
    required this.userId,
    required this.isSingleUser,
  });

  @override
  State<NewBillpage> createState() => _NewBillpageState();
}

class _NewBillpageState extends State<NewBillpage> {
  final NewBillService service = NewBillService();

  int nextBillNo = 1;

  List<Map<String, dynamic>> itemList = [];
  List<Map<String, dynamic>> filteredItemList = [];

  Map<int, int> itemQuantities = {};
  Map<int, TextEditingController> quantityControllers = {};

  final TextEditingController searchController = TextEditingController();

  List<Map<String, dynamic>> availableCounters = [];

  int? selectedCounterId;

  bool isCounterLoading = true;
  @override
  void initState() {
    super.initState();

    _loadItems();
    _getNextBillNo();
    _loadCounters();
  }

  Future<void> _loadCounters() async {
    // Single User - Counter loading not required
    if (widget.isSingleUser) {
      if (!mounted) return;

      setState(() {
        isCounterLoading = false;
        selectedCounterId = null;
      });
      return;
    }

    // Multi User - Load assigned counters
    try {
      final result = await service.getAvailableCounters(widget.userId);

      if (!mounted) return;

      setState(() {
        availableCounters = result;

        if (result.length == 1) {
          selectedCounterId = result.first['Counter_Id'] as int;
        }

        isCounterLoading = false;
      });
    } catch (e) {
      debugPrint('Counter loading error: $e');

      if (!mounted) return;

      setState(() {
        isCounterLoading = false;
      });
    }
  }

  // Load items
  Future<void> _loadItems() async {
    final items = await service.getActiveItems();

    if (!mounted) return;

    setState(() {
      itemList = items;
      filteredItemList = items;
    });
  }

  // Get next bill number
  Future<void> _getNextBillNo() async {
    final number = await service.getNextBillNo();

    if (!mounted) return;

    setState(() {
      nextBillNo = number;
    });
  }

  // Search items
  void _searchItems() {
    final searchText = searchController.text.toLowerCase();

    setState(() {
      filteredItemList = itemList.where((item) {
        return item['Item_Name'].toString().toLowerCase().contains(searchText);
      }).toList();
    });
  }

  // Increase quantity
  void _increaseQuantity(int id) {
    setState(() {
      final quantity = (itemQuantities[id] ?? 0) + 1;
      itemQuantities[id] = quantity;
      quantityControllers[id]!.text = quantity.toString();
    });
  }

  // Decrease quantity
  void _decreaseQuantity(int id) {
    setState(() {
      final quantity = (itemQuantities[id] ?? 0) - 1;

      if (quantity > 0) {
        itemQuantities[id] = quantity;
        quantityControllers[id]!.text = quantity.toString();
      } else {
        itemQuantities.remove(id);
        quantityControllers[id]!.clear();
      }
    });
  }

  // Manual quantity change
  void _quantityChanged(int id, int quantity) {
    setState(() {
      if (quantity > 0) {
        itemQuantities[id] = quantity;
      } else {
        itemQuantities.remove(id);
      }
    });
  }

  // Calculations
  int get totalCombination => service.getTotalCombination(itemQuantities);

  int get totalQuantity => service.getTotalQuantity(itemQuantities);

  double get totalAmount => service.getTotalAmount(itemList, itemQuantities);

  Future<void> _reviewBill() async {
    if (!widget.isSingleUser && selectedCounterId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a counter'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    // Step 1: Selected items list
    List<Map<String, dynamic>> selectedItems = [];

    for (var item in itemList) {
      final id = item['Item_Menu_Id'];
      final quantity = itemQuantities[id] ?? 0;

      if (quantity > 0) {
        selectedItems.add({
          'Item_Menu_Id': id,
          'Item_Name': item['Item_Name'],
          'Price': item['Price'],
          'Quantity': quantity,
        });
      }
    }

    // Step 2: Open Review page
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReviewBillpage(
          selectedItems: selectedItems,
          totalAmount: totalAmount,
          billNo: nextBillNo,
          counterId: selectedCounterId,
          userId: widget.userId,
        ),
      ),
    );

    // Step 3: Receive updated list
    if (!mounted) return;

    if (result == true) {
      setState(() {
        itemQuantities.clear();

        for (var controller in quantityControllers.values) {
          controller.clear();
        }
      });

      await _getNextBillNo();
    } else if (result is List) {
      setState(() {
        // Updated quantity from Review Bill page
        final Map<int, int> updatedQuantities = {};

        for (var item in result) {
          final int id = item['Item_Menu_Id'];
          final int qty = item['Quantity'];

          if (qty > 0) {
            updatedQuantities[id] = qty;
          }
        }

        // Update New Bill quantities
        itemQuantities.clear();
        itemQuantities.addAll(updatedQuantities);

        // Update TextField controllers
        for (var entry in updatedQuantities.entries) {
          quantityControllers[entry.key]?.text = entry.value.toString();
        }

        // Clear deleted item controllers
        for (var id in quantityControllers.keys) {
          if (!updatedQuantities.containsKey(id)) {
            quantityControllers[id]?.clear();
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 234, 234, 234),

      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 234, 234, 234),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'New Bill',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Bill No: $nextBillNo',
              style: GoogleFonts.poppins(fontSize: 13),
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            // Counter Dropdown
            // Counter Dropdown - Multi User only
            if (!widget.isSingleUser) ...[
              if (isCounterLoading)
                const CircularProgressIndicator()
              else if (availableCounters.isEmpty)
                const Text(
                  'No active counter assigned to this user',
                  style: TextStyle(color: Colors.red),
                )
              else
                DropdownButtonFormField<int>(
                  initialValue: selectedCounterId,
                  decoration: InputDecoration(
                    labelText: 'Select Counter',
                    prefixIcon: const Icon(Icons.store),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  items: availableCounters.map((counter) {
                    return DropdownMenuItem<int>(
                      value: counter['Counter_Id'] as int,
                      child: Text(counter['Counter_Name'].toString()),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedCounterId = value;
                    });
                  },
                ),
              const SizedBox(height: 15),
            ],

            Expanded(
              child: NewBillList(
                items: filteredItemList,
                quantities: itemQuantities,
                controllers: quantityControllers,
                onIncrease: _increaseQuantity,
                onDecrease: _decreaseQuantity,
                onQuantityChanged: _quantityChanged,
                searchController: searchController,
                onSearchChanged: _searchItems,
              ),
            ),
          ],
        ),
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Container(
            height: 110,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.indigo,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Item Selection: $totalCombination',
                      style: const TextStyle(color: Colors.white),
                    ),
                    Text(
                      'Quantity: $totalQuantity',
                      style: const TextStyle(color: Colors.white),
                    ),
                    Text(
                      '₹${totalAmount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                ElevatedButton(
                  onPressed:
                      totalQuantity == 0 ||
                          (!widget.isSingleUser &&
                              (selectedCounterId == null || isCounterLoading))
                      ? null
                      : _reviewBill,
                  child: const Text('Review Bill'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();

    for (var controller in quantityControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }
}
