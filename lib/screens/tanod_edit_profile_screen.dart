import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petconnect/services/auth_service.dart';

class TanodEditProfileScreen extends StatefulWidget {
  final String tanodId;
  const TanodEditProfileScreen({super.key, required this.tanodId});

  @override
  State<TanodEditProfileScreen> createState() => _TanodEditProfileScreenState();
}

class _TanodEditProfileScreenState extends State<TanodEditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _isLoadingProfile = true;
  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;
  Map<String, dynamic>? _tanodData;

  @override
  void initState() {
    super.initState();
    _loadTanodProfile();
  }

  // Loads the current Tanod profile data from Firestore
  Future<void> _loadTanodProfile() async {
    try {
      final accounts = FirebaseFirestore.instance.collection('tanod account');

      // Try by document ID first
      DocumentSnapshot<Map<String, dynamic>> docById =
          await accounts.doc(widget.tanodId).get();

      if (docById.exists) {
        _tanodData = docById.data();
      } else {
        // Fallback to querying by field 'tanodId'
        final querySnapshot = await accounts
            .where('tanodId', isEqualTo: widget.tanodId)
            .limit(1)
            .get();
        if (querySnapshot.docs.isNotEmpty) {
          _tanodData = querySnapshot.docs.first.data();
        }
      }

      if (_tanodData != null) {
        setState(() {
          _fullNameController.text = _tanodData!['fullName'] ?? '';
          _phoneController.text = _tanodData!['phone'] ?? '';
          _addressController.text = _tanodData!['address'] ?? '';
          _isLoadingProfile = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Tanod profile not found';
          _isLoadingProfile = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading profile: ${e.toString()}';
        _isLoadingProfile = false;
      });
    }
  }

  // Updates the Tanod profile in Firestore
  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final accounts = FirebaseFirestore.instance.collection('tanod account');
      Map<String, dynamic> updateData = {
        'fullName': _fullNameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // If password is being changed
      if (_newPasswordController.text.isNotEmpty) {
        // Verify current password
        if (_tanodData != null) {
          final currentPassword = _tanodData!['password'] as String?;
          if (!AuthService.verifyPassword(
              _currentPasswordController.text, currentPassword)) {
            setState(() {
              _errorMessage = 'Current password is incorrect';
              _isLoading = false;
            });
            return;
          }
        }

        // Hash the new password
        updateData['password'] =
            AuthService.hashPassword(_newPasswordController.text);

        // Update remembered password if it exists
        final prefs = await SharedPreferences.getInstance();
        final rememberedTanodId = prefs.getString('remembered_tanod_id');
        if (rememberedTanodId == widget.tanodId) {
          await prefs.setString(
              'remembered_tanod_password', _newPasswordController.text);
        }
      }

      // Update in Firestore
      DocumentSnapshot<Map<String, dynamic>> docById =
          await accounts.doc(widget.tanodId).get();

      if (docById.exists) {
        await accounts.doc(widget.tanodId).update(updateData);
      } else {
        // Update by querying tanodId field
        final querySnapshot = await accounts
            .where('tanodId', isEqualTo: widget.tanodId)
            .limit(1)
            .get();
        if (querySnapshot.docs.isNotEmpty) {
          await querySnapshot.docs.first.reference.update(updateData);
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully!'),
            backgroundColor: Color.fromARGB(255, 3, 96, 40),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error updating profile: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Edit Profile',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color.fromARGB(255, 3, 96, 40),
        foregroundColor: Colors.white,
      ),
      body: _isLoadingProfile
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: Color.fromARGB(255, 3, 96, 40),
                  ),
                  SizedBox(height: 16),
                  Text('Loading profile...'),
                ],
              ),
            )
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile Header
                    Center(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: const Color.fromARGB(255, 3, 96, 40),
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: const Icon(
                              Icons.person,
                              size: 60,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Tanod ID: ${widget.tanodId}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color.fromARGB(255, 3, 96, 40),
                            ),
                          ),
                        ],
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Profile Information Section
                          const Text(
                            'Profile Information',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color.fromARGB(255, 3, 96, 40),
                            ),
                          ),
                          const SizedBox(height: 16),

                          TextFormField(
                            controller: _fullNameController,
                            decoration: _buildInputDecoration(
                                'Full Name', Icons.person_outline),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter your full name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          TextFormField(
                            controller: _phoneController,
                            decoration: _buildInputDecoration(
                                'Phone Number', Icons.phone_outlined),
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 16),

                          TextFormField(
                            controller: _addressController,
                            decoration: _buildInputDecoration(
                                'Address', Icons.location_on_outlined),
                            maxLines: 2,
                          ),
                          const SizedBox(height: 32),

                          // Change Password Section
                          const Text(
                            'Change Password (Optional)',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color.fromARGB(255, 3, 96, 40),
                            ),
                          ),
                          const SizedBox(height: 16),

                          TextFormField(
                            controller: _currentPasswordController,
                            obscureText: _obscureCurrentPassword,
                            decoration: _buildPasswordDecoration(
                              'Current Password',
                              _obscureCurrentPassword,
                              () => setState(() => _obscureCurrentPassword =
                                  !_obscureCurrentPassword),
                            ),
                            validator: (value) {
                              if (_newPasswordController.text.isNotEmpty &&
                                  (value == null || value.isEmpty)) {
                                return 'Please enter your current password';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          TextFormField(
                            controller: _newPasswordController,
                            obscureText: _obscureNewPassword,
                            decoration: _buildPasswordDecoration(
                              'New Password',
                              _obscureNewPassword,
                              () => setState(() =>
                                  _obscureNewPassword = !_obscureNewPassword),
                            ),
                            validator: (value) {
                              if (value != null &&
                                  value.isNotEmpty &&
                                  value.length < 6) {
                                return 'Password must be at least 6 characters';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirmPassword,
                            decoration: _buildPasswordDecoration(
                              'Confirm New Password',
                              _obscureConfirmPassword,
                              () => setState(() => _obscureConfirmPassword =
                                  !_obscureConfirmPassword),
                            ),
                            validator: (value) {
                              if (_newPasswordController.text.isNotEmpty &&
                                  value != _newPasswordController.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 32),

                          // Update Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _updateProfile,
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    const Color.fromARGB(255, 3, 96, 40),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isLoading
                                  ? const CircularProgressIndicator(
                                      color: Colors.white)
                                  : const Text(
                                      'Update Profile',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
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

  InputDecoration _buildInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color.fromARGB(255, 3, 96, 40)),
      filled: true,
      fillColor: Colors.grey[100],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black, width: 1.0),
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
    );
  }

  InputDecoration _buildPasswordDecoration(
      String label, bool obscure, VoidCallback toggle) {
    return InputDecoration(
      labelText: label,
      prefixIcon:
          const Icon(Icons.lock_outline, color: Color.fromARGB(255, 3, 96, 40)),
      suffixIcon: IconButton(
        icon: Icon(
          obscure ? Icons.visibility : Icons.visibility_off,
          color: const Color.fromARGB(255, 3, 96, 40),
        ),
        onPressed: toggle,
      ),
      filled: true,
      fillColor: Colors.grey[100],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black, width: 1.0),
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
    );
  }
}
