import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/SignUp/AddCounter.dart';
import 'package:billbuddy/UserManagement/User_Database.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class EditUser extends StatefulWidget {
  final int userId;

  const EditUser({super.key, required this.userId});

  @override
  State<EditUser> createState() => _EditUserState();
}

class _EditUserState extends State<EditUser> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController userNameController = TextEditingController();

  final TextEditingController emailController = TextEditingController();

  final TextEditingController passwordController = TextEditingController();

  final TextEditingController confirmPasswordController =
      TextEditingController();

  List<Map<String, dynamic>> userRoles = [];
  List<Map<String, dynamic>> counters = [];

  int? selectedUserRoleId;
  int? selectedCounterId;

  bool isUserActive = true;
  bool isLoading = true;
  bool isSaving = false;

  bool isPasswordVisible = false;
  bool isConfirmPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    loadUserDetails();
  }

  @override
  void dispose() {
    userNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  // Load Existing User Details
  Future<void> loadUserDetails() async {
    try {
      final user = await UserDatabase.getUserById(widget.userId);

      final roles = await DatabaseTable.instance.getUserRoles();

      // Load Active Counters Only
      final counterList = await UserDatabase.getActiveCounters();

      if (!mounted) return;

      if (user == null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('User not found')));

        Navigator.pop(context);
        return;
      }

      setState(() {
        userRoles = roles;
        counters = counterList;

        userNameController.text = user['User_Name']?.toString() ?? '';

        emailController.text = user['Email_Id']?.toString() ?? '';

        selectedUserRoleId = user['User_TypeId'] as int?;
        selectedCounterId = user['Counter_Id'] as int?;

        // final existingCounterId = user['Counter_Id'] as int?;

        // // Select counter only if it is currently active
        // if (counters.any(
        //   (counter) => counter['Counter_Id'] == existingCounterId,
        // )) {
        //   selectedCounterId = existingCounterId;
        // } else {
        //   selectedCounterId = null;
        // }

        isUserActive = user['Is_Active'] == 1;
        // Load Existing Password
        passwordController.text = user['PassWord']?.toString() ?? '';

        confirmPasswordController.text =
            user['Confirm_Password']?.toString() ?? '';

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to load user: $e')));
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

      body: Center(
        child: isLoading ? const CircularProgressIndicator() : _userContainer(),
      ),
    );
  }

  // User Container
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
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,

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

              const SizedBox(height: 20),

              _userCounter(),

              const SizedBox(height: 15),

              _userStatus(),

              const SizedBox(height: 20),

              _saveButton(),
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

      items: userRoles.map((role) {
        return DropdownMenuItem<int>(
          value: role['User_TypeId'] as int,
          child: Text(role['User_TypeName'].toString()),
        );
      }).toList(),

      onChanged: (value) {
        setState(() {
          selectedUserRoleId = value;
        });
      },

      validator: (value) {
        if (value == null) {
          return 'Please select User Role';
        }
        return null;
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

  // Email ID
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

  // New Password
  Widget _password() {
    return TextFormField(
      controller: passwordController,
      obscureText: !isPasswordVisible,

      decoration: InputDecoration(
        labelText: 'New Password',
        hintText: 'Enter New Password',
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
        if (value == null || value.isEmpty) {
          return null;
        }

        if (value.length < 8) {
          return 'Password must be at least 8 characters';
        }

        if (!RegExp(r'[A-Z]').hasMatch(value)) {
          return 'At least one Uppercase letter required';
        }

        if (!RegExp(r'[a-z]').hasMatch(value)) {
          return 'At least one Lowercase letter required';
        }

        if (!RegExp(r'[^A-Za-z0-9]').hasMatch(value)) {
          return 'At least one Special Character required';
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
        labelText: 'Confirm Password',
        hintText: 'Re-enter New Password',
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
        final password = passwordController.text;
        final confirmPassword = value ?? '';

        if (password.isEmpty && confirmPassword.isEmpty) {
          return null;
        }

        if (confirmPassword.isEmpty) {
          return 'Please confirm Password';
        }

        if (password != confirmPassword) {
          return 'Password does not match';
        }

        return null;
      },
    );
  }

  // Active Counters Dropdown
 // Counter Dropdown with Add Counter
Widget _userCounter() {
  return CounterPage(
    initialCounterId: selectedCounterId,
    excludeUserId: widget.userId,

    onCounterChanged: (counterId) {
      selectedCounterId = counterId;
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

  // Save Changes Button
  Widget _saveButton() {
    return SizedBox(
      width: double.infinity,
      height: 45,

      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
        ),

        icon: isSaving
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.save),

        label: Text(
          isSaving ? 'Saving...' : 'Save Changes',
          style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
        ),

        onPressed: isSaving ? null : updateUserDetails,
      ),
    );
  }

  // Update User Details
  Future<void> updateUserDetails() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (selectedCounterId == null || selectedUserRoleId == null) {
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final password = passwordController.text;

      final result = await UserDatabase.updateUser(
        userId: widget.userId,
        userName: userNameController.text.trim(),
        email: emailController.text.trim(),
        counterId: selectedCounterId!,
        userTypeId: selectedUserRoleId!,
        isActive: isUserActive ? 1 : 0,

        password: password.isEmpty ? null : password,

        confirmPassword: password.isEmpty
            ? null
            : confirmPasswordController.text,
      );

      if (!mounted) return;

      if (result > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User updated successfully'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );

        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No changes were updated'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update user: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }
}
