import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/SignUp/AddCounter.dart';
import 'package:billbuddy/UserManagement/User_Database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_launcher_icons/xml_templates.dart';
import 'package:google_fonts/google_fonts.dart';

class Adduser extends StatefulWidget {
  const Adduser({super.key});

  @override
  State<Adduser> createState() => _AdduserState();
}

class _AdduserState extends State<Adduser> {
  final _formKey = GlobalKey<FormState>();
  List<Map<String, dynamic>> userRoles = [];
  int? selectedUserRoleId;
  int? selectedCounterId;
  bool isUserActive = true;

  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();
  final TextEditingController userNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();

  @override
  void dispose() {
    passwordController.dispose();
    confirmPasswordController.dispose();
    userNameController.dispose();
    emailController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    loadUserRoles();
  }
  //To fetch the Userroles from the database

  Future<void> loadUserRoles() async {
    final roles = await DatabaseTable.instance.getUserRoles();

    if (!mounted) return;

    setState(() {
      userRoles = roles;
    });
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

  // Container Widget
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

              const SizedBox(height: 20),
              _userCounter(),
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
  //User Role field in Drop Down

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
        setState(() {
          selectedUserRoleId = value;
        });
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

  //Counter drop down field
  Widget _userCounter() {
    return CounterPage(
      onCounterChanged: (CounterId) {
        setState(() {
          selectedCounterId = CounterId;
        });
      },
    );
  }

  // User Active / Inactive Toggle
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

  // Add Button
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

          if (selectedCounterId == null) {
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
            final result = await UserDatabase.addUser(
              userName: userNameController.text.trim(),
              email: emailController.text.trim(),
              password: passwordController.text,
              confirmPassword: confirmPasswordController.text,
              counterId: selectedCounterId!,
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
              // Go back to User Management page
              Navigator.pop(context);

              _formKey.currentState!.reset();

              userNameController.clear();
              emailController.clear();
              passwordController.clear();
              confirmPasswordController.clear();

              setState(() {
                selectedUserRoleId = null;
                selectedCounterId = null;
                isUserActive = true;
              });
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
