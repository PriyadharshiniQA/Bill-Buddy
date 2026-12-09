import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/SignUp/AddCounter.dart';
import 'package:billbuddy/UserManagement/ManagerMapping.dart';
import 'package:billbuddy/UserManagement/User_Database.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Edituser extends StatefulWidget {
  final int userId;

  const Edituser({super.key, required this.userId});

  @override
  State<Edituser> createState() => _EdituserState();
}

class _EdituserState extends State<Edituser> {
  final _formKey = GlobalKey<FormState>();

  List<Map<String, dynamic>> userRoles = [];
  List<Map<String, dynamic>> branchManagers = [];

  int? selectedUserRoleId;
  int? selectedCounterId;

  // Branch Manager - Multiple Counters
  List<int> selectedCounterIds = [];

  // Manager - Multiple Branch Managers
  List<int> selectedBranchManagerIds = [];

  bool isUserActive = true;
  bool isLoading = true;
  bool isUpdating = false;
  bool isLoadingBranchManagers = false;

  bool isPasswordVisible = false;
  bool isConfirmPasswordVisible = false;

  int branchManagerLoadRequest = 0;

  Future<List<Map<String, dynamic>>>? countersFuture;

  final TextEditingController userNameController = TextEditingController();

  final TextEditingController emailController = TextEditingController();

  final TextEditingController passwordController = TextEditingController();

  final TextEditingController confirmPasswordController =
      TextEditingController();

  @override
  void initState() {
    super.initState();

    countersFuture = UserDatabase.getCountersWithAssignmentStatus(
      excludeUserId: widget.userId,
    );

    loadExistingUser();
  }

  @override
  void dispose() {
    userNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();

    super.dispose();
  }

  // Load Existing User
  Future<void> loadExistingUser() async {
    try {
      final roles = await DatabaseTable.instance.getUserRoles();

      final user = await UserDatabase.getUserById(widget.userId);

      if (user == null) {
        throw Exception('User not found');
      }

      final assignedCounterIds = await UserDatabase.getAssignedCounterIds(
        widget.userId,
      );

      // Get existing Branch Managers assigned to this Manager
      final assignedBranchManagerIds =
          await UserDatabase.getAssignedBranchManagerIds(widget.userId);

      if (!mounted) return;

      setState(() {
        userRoles = roles;

        userNameController.text = (user['User_Name'] ?? '').toString();

        emailController.text = (user['Email_Id'] ?? '').toString();

        passwordController.text = (user['PassWord'] ?? '').toString();

        confirmPasswordController.text = (user['Confirm_Password'] ?? '')
            .toString();

        selectedUserRoleId = user['User_TypeId'] as int?;

        selectedCounterId = user['Counter_Id'] as int?;

        selectedCounterIds = assignedCounterIds.map((id) => id as int).toList();

        selectedBranchManagerIds = assignedBranchManagerIds
            .map((id) => id as int)
            .toList();

        isUserActive = (user['Is_Active'] ?? 1) == 1;

        isLoading = false;
      });

      // If existing user is Manager, load Branch Managers
      if (selectedUserRoleId == 2) {
        await loadBranchManagers();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      _showMessage('Unable to load user: $e', Colors.red);
    }
  }

  // Load Active Branch Managers
  Future<void> loadBranchManagers() async {
    final requestId = ++branchManagerLoadRequest;

    if (!mounted) return;

    setState(() {
      isLoadingBranchManagers = true;
      branchManagers = [];
    });

    try {
      final managers = await UserDatabase.getBranchManagersWithAssignmentStatus(
        excludeManagerUserId: widget.userId,
      );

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
          'Edit User',
          style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(child: _userContainer()),
    );
  }

  // Main Container
  Widget _userContainer() {
    return Container(
      width: 550,
      padding: const EdgeInsets.all(25),
      margin: const EdgeInsets.all(15),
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
                'Edit User Details',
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

              const SizedBox(height: 20),

              _updateButton(),
            ],
          ),
        ),
      ),
    );
  }

  // User Role Dropdown
  Widget _userRolesDropDown() {
    return DropdownButtonFormField<int>(
      value: selectedUserRoleId,
      decoration: InputDecoration(
        labelText: 'User Role',
        prefixIcon: const Icon(Icons.manage_accounts),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      hint: const Text('Select User Role'),
      items: userRoles.map((role) {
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
          countersFuture = UserDatabase.getCountersWithAssignmentStatus(
            excludeUserId: widget.userId,
          );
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

            // Already assigned to ANOTHER Manager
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
                    selectedBranchManagerIds = [];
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

                // Assigned to ANOTHER Branch Manager
                final bool isAssignedToAnotherBM = counter['Is_Assigned'] == 1;

                return CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    counter['Counter_Name'].toString(),
                    style: TextStyle(
                      color: isAssignedToAnotherBM ? Colors.grey : Colors.black,
                    ),
                  ),
                  value:
                      isAssignedToAnotherBM ||
                      selectedCounterIds.contains(counterId),
                  activeColor: Colors.indigo,
                  onChanged: isAssignedToAnotherBM
                      ? null
                      : (checked) {
                          setState(() {
                            if (checked == true) {
                              if (!selectedCounterIds.contains(counterId)) {
                                selectedCounterIds.add(counterId);
                              }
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
                        selectedCounterIds = [];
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

  // User Name
  Widget _userName() {
    return TextFormField(
      controller: userNameController,
      decoration: InputDecoration(
        labelText: 'User Name',
        hintText: 'Enter User Name',
        prefixIcon: const Icon(Icons.person_outline),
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

  // Email
  Widget _emailId() {
    return TextFormField(
      controller: emailController,
      keyboardType: TextInputType.emailAddress,
      decoration: InputDecoration(
        labelText: 'Email ID',
        hintText: 'Enter Email ID',
        prefixIcon: const Icon(Icons.email_outlined),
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

  // Password - Optional
  Widget _password() {
    return TextFormField(
      controller: passwordController,
      obscureText: !isPasswordVisible,
      decoration: InputDecoration(
        labelText: 'New Password (Optional)',
        hintText: 'Enter new password',
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          icon: Icon(
            isPasswordVisible ? Icons.visibility : Icons.visibility_off,
          ),
          onPressed: () {
            setState(() {
              isPasswordVisible = !isPasswordVisible;
            });
          },
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return null;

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

  // Confirm Password
  Widget _confirmPassword() {
    return TextFormField(
      controller: confirmPasswordController,
      obscureText: !isConfirmPasswordVisible,
      decoration: InputDecoration(
        labelText: 'Confirm New Password',
        hintText: 'Re-enter new password',
        prefixIcon: const Icon(Icons.lock_reset_outlined),
        suffixIcon: IconButton(
          icon: Icon(
            isConfirmPasswordVisible ? Icons.visibility : Icons.visibility_off,
          ),
          onPressed: () {
            setState(() {
              isConfirmPasswordVisible = !isConfirmPasswordVisible;
            });
          },
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
      ),
      validator: (value) {
        if (passwordController.text.isEmpty &&
            (value == null || value.isEmpty)) {
          return null;
        }

        if (passwordController.text.isEmpty) {
          return 'Please enter New Password';
        }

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
      initialCounterId: selectedCounterId,
      excludeUserId: widget.userId,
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

  // Update Button
  Widget _updateButton() {
    return SizedBox(
      width: double.infinity,
      height: 45,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
        ),
        icon: isUpdating
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.update),
        label: Text(
          isUpdating ? 'Updating...' : 'Update User',
          style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        onPressed: isUpdating ? null : _updateUser,
      ),
    );
  }

  // Update User
  Future<void> _updateUser() async {
    if (selectedUserRoleId == null) {
      _showMessage('Please select User Role', Colors.red);
      return;
    }

    // Manager Validation
    if (selectedUserRoleId == 2) {
      if (isLoadingBranchManagers) {
        _showMessage('Please wait, loading Branch Managers', Colors.red);
        return;
      }

      if (branchManagers.isEmpty) {
        _showMessage('Please add Branch Managers first', Colors.red);
        return;
      }

      if (selectedBranchManagerIds.isEmpty) {
        _showMessage('Please select at least one Branch Manager', Colors.red);
        return;
      }
    }

    // Branch Manager Validation
    if (selectedUserRoleId == 3 && selectedCounterIds.isEmpty) {
      _showMessage('Please select at least one Counter', Colors.red);
      return;
    }

    // User Counter Validation
    if (selectedUserRoleId == 4 && selectedCounterId == null) {
      _showMessage('Please select Counter', Colors.red);
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      isUpdating = true;
    });

    try {
      // Manager - Check already assigned Branch Managers
      if (selectedUserRoleId == 2) {
        final assignedBranchManagers =
            await UserDatabase.getAlreadyAssignedBranchManagers(
              selectedBranchManagerIds,
              excludeManagerUserId: widget.userId,
            );

        if (assignedBranchManagers.isNotEmpty) {
          final assignedNames = assignedBranchManagers
              .map((manager) => manager['User_Name'].toString())
              .toSet()
              .join(', ');

          if (!mounted) return;

          setState(() {
            isUpdating = false;
          });

          _showMessage(
            'These Branch Managers are already assigned: $assignedNames',
            Colors.red,
          );
          return;
        }
      }

      // Branch Manager - Check already assigned Counters
      if (selectedUserRoleId == 3) {
        final assignedCounters = await UserDatabase.getAlreadyAssignedCounters(
          selectedCounterIds,
          excludeUserId: widget.userId,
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

          setState(() {
            isUpdating = false;
          });

          _showMessage(
            'Some counters are already assigned:\n$assignedNames',
            Colors.red,
          );
          return;
        }
      }

      final result = await UserDatabase.updateUser(
        userId: widget.userId,
        userName: userNameController.text.trim(),
        email: emailController.text.trim(),

        counterId: selectedUserRoleId == 4 ? selectedCounterId : null,

        selectedCounterIds: selectedUserRoleId == 3 ? selectedCounterIds : [],

        selectedBranchManagerIds: selectedUserRoleId == 2
            ? selectedBranchManagerIds
            : [],

        userTypeId: selectedUserRoleId!,
        isActive: isUserActive ? 1 : 0,

        password: passwordController.text.isEmpty
            ? null
            : passwordController.text,

        confirmPassword: confirmPasswordController.text.isEmpty
            ? null
            : confirmPasswordController.text,
      );

      if (!mounted) return;

      setState(() {
        isUpdating = false;
      });

      if (result > 0) {
        _showMessage('User updated successfully', Colors.green);

        Navigator.pop(context, true);
      } else {
        _showMessage('Unable to update user', Colors.red);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isUpdating = false;
      });

      _showMessage('Unable to update user: $e', Colors.red);
    }
  }

  // SnackBar
  void _showMessage(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }
}
