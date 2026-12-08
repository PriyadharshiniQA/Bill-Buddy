
import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/SignUp/AddCounter.dart';
import 'package:billbuddy/UserManagement/User_Database.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Edituser extends StatefulWidget {
  final int userId;

  const Edituser({
    super.key,
    required this.userId,
  });

  @override
  State<Edituser> createState() => _EdituserState();
}

class _EdituserState extends State<Edituser> {
  final _formKey = GlobalKey<FormState>();

  List<Map<String, dynamic>> userRoles = [];

  int? selectedUserRoleId;
  int? selectedCounterId;
  List<int> selectedCounterIds = [];

  bool isUserActive = true;
  bool isLoading = true;
  bool isUpdating = false;

  final TextEditingController userNameController =
      TextEditingController();

  final TextEditingController emailController =
      TextEditingController();

  final TextEditingController passwordController =
      TextEditingController();

  final TextEditingController confirmPasswordController =
      TextEditingController();
      bool isPasswordVisible = false;
bool isConfirmPasswordVisible = false;

  @override
  void initState() {
    super.initState();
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

  // Load existing user and assigned counters
  Future<void> loadExistingUser() async {
    try {
      final roles = await DatabaseTable.instance.getUserRoles();

      final user = await UserDatabase.getUserById(widget.userId);

      if (user == null) {
        throw Exception('User not found');
      }

      // Get assigned counters for this user
      final assignedIds =
          await UserDatabase.getAssignedCounterIds(widget.userId);

      if (!mounted) return;

      setState(() {
        userRoles = roles;

        userNameController.text =
            (user['User_Name'] ?? '').toString();

        emailController.text =
            (user['Email_Id'] ?? '').toString();
            passwordController.text =
    (user['PassWord'] ?? '').toString();

confirmPasswordController.text =
    (user['Confirm_Password'] ?? '').toString();

        selectedUserRoleId =
            user['User_TypeId'] as int?;

        selectedCounterId =
            user['Counter_Id'] as int?;

        selectedCounterIds =
            assignedIds.map((id) => id as int).toList();

        isUserActive = (user['Is_Active'] ?? 1) == 1;

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load user: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),

      appBar: AppBar(
        title: Text(
          'Edit User',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: _userContainer(),
            ),
    );
  }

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
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),

      hint: const Text('Select User Role'),

      items: userRoles.map((role) {
        return DropdownMenuItem<int>(
          value: role['User_TypeId'] as int,
          child: Text(role['User_TypeName'].toString()),
        );
      }).toList(),

      onChanged: (value) {
        setState(() {
          selectedUserRoleId = value;

          // Clear previous role's counter selection
          selectedCounterId = null;
          selectedCounterIds.clear();
        });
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
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
        ),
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
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),

      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter Email ID';
        }

        final emailRegex =
            RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

        if (!emailRegex.hasMatch(value.trim())) {
          return 'Please enter valid Email ID';
        }

        return null;
      },
    );
  }

  // Password - Optional during Edit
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
          isPasswordVisible
              ? Icons.visibility
              : Icons.visibility_off,
        ),
        onPressed: () {
          setState(() {
            isPasswordVisible = !isPasswordVisible;
          });
        },
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
      ),
    ),
    validator: (value) {
      if (value == null || value.isEmpty) return null;

      if (!RegExp(r'[A-Z]').hasMatch(value)) {
        return 'At least one Uppercase letter required';
      }
      if (!RegExp(r'[a-z]').hasMatch(value)) {
        return 'At least one Lowercase letter required';
      }
      if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\;/~`]') 
          .hasMatch(value)) {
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
          isConfirmPasswordVisible
              ? Icons.visibility
              : Icons.visibility_off,
        ),
        onPressed: () {
          setState(() {
            isConfirmPasswordVisible =
                !isConfirmPasswordVisible;
          });
        },
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
      ),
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

  // Branch Manager - Multiple Counters
  Widget _branchManagerCounters() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: UserDatabase.getActiveCounters(),

      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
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
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 8),

              ...counters.map((counter) {
                final int counterId =
                    counter['Counter_Id'] as int;

                final String counterName =
                    counter['Counter_Name'].toString();

                return CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,

                  title: Text(counterName),

                  value: selectedCounterIds.contains(counterId),

                  activeColor: Colors.indigo,

                  onChanged: (checked) {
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
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                    ),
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

  // Active / Inactive
  Widget _userStatus() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),

      child: SwitchListTile(
        title: Text(
          isUserActive ? 'Active User' : 'Inactive User',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),

        subtitle: Text(
          isUserActive
              ? 'User can login to the application'
              : 'User cannot login to the application',
          style: GoogleFonts.poppins(fontSize: 11),
        ),

        secondary: Icon(
          isUserActive
              ? Icons.check_circle
              : Icons.cancel,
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
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),

        onPressed: isUpdating ? null : _updateUser,
      ),
    );
  }

  Future<void> _updateUser() async {
    if (selectedUserRoleId == null) {
      _showMessage('Please select User Role', Colors.red);
      return;
    }

    // Branch Manager validation
    if (selectedUserRoleId == 3 &&
        selectedCounterIds.isEmpty) {
      _showMessage(
        'Please select at least one Counter',
        Colors.red,
      );
      return;
    }

    // User Counter validation
    if (selectedUserRoleId == 4 &&
        selectedCounterId == null) {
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
      // Check if selected counters are already assigned
      if (selectedUserRoleId == 3) {
        final assignedCounters =
            await UserDatabase.getAlreadyAssignedCounters(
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

        counterId: selectedUserRoleId == 4
            ? selectedCounterId
            : null,

        selectedCounterIds: selectedUserRoleId == 3
            ? selectedCounterIds
            : [],

        userTypeId: selectedUserRoleId!,

        isActive: isUserActive ? 1 : 0,

        password: passwordController.text.isEmpty
            ? null
            : passwordController.text,

        confirmPassword:
            confirmPasswordController.text.isEmpty
                ? null
                : confirmPasswordController.text,
      );

      if (!mounted) return;

      setState(() {
        isUpdating = false;
      });

      if (result > 0) {
        _showMessage(
          'User updated successfully',
          Colors.green,
        );

        Navigator.pop(context, true);
      } else {
        _showMessage(
          'Unable to update user',
          Colors.red,
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isUpdating = false;
      });

      _showMessage(
        'Unable to update user: $e',
        Colors.red,
      );
    }
  }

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
