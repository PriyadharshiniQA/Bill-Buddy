import 'package:billbuddy/CheckUsers/UserModePage.dart';
import 'package:billbuddy/DatabaseTable/database_table.dart';
import 'package:billbuddy/Navigation/main_navigation.dart';
import 'package:billbuddy/SignUp/sign_up.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Controllers
  final TextEditingController usernameController = TextEditingController();

  final TextEditingController passwordController = TextEditingController();

  // Focus Nodes
  final FocusNode usernameFocusNode = FocusNode();
  final FocusNode passwordFocusNode = FocusNode();
  final FocusNode loginButtonFocusNode = FocusNode();
  final FocusNode passwordVisibilityFocusNode = FocusNode(skipTraversal: true);

  bool isPasswordVisible = false;
  String userMode = '';
  bool hasAdminAccount = false;
  bool isCheckingAccount = true;

  @override
  void initState() {
    super.initState();
    loadUserMode();
    checkAdminAccount();
  }

  Future<void> checkAdminAccount() async {
    final db = await DatabaseTable.instance.database;

    final result = await db.rawQuery('''
    SELECT COUNT(*) AS TotalUsers
    FROM Users
    WHERE User_TypeId = 1
    AND Is_Active = 1
    ''');

    if (!mounted) return;

    setState(() {
      hasAdminAccount = (result.first['TotalUsers'] as int) > 0;
      isCheckingAccount = false;
    });
  }

  Future<void> loadUserMode() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      userMode = prefs.getString('user_mode') ?? '';
    });
  }

  // Login Validation using SQLite

  Future<void> signIn() async {
    try {
      // 1. Get Database
      final db = await DatabaseTable.instance.database;

      // 2. Check whether Users table is empty
      final userCount = await db.rawQuery(
        'SELECT COUNT(*) AS TotalUsers FROM Users',
      );

      final int totalUsers = userCount.first['TotalUsers'] as int;

      // 3. If database has no users
      if (totalUsers == 0) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No users registered. Please Sign Up first.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // 4. Get entered values
      String username = usernameController.text.trim();
      String password = passwordController.text;

      // 5. Check empty fields
      if (username.isEmpty || password.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter Username and Password'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // 6. Fetch user from SQLite
      final userData = await db.query(
        'Users',
        where: 'User_Name = ? AND Is_Active = ?',
        whereArgs: [username, 1],
        limit: 1,
      );

      // 7. Check user and password
      if (userData.isNotEmpty) {
        String storedPassword = userData.first['PassWord'].toString();

        if (password == storedPassword) {
          // Get logged-in User ID
          final int userId = userData.first['User_Id'] as int;

          // Get assigned Counter Name
          final String? counterName = await DatabaseTable.instance
              .getUserCounterName(userId);

          if (!mounted) return;

          // Navigate to Main Navigation
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (context) => MainNavigationPage(
                counterName: counterName ?? 'No Counter',
                userId: userId,
                isSingleUser: userMode == 'Single User',
              ),
            ),
            (route) => false,
          );
        } else {
          showLoginError('Invalid Username or Password');
        }
      } else {
        showLoginError('Invalid Username or Password');
      }
    } catch (e) {
      if (!mounted) return;
      showLoginError('Login Error: $e');
    }
  }

  // Common Login Error Message
  void showLoginError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();

    usernameFocusNode.dispose();
    passwordFocusNode.dispose();
    loginButtonFocusNode.dispose();

    passwordVisibilityFocusNode.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      body: Stack(
        children: [
          // // Back Button - Top Left
          // Positioned(
          //   top: 15,
          //   left: 15,
          //   child: IconButton(
          //     onPressed: () {
          //       Navigator.pushAndRemoveUntil(
          //         context,
          //         MaterialPageRoute(builder: (context) => const UserMode()),
          //         (route) => false,
          //       );
          //     },
          //     icon: const Icon(
          //       Icons.arrow_back,
          //       color: Colors.indigo,
          //       size: 28,
          //     ),
          //   ),
          // ),

          //  Login UI
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(25),

              child: FocusTraversalGroup(
                policy: OrderedTraversalPolicy(),

                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Login Icon
                    const CircleAvatar(
                      radius: 45,
                      backgroundColor: Colors.indigo,
                      child: Icon(Icons.person, size: 50, color: Colors.white),
                    ),

                    const SizedBox(height: 25),

                    // Title
                    const Text(
                      'Welcome Back!',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Please sign in to continue',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),

                    const SizedBox(height: 35),

                    // Username Field
                    FocusTraversalOrder(
                      order: const NumericFocusOrder(1),

                      child: TextField(
                        controller: usernameController,
                        focusNode: usernameFocusNode,

                        textInputAction: TextInputAction.next,

                        onSubmitted: (value) {
                          passwordFocusNode.requestFocus();
                        },

                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixIcon: Icon(Icons.person_outline),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Password Field
                    FocusTraversalOrder(
                      order: const NumericFocusOrder(2),

                      child: TextField(
                        controller: passwordController,
                        focusNode: passwordFocusNode,

                        obscureText: !isPasswordVisible,

                        textInputAction: TextInputAction.done,

                        onSubmitted: (value) {
                          signIn();
                        },

                        decoration: InputDecoration(
                          labelText: 'Password',

                          prefixIcon: const Icon(Icons.lock_outline),

                          suffixIcon: IconButton(
                            focusNode: passwordVisibilityFocusNode,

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

                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Login Button
                    FocusTraversalOrder(
                      order: const NumericFocusOrder(3),

                      child: SizedBox(
                        width: double.infinity,
                        height: 50,

                        child: AnimatedBuilder(
                          animation: loginButtonFocusNode,

                          builder: (context, child) {
                            final isFocused = loginButtonFocusNode.hasFocus;

                            return ElevatedButton(
                              focusNode: loginButtonFocusNode,

                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.indigo,
                                foregroundColor: Colors.white,

                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),

                                  side: isFocused
                                      ? const BorderSide(
                                          color: Colors.black,
                                          width: 2,
                                        )
                                      : BorderSide.none,
                                ),
                              ),

                              onPressed: signIn,

                              child: const Text(
                                'Sign In',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Sign Up Navigation
                    if (userMode == 'Single User' &&
                        !isCheckingAccount &&
                        !hasAdminAccount) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            "Don't have an account?",
                            style: TextStyle(fontSize: 14, color: Colors.grey),
                          ),

                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const SignUpPage(),
                                ),
                              );
                            },
                            child: const Text(
                              'Sign Up',
                              style: TextStyle(
                                color: Colors.indigo,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
