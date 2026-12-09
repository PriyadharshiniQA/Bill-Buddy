import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/SignUp/AddCounter.dart';
import 'package:billbuddy/UserManagement/ManagerMapping.dart';
import 'package:billbuddy/UserManagement/User_Database.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Adduser extends StatefulWidget {
  final int loggedInUserTypeId;

  const Adduser({super.key, required this.loggedInUserTypeId});

  @override
  State<Adduser> createState() => _AdduserState();
}

class _AdduserState extends State<Adduser> {
  final _formKey = GlobalKey<FormState>();

  List<Map<String, dynamic>> userRoles = [];

  int? selectedUserRoleId;

  // User Counter - Single Counter
  int? selectedCounterId;

  // Branch Manager - Multiple Counters
  List<int> selectedCounterIds = [];

  // Manager - Multiple Branch Managers
  List<int> selectedBranchManagerIds = [];
  List<Map<String, dynamic>> branchManagers = [];

  bool isLoadingBranchManagers = false;
  bool isUserActive = true;

  // Counters are loaded only once
  Future<List<Map<String, dynamic>>>? countersFuture;

  // Prevent outdated Branch Manager loading requests
  int branchManagerLoadRequest = 0;

  final TextEditingController passwordController = TextEditingController();

  final TextEditingController confirmPasswordController =
      TextEditingController();

  final TextEditingController userNameController = TextEditingController();

  final TextEditingController emailController = TextEditingController();

  @override
  void initState() {
    super.initState();

    countersFuture = UserDatabase.getCountersWithAssignmentStatus();

    loadUserRoles();
  }

  @override
  void dispose() {
    passwordController.dispose();
    confirmPasswordController.dispose();
    userNameController.dispose();
    emailController.dispose();

    super.dispose();
  }

  // Load User Roles
  Future<void> loadUserRoles() async {
    try {
      final roles = await DatabaseTable.instance.getUserRoles();

      if (!mounted) return;

      setState(() {
        userRoles = roles;
      });
    } catch (e) {
      debugPrint('Error loading User Roles: $e');
    }
  }

  // Load Active Branch Managers
  Future<void> loadBranchManagers() async {
    final requestId = ++branchManagerLoadRequest;

    if (!mounted) return;

    setState(() {
      isLoadingBranchManagers = true;
      branchManagers = [];
      selectedBranchManagerIds = [];
    });

    try {
      final managers =
          await UserDatabase.getBranchManagersWithAssignmentStatus();

      if (!mounted ||
          requestId != branchManagerLoadRequest ||
          selectedUserRoleId != 2) {
        return;
      }

      setState(() {
        branchManagers = managers;
      });
    } catch (e) {
      debugPrint('Error loading Branch Managers: $e');
    } finally {
      if (mounted && requestId == branchManagerLoadRequest) {
        setState(() {
          isLoadingBranchManagers = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        title: Text(
          'Add User',
          style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
      body: Center(child: _userContainer()),
    );
  }

  // Main User Container
  Widget _userContainer() {
    return Container(
      width: 550,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'User Details',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 20),

              _userRolesDropDown(),

              const SizedBox(height: 20),

              _userName(),

              const SizedBox(height: 15),

              _emailId(),

              const SizedBox(height: 15),

              _password(),

              const SizedBox(height: 15),

              _confirmPassword(),

              // Manager - Multiple Branch Managers
              if (selectedUserRoleId == 2) ...[
                const SizedBox(height: 20),
                _managerBranchSelection(),
              ],

              // Branch Manager - Multiple Counters
              if (selectedUserRoleId == 3) ...[
                const SizedBox(height: 20),
                _branchManagerCounters(),
              ],

              // User Counter - Single Counter
              if (selectedUserRoleId == 4) ...[
                const SizedBox(height: 20),
                _userCounter(),
              ],

              const SizedBox(height: 15),

              _userStatus(),

              const SizedBox(height: 15),

              _addButton(),
            ],
          ),
        ),
      ),
    );
  }

  // User Role Dropdown
  Widget _userRolesDropDown() {
    final filteredRoles = userRoles.where((role) {
      if (widget.loggedInUserTypeId == 2 && role['User_TypeId'] == 1) {
        return false;
      }
      return true;
    }).toList();

    return DropdownButtonFormField<int>(
      value: selectedUserRoleId,
      decoration: InputDecoration(
        labelText: 'User Role',
        prefixIcon: const Icon(Icons.manage_accounts),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      hint: const Text('Select User Role'),
      items: filteredRoles.map((role) {
        return DropdownMenuItem<int>(
          value: role['User_TypeId'] as int,
          child: Text(role['User_TypeName'].toString()),
        );
      }).toList(),
      onChanged: (value) {
        branchManagerLoadRequest++;

        setState(() {
          selectedUserRoleId = value;
          selectedCounterId = null;
          selectedCounterIds = [];
          selectedBranchManagerIds = [];
          branchManagers = [];
          isLoadingBranchManagers = false;
        });

        if (value == 2) {
          loadBranchManagers();
        }
        if (value == 3) {
          countersFuture = UserDatabase.getCountersWithAssignmentStatus();
        }
      },
    );
  }

  // Manager - Branch Manager Multi Selection
  Widget _managerBranchSelection() {
    if (isLoadingBranchManagers) {
      return const Center(child: CircularProgressIndicator());
    }

    if (branchManagers.isEmpty) {
      return const Text(
        'Please add Branch Managers first',
        style: TextStyle(color: Colors.red),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Branch Managers',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),

          const SizedBox(height: 8),

          ...branchManagers.map((manager) {
            final int id = manager['User_Id'] as int;

            // Already assigned to another Manager
            final bool isAssigned = manager['Is_Assigned'] == 1;

            return CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                manager['User_Name'].toString(),
                style: TextStyle(
                  color: isAssigned ? Colors.grey : Colors.black,
                ),
              ),
              value: isAssigned || selectedBranchManagerIds.contains(id),
              activeColor: Colors.indigo,
              onChanged: isAssigned
                  ? null
                  : (value) {
                      setState(() {
                        if (value == true) {
                          if (!selectedBranchManagerIds.contains(id)) {
                            selectedBranchManagerIds.add(id);
                          }
                        } else {
                          selectedBranchManagerIds.remove(id);
                        }
                      });
                    },
            );
          }),

          const Divider(),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${selectedBranchManagerIds.length} Branch Managers selected',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),

              TextButton(
                onPressed: () {
                  setState(() {
                    selectedBranchManagerIds.clear();
                  });
                },
                child: const Text('Clear All'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Branch Manager - Multiple Counter Selection

  Widget _branchManagerCounters() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: countersFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Text('Error: ${snapshot.error}');
        }

        final counters = snapshot.data ?? [];

        if (counters.isEmpty) {
          return const Text(
            'No active counters available',
            style: TextStyle(color: Colors.red),
          );
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade400),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select Counters',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),

              ...counters.map((counter) {
                final int counterId = counter['Counter_Id'] as int;
                final String counterName = counter['Counter_Name'].toString();

                // Only another Branch Manager assignment
                // should disable this counter.
                final bool isAssignedToAnotherBM = counter['Is_Assigned'] == 1;

                return CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    counterName,
                    style: const TextStyle(color: Colors.black),
                  ),
                  value:
                      isAssignedToAnotherBM ||
                      selectedCounterIds.contains(counterId),

                  onChanged: isAssignedToAnotherBM
                      ? null
                      : (checked) {
                          setState(() {
                            if (checked == true) {
                              selectedCounterIds.add(counterId);
                            } else {
                              selectedCounterIds.remove(counterId);
                            }
                          });
                        },
                );
              }),

              const Divider(),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${selectedCounterIds.length} counters selected',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        selectedCounterIds.clear();
                      });
                    },
                    child: const Text('Clear All'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // User Name Field
  Widget _userName() {
    return TextFormField(
      controller: userNameController,
      decoration: InputDecoration(
        labelText: 'User Name',
        hintText: 'Enter User Name',
        prefixIcon: const Icon(Icons.person_outline, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter User Name';
        }
        return null;
      },
    );
  }

  // Email ID Field
  Widget _emailId() {
    return TextFormField(
      controller: emailController,
      keyboardType: TextInputType.emailAddress,
      decoration: InputDecoration(
        labelText: 'Email ID',
        hintText: 'Enter Email ID',
        prefixIcon: const Icon(Icons.email_outlined, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter Email ID';
        }

        final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

        if (!emailRegex.hasMatch(value.trim())) {
          return 'Please enter valid Email ID';
        }

        return null;
      },
    );
  }

  // Password Field
  Widget _password() {
    return TextFormField(
      controller: passwordController,
      obscureText: false,
      decoration: InputDecoration(
        labelText: 'Password',
        hintText: 'Enter Password',
        prefixIcon: const Icon(Icons.lock_outline, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please enter Password';
        }

        if (!RegExp(r'[A-Z]').hasMatch(value)) {
          return 'At least one Uppercase letter required';
        }

        if (!RegExp(r'[a-z]').hasMatch(value)) {
          return 'At least one Lowercase letter required';
        }

        if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\;/~`]').hasMatch(value)) {
          return 'At least one Special Character required';
        }

        if (value.length < 8) {
          return 'Password must be at least 8 characters';
        }

        return null;
      },
    );
  }

  // Confirm Password Field
  Widget _confirmPassword() {
    return TextFormField(
      controller: confirmPasswordController,
      obscureText: false,
      decoration: InputDecoration(
        labelText: 'Confirm Password',
        hintText: 'Re-enter Password',
        prefixIcon: const Icon(Icons.lock_reset_outlined, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please confirm Password';
        }

        if (value != passwordController.text) {
          return 'Password does not match';
        }

        return null;
      },
    );
  }

  // User Counter - Single Counter
  Widget _userCounter() {
    return CounterPage(
      onCounterChanged: (counterId) {
        setState(() {
          selectedCounterId = counterId;
        });
      },
    );
  }

  // Active / Inactive Status
  Widget _userStatus() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: SwitchListTile(
        title: Text(
          isUserActive ? 'Active User' : 'Inactive User',
          style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          isUserActive
              ? 'User can login to the application'
              : 'User cannot login to the application',
          style: GoogleFonts.poppins(fontSize: 11),
        ),
        secondary: Icon(
          isUserActive ? Icons.check_circle : Icons.cancel,
          color: isUserActive ? Colors.green : Colors.red,
        ),
        value: isUserActive,
        activeColor: Colors.green,
        onChanged: (value) {
          setState(() {
            isUserActive = value;
          });
        },
      ),
    );
  }

  // Add User Button
  Widget _addButton() {
    return SizedBox(
      width: double.infinity,
      height: 45,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
        ),
        icon: const Icon(Icons.person_add),
        label: Text(
          'Add User',
          style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        onPressed: () async {
          if (selectedUserRoleId == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please select User Role'),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
            return;
          }

          // Manager - Branch Manager Validation
          if (selectedUserRoleId == 2) {
            if (isLoadingBranchManagers) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please wait, loading Branch Managers'),
                ),
              );
              return;
            }

            if (branchManagers.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please add Branch Managers first'),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }

            if (selectedBranchManagerIds.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please select at least one Branch Manager'),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }
          }

          // Branch Manager - Counter Validation
          if (selectedUserRoleId == 3 && selectedCounterIds.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please select at least one Counter'),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
            return;
          }

          // User Counter - Single Counter Validation
          if (selectedUserRoleId == 4 && selectedCounterId == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please select Counter'),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
            return;
          }

          if (!_formKey.currentState!.validate()) {
            return;
          }

          try {
            // Check whether Branch Managers are already assigned
            if (selectedUserRoleId == 2) {
              final assignedBranchManagers =
                  await UserDatabase.getAlreadyAssignedBranchManagers(
                    selectedBranchManagerIds,
                  );

              if (assignedBranchManagers.isNotEmpty) {
                final assignedNames = assignedBranchManagers
                    .map((manager) => manager['User_Name'].toString())
                    .join(', ');

                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'The Branch Managers are already assigned: $assignedNames',
                    ),
                    backgroundColor: Colors.red,
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 5),
                  ),
                );

                return;
              }
            }
            // Check whether selected counters are already assigned
            if (selectedUserRoleId == 3) {
              final assignedCounters =
                  await UserDatabase.getAlreadyAssignedCounters(
                    selectedCounterIds,
                  );

              if (assignedCounters.isNotEmpty) {
                final assignedNames = assignedCounters
                    .map(
                      (counter) =>
                          '${counter['Counter_Name']} '
                          '(Assigned to ${counter['User_Name']})',
                    )
                    .join('\n');

                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Some counters are already assigned:\n$assignedNames',
                    ),
                    backgroundColor: Colors.red,
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 5),
                  ),
                );

                return;
              }
            }

            // Save User and Mappings
            final result = await UserDatabase.addUser(
              userName: userNameController.text.trim(),
              email: emailController.text.trim(),
              password: passwordController.text,
              confirmPassword: confirmPasswordController.text,
              counterId: selectedCounterId,
              selectedCounterIds: selectedCounterIds,
              selectedBranchManagerIds: selectedBranchManagerIds,
              userTypeId: selectedUserRoleId!,
              isActive: isUserActive ? 1 : 0,
            );

            if (!mounted) return;

            if (result > 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('User added successfully'),
                  backgroundColor: Colors.green,
                  behavior: SnackBarBehavior.floating,
                ),
              );

              Navigator.pop(context);
            }
          } catch (e) {
            if (!mounted) return;

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Unable to add user: $e'),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
      ),
    );
  }
}
