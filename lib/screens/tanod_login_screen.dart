import 'package:flutter/material.dart';
// Removed: import 'package:petconnect/screens/home_screen.dart';
import 'package:petconnect/screens/tanod_home_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:petconnect/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TanodLoginScreen extends StatefulWidget {
  const TanodLoginScreen({super.key});

  @override
  State<TanodLoginScreen> createState() => _TanodLoginScreenState();
}

class _TanodLoginScreenState extends State<TanodLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tanodIdController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscureText = true;
  bool _isLoading = false;
  bool _rememberPassword = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadRememberedCredentials();
  }

  // Loads saved Tanod credentials when "Remember password" was previously selected
  Future<void> _loadRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberedTanodId = prefs.getString('remembered_tanod_id');
    final rememberedPassword = prefs.getString('remembered_tanod_password');

    if (rememberedTanodId != null && rememberedPassword != null) {
      setState(() {
        _tanodIdController.text = rememberedTanodId;
        _passwordController.text = rememberedPassword;
        _rememberPassword = true;
      });
    }
  }

  // Saves or clears Tanod credentials based on the "Remember password" checkbox
  Future<void> _saveRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    if (_rememberPassword) {
      await prefs.setString(
          'remembered_tanod_id', _tanodIdController.text.trim());
      await prefs.setString(
          'remembered_tanod_password', _passwordController.text);
    } else {
      await prefs.remove('remembered_tanod_id');
      await prefs.remove('remembered_tanod_password');
    }
  }

  // Handles the Tanod login flow: validates form, shows loading, and navigates to TanodHomeScreen
  Future<void> _loginAsTanod() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      try {
        // Show paws loading indicator
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
              decoration: BoxDecoration(
                color: const Color.fromARGB(
                    100, 1, 50, 20), // more transparent dark teal green
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SpinningPaw(),
                  SizedBox(height: 20),
                ],
              ),
            ),
          ),
        );
        // Ensure authenticated (anonymous ok)
        final auth = FirebaseAuth.instance;
        if (auth.currentUser == null) {
          await auth.signInAnonymously();
        }

        // Query Firestore for a tanod account with matching Tanod ID
        final tanodId = _tanodIdController.text.trim();
        final password = _passwordController.text;
        final accounts = FirebaseFirestore.instance.collection('tanod account');

        // Try by document ID first
        DocumentSnapshot<Map<String, dynamic>> docById =
            await accounts.doc(tanodId).get();
        Map<String, dynamic>? data;
        if (docById.exists) {
          data = docById.data();
          debugPrint('Tanod login: found by docId');
        } else {
          // Fallback to querying by field 'tanodId'
          final querySnapshot = await accounts
              .where('tanodId', isEqualTo: tanodId)
              .limit(1)
              .get();
          if (querySnapshot.docs.isNotEmpty) {
            data = querySnapshot.docs.first.data();
            debugPrint('Tanod login: found by tanodId field');
          }
        }

        if (data == null) {
          if (mounted) {
            Navigator.pop(context);
          }
          setState(() {
            _errorMessage = 'Tanod ID is incorrect.';
          });
        } else {
          final storedPassword = data['password'] as String?;
          // Use secure password verification (supports both hashed and legacy plain text)
          if (!AuthService.verifyPassword(password, storedPassword)) {
            if (mounted) {
              Navigator.pop(context);
            }
            setState(() {
              _errorMessage = 'Password is incorrect.';
            });
          } else {
            // Save credentials if remember password is checked
            await _saveRememberedCredentials();

            if (mounted) {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => TanodHomeScreen(
                    tanodId: tanodId,
                  ),
                ),
              );
            }
          }
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context); // Close loading dialog
        }
        debugPrint('Tanod Login Error: $e');
        debugPrint('Error type: ${e.runtimeType}');
        debugPrint('Stack trace: ${StackTrace.current}');
        setState(() {
          _errorMessage = 'Error logging in as Tanod. Please try again.';
        });
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  // Builds the Tanod Login UI with inputs and login button
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Color.fromARGB(255, 3, 96, 40),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(255, 3, 96, 40),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.security,
                    size: 80,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 40),
              const Text(
                'Tanod Login',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color.fromARGB(255, 3, 96, 40),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please enter your Tanod credentials to continue.',
                style: TextStyle(
                  fontSize: 16,
                  color: Color.fromARGB(255, 0, 0, 0),
                ),
              ),
              const SizedBox(height: 32),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 14,
                    ),
                  ),
                ),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _tanodIdController,
                      decoration: InputDecoration(
                        labelText: 'Tanod ID',
                        floatingLabelBehavior: FloatingLabelBehavior.auto,
                        labelStyle: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                        prefixIcon: const Icon(
                          Icons.badge_outlined,
                          color: Color.fromARGB(255, 3, 96, 40),
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Colors.black,
                            width: 1.0,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color.fromARGB(255, 3, 96, 40),
                            width: 1.5,
                          ),
                        ),
                        floatingLabelStyle: const TextStyle(
                          color: Color.fromARGB(255, 3, 96, 40),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                      ),
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your Tanod ID';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscureText,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        floatingLabelBehavior: FloatingLabelBehavior.auto,
                        labelStyle: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                        prefixIcon: const Icon(
                          Icons.lock_outline,
                          color: Color.fromARGB(255, 3, 96, 40),
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureText
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: const Color.fromARGB(255, 3, 96, 40),
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureText = !_obscureText;
                            });
                          },
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Colors.black,
                            width: 1.0,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color.fromARGB(255, 3, 96, 40),
                            width: 1.5,
                          ),
                        ),
                        floatingLabelStyle: const TextStyle(
                          color: Color.fromARGB(255, 3, 96, 40),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                      ),
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your password';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Checkbox(
                          value: _rememberPassword,
                          onChanged: (value) {
                            setState(() {
                              _rememberPassword = value ?? false;
                            });
                          },
                          activeColor: const Color.fromARGB(255, 3, 96, 40),
                        ),
                        const Text(
                          'Remember password',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _loginAsTanod,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(255, 3, 96, 40),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : const Text(
                                'Login as Tanod',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Need help? Contact your administrator",
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  // Disposes controllers to free resources when the widget is removed
  void dispose() {
    _tanodIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}

class SpinningPaw extends StatefulWidget {
  const SpinningPaw({super.key});
  @override
  State<SpinningPaw> createState() => _SpinningPawState();
}

class _SpinningPawState extends State<SpinningPaw>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  // Initializes and starts a repeating rotation animation
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  @override
  // Disposes the animation controller to prevent memory leaks
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  // Renders the rotating paw icon used as a loading indicator
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: const Icon(Icons.pets,
          size: 60, color: Color.fromARGB(255, 1, 50, 20)),
    );
  }
}
