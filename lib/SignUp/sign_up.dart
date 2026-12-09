import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/SignUp/AddCounter.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:billbuddy/Login/login.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final formKey = GlobalKey<FormState>();

  // Text Controllers
  final userNameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  // Focus Nodes
  final userNameFocus = FocusNode();
  final emailFocus = FocusNode();
  final passwordFocus = FocusNode();
  final confirmPasswordFocus = FocusNode();

  // Password visibility
  bool isPasswordVisible = false;
  bool isConfirmPasswordVisible = false;

  bool isLoading = false;

  // //Counter List shown in dropdown
  // List<Map<String, dynamic>> counterList = [];

  // int? selectedCounterId;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    userNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();

    userNameFocus.dispose();
    emailFocus.dispose();
    passwordFocus.dispose();
    confirmPasswordFocus.dispose();

    super.dispose();
  }

  // SnackBar Message
  void showMessage(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Username Validation
  String? validateUserName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter username';
    }

    if (value.trim().length < 3) {
      return 'Username must contain at least 3 characters';
    }

    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value.trim())) {
      return 'Only letters, numbers and underscore allowed';
    }

    return null;
  }

  // Email Validation
  String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter email address';
    }

    if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }

    return null;
  }

  // Password Validation
  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter password';
    }

    if (value.length < 8) {
      return 'Password must contain at least 8 characters';
    }

    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Password must contain one uppercase letter';
    }

    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'Password must contain one lowercase letter';
    }

    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Password must contain one number';
    }

    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=/\\]').hasMatch(value)) {
      return 'Password must contain one special character';
    }

    return null;
  }

  // Confirm Password Validation
  String? validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != passwordController.text) {
      return 'Passwords do not match';
    }

    return null;
  }
  //Warning if go back the sign up page

  Future<void> showExitWarning() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Warning!'),
          content: const Text(
            'Are you sure you want to leave the Sign Up page? '
            'Your Admin registration is not completed.',
          ),
          icon: Icon(Icons.warning, size: 35),
          iconColor: Colors.red,

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );

    if (shouldExit == true && mounted) {
      Navigator.pop(context);
    }
  }

  // Sign Up Function
  Future<void> signUp() async {
    // if (selectedCounterId == null) {
    //   showMessage('Please select a Counter', Colors.red);
    //   return;
    // }
    if (!formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final db = await DatabaseTable.instance.database;

      final userName = userNameController.text.trim();
      final email = emailController.text.trim();
      final password = passwordController.text;

      // Check duplicate username or email
      final existingUser = await db.rawQuery(
        '''
        SELECT * FROM Users
        WHERE LOWER(User_Name) = LOWER(?)
        OR LOWER(Email_Id) = LOWER(?)
        LIMIT 1
        ''',
        [userName, email],
      );

      if (existingUser.isNotEmpty) {
        final existingName = existingUser.first['User_Name']
            .toString()
            .toLowerCase();
        final existingEmail = existingUser.first['Email_Id']
            .toString()
            .toLowerCase();

        if (existingName == userName.toLowerCase()) {
          showMessage('Username already exists', Colors.red);
        } else if (existingEmail == email.toLowerCase()) {
          showMessage('Email already exists', Colors.red);
        }

        return;
      }

      //First Sign up as Admin to insert in db

      final isFirstUser = await db.transaction<bool>((txn) async {
        //Check existing User count
        final result = await txn.rawQuery(
          'select count(*) as UserCount from users',
        );
        final userCount = result.first['UserCount'] as int;
        //first sign up only
        if (userCount > 0) {
          return false;
        }
        //Get admin Id
        final role = await txn.query(
          'User_Type',
          columns: ['User_TypeId'],
          where: 'User_TypeName =?',
          whereArgs: ['Admin'],
        );
        if (role.isEmpty) {
          throw Exception('Admin User Type Not found');
        }
        final adminId = role.first['User_TypeId'] as int;
        // Insert User
        await txn.insert('Users', {
          'User_Name': userName,
          'Email_Id': email,
          'PassWord': password,
          'Confirm_Password': password,
          'Counter_Id': null,
          'User_TypeId': adminId,
          'Is_Active': 1,
        });

        return true;
      });

      if (!isFirstUser) {
        showMessage('Admin already exists. Please contact Admin.', Colors.red);
        return;
      }

      if (!mounted) return;

      showMessage('Registration successful', Colors.green);

      // Navigate to Login Page
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
    } catch (e) {
      if (mounted) {
        showMessage('Registration failed: $e', Colors.red);
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // Common TextField Decoration
  InputDecoration inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: Colors.indigo),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.grey.shade100,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.indigo, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.red),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,

      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        showExitWarning();
      },

      child: Scaffold(
        backgroundColor: const Color.fromARGB(255, 234, 234, 234),

        appBar: AppBar(
          title: Text(
            'Bill Buddy',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              fontSize: 20,
            ),
          ),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          centerTitle: false,
        ),

        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: Container(
              width: 450,
              padding: const EdgeInsets.all(25),

              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),

              child: Form(
                key: formKey,

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.person_add_alt_1,
                      size: 55,
                      color: Colors.indigo,
                    ),

                    const SizedBox(height: 10),

                    Text(
                      'Sign Up',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      'Create your BillBuddy account',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 25),

                    // Username
                    TextFormField(
                      controller: userNameController,
                      focusNode: userNameFocus,
                      textInputAction: TextInputAction.next,
                      decoration: inputDecoration(
                        hint: 'Username',
                        icon: Icons.person,
                      ),
                      validator: validateUserName,
                      onFieldSubmitted: (_) {
                        FocusScope.of(context).requestFocus(emailFocus);
                      },
                    ),

                    const SizedBox(height: 18),

                    //User Type
                    TextFormField(
                      initialValue: 'Admin',
                      enabled: false,
                      decoration: inputDecoration(
                        hint: 'User Type',
                        icon: Icons.admin_panel_settings,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Email
                    TextFormField(
                      controller: emailController,
                      focusNode: emailFocus,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: inputDecoration(
                        hint: 'Email Address',
                        icon: Icons.email,
                      ),
                      validator: validateEmail,
                      onFieldSubmitted: (_) {
                        FocusScope.of(context).requestFocus(passwordFocus);
                      },
                    ),

                    const SizedBox(height: 18),

                    // Password
                    TextFormField(
                      controller: passwordController,
                      focusNode: passwordFocus,
                      obscureText: !isPasswordVisible,
                      textInputAction: TextInputAction.next,
                      decoration: inputDecoration(
                        hint: 'Password',
                        icon: Icons.lock,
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
                      ),
                      validator: validatePassword,
                      onFieldSubmitted: (_) {
                        FocusScope.of(context)
                            .requestFocus(confirmPasswordFocus);
                      },
                    ),

                    const SizedBox(height: 18),

                    // Confirm Password
                    TextFormField(
                      controller: confirmPasswordController,
                      focusNode: confirmPasswordFocus,
                      obscureText: !isConfirmPasswordVisible,
                      textInputAction: TextInputAction.done,
                      decoration: inputDecoration(
                        hint: 'Confirm Password',
                        icon: Icons.lock_outline,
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
                      ),
                      validator: validateConfirmPassword,
                      onFieldSubmitted: (_) {
                        signUp();
                      },
                    ),

                    const SizedBox(height: 25),
                    // CounterPage(
                    //   onCounterChanged: (counterId) {
                    //     if (!mounted) return;

                    //     setState(() {
                    //       selectedCounterId = counterId;
                    //     });
                    //   },
                    // ),
                    // const SizedBox(height: 18),

                    // Sign Up Button
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : signUp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                'Sign Up',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Login Navigation
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already have an account?',
                          style: GoogleFonts.poppins(fontSize: 12),
                        ),

                        TextButton(
                          onPressed: () {
                            showExitWarning();
                            // Navigator.pushReplacement(
                            //   context,
                            //   MaterialPageRoute(
                            //     builder: (context) => const LoginPage(),
                            //   ),
                            // );
                          },
                          child: Text(
                            'Login',
                            style: GoogleFonts.poppins(
                              color: Colors.indigo,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
