import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petconnect/screens/tanod_edit_profile_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:convert';
import 'dart:io';

class TanodHomeScreen extends StatefulWidget {
  final String tanodId;
  const TanodHomeScreen({super.key, required this.tanodId});

  @override
  State<TanodHomeScreen> createState() => _TanodHomeScreenState();
}

class _TanodHomeScreenState extends State<TanodHomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _detailsController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _profileImageUrl;
  bool _isLoadingProfile = true;

  // Reference to the Firestore collection where Tanod reports are stored
  CollectionReference<Map<String, dynamic>> get _reportsCollection =>
      FirebaseFirestore.instance.collection('tanod_reports');

  @override
  void initState() {
    super.initState();
    _loadTanodProfile();
  }

  // Loads Tanod profile data including profile image
  Future<void> _loadTanodProfile() async {
    try {
      final accounts = FirebaseFirestore.instance.collection('tanod account');

      // Try by document ID first
      DocumentSnapshot<Map<String, dynamic>> docById =
          await accounts.doc(widget.tanodId).get();

      Map<String, dynamic>? data;
      if (docById.exists) {
        data = docById.data();
      } else {
        // Fallback to querying by field 'tanodId'
        final querySnapshot = await accounts
            .where('tanodId', isEqualTo: widget.tanodId)
            .limit(1)
            .get();
        if (querySnapshot.docs.isNotEmpty) {
          data = querySnapshot.docs.first.data();
        }
      }

      if (data != null && mounted) {
        setState(() {
          _profileImageUrl = data!['profileImageUrl'];
          _isLoadingProfile = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
      if (mounted) {
        setState(() {
          _isLoadingProfile = false;
        });
      }
    }
  }

  // Handles profile image selection and upload
  Future<void> _changeProfileImage() async {
    final ImagePicker picker = ImagePicker();

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Take Photo'),
              onTap: () async {
                Navigator.pop(context);
                final XFile? image = await picker.pickImage(
                  source: ImageSource.camera,
                  maxWidth: 800,
                  maxHeight: 800,
                  imageQuality: 80,
                );
                if (image != null) {
                  await _uploadProfileImage(File(image.path));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () async {
                Navigator.pop(context);
                final XFile? image = await picker.pickImage(
                  source: ImageSource.gallery,
                  maxWidth: 800,
                  maxHeight: 800,
                  imageQuality: 80,
                );
                if (image != null) {
                  await _uploadProfileImage(File(image.path));
                }
              },
            ),
            if (_profileImageUrl != null)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Remove Photo',
                    style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(context);
                  await _removeProfileImage();
                },
              ),
          ],
        ),
      ),
    );
  }

  // Uploads profile image to Firebase Storage
  Future<void> _uploadProfileImage(File imageFile) async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Color.fromARGB(255, 3, 96, 40)),
              SizedBox(height: 16),
              Text('Uploading image...'),
            ],
          ),
        ),
      );

      // Upload to Firebase Storage
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('tanod_profiles/${widget.tanodId}');

      await storageRef.putFile(imageFile);
      final imageUrl = await storageRef.getDownloadURL();

      // Update Firestore
      final accounts = FirebaseFirestore.instance.collection('tanod account');

      // Try updating by document ID first
      DocumentSnapshot<Map<String, dynamic>> docById =
          await accounts.doc(widget.tanodId).get();

      if (docById.exists) {
        await accounts
            .doc(widget.tanodId)
            .update({'profileImageUrl': imageUrl});
      } else {
        // Update by querying tanodId field
        final querySnapshot = await accounts
            .where('tanodId', isEqualTo: widget.tanodId)
            .limit(1)
            .get();
        if (querySnapshot.docs.isNotEmpty) {
          await querySnapshot.docs.first.reference
              .update({'profileImageUrl': imageUrl});
        }
      }

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        setState(() {
          _profileImageUrl = imageUrl;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile image updated successfully!'),
            backgroundColor: Color.fromARGB(255, 3, 96, 40),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error uploading image: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Removes profile image
  Future<void> _removeProfileImage() async {
    try {
      // Update Firestore
      final accounts = FirebaseFirestore.instance.collection('tanod account');

      // Try updating by document ID first
      DocumentSnapshot<Map<String, dynamic>> docById =
          await accounts.doc(widget.tanodId).get();

      if (docById.exists) {
        await accounts.doc(widget.tanodId).update({'profileImageUrl': null});
      } else {
        // Update by querying tanodId field
        final querySnapshot = await accounts
            .where('tanodId', isEqualTo: widget.tanodId)
            .limit(1)
            .get();
        if (querySnapshot.docs.isNotEmpty) {
          await querySnapshot.docs.first.reference
              .update({'profileImageUrl': null});
        }
      }

      if (mounted) {
        setState(() {
          _profileImageUrl = null;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile image removed successfully!'),
            backgroundColor: Color.fromARGB(255, 3, 96, 40),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error removing image: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Stream for loading reports with error handling
  Stream<QuerySnapshot<Map<String, dynamic>>> get _reportsStream {
    try {
      return _reportsCollection
          .where('tanodId', isEqualTo: widget.tanodId)
          .snapshots();
    } catch (e) {
      debugPrint('Error creating reports stream: $e');
      // Return empty stream if there's an error
      return const Stream.empty();
    }
  }

  // Processes scanned QR code data and populates form fields
  void _processQRData(String qrData) {
    try {
      // Try to parse as JSON first
      final Map<String, dynamic> data = jsonDecode(qrData);

      setState(() {
        // Auto-populate fields based on JSON structure
        if (data.containsKey('title')) {
          _titleController.text = data['title'].toString();
        }
        if (data.containsKey('details')) {
          _detailsController.text = data['details'].toString();
        }
        if (data.containsKey('location')) {
          _locationController.text = data['location'].toString();
        }

        // If no specific fields found, put all data in details
        if (!data.containsKey('details') && !data.containsKey('title')) {
          _detailsController.text = qrData;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('QR Code data loaded into form!'),
          backgroundColor: Color.fromARGB(255, 3, 96, 40),
        ),
      );
    } catch (e) {
      // If not JSON, treat as plain text and put in details
      setState(() {
        _detailsController.text = qrData;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('QR Code scanned successfully!'),
          backgroundColor: Color.fromARGB(255, 3, 96, 40),
        ),
      );
    }
  }

  // Opens QR scanner and populates form fields with scanned content
  Future<void> _scanQRCode() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => _QRScannerScreen(),
      ),
    );

    if (result != null && mounted) {
      _processQRData(result);
    }
  }

  // Validates the form and submits a report document to Firestore
  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      debugPrint('Submitting report for tanodId: ${widget.tanodId}');
      final docRef = await _reportsCollection.add({
        'tanodId': widget.tanodId,
        'title': _titleController.text.trim(),
        'details': _detailsController.text.trim(),
        'location': _locationController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      debugPrint('Report submitted successfully with ID: ${docRef.id}');

      _titleController.clear();
      _detailsController.clear();
      _locationController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Report submitted successfully!'),
            backgroundColor: Color.fromARGB(255, 3, 96, 40),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error submitting report: $e');
      setState(() {
        _errorMessage = 'Failed to submit report: ${e.toString()}';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  // Handles logout functionality
  Future<void> _logout() async {
    // Show confirmation dialog
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      // Clear remembered credentials
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('remembered_tanod_id');
      await prefs.remove('remembered_tanod_password');

      // Navigate back to login screen
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/');
      }
    }
  }

  // Navigates to edit profile screen
  Future<void> _showEditProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TanodEditProfileScreen(tanodId: widget.tanodId),
      ),
    );
  }

  @override
  // Disposes text controllers to free resources
  void dispose() {
    _titleController.dispose();
    _detailsController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  // Builds the Tanod Home UI: report form and list of submitted reports
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(80),
        child: AppBar(
          automaticallyImplyLeading: false, // Remove back arrow
          backgroundColor: const Color.fromARGB(255, 3, 96, 40),
          elevation: 2,
          flexibleSpace: SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  // PetConnect Logo and Name
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              'assets/images/logo.png',
                              width: 32,
                              height: 32,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                // Fallback to pets icon if logo fails to load
                                return const Icon(
                                  Icons.pets,
                                  color: Color.fromARGB(255, 3, 96, 40),
                                  size: 32,
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'PetConnect',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Tanod Portal',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Profile Section
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      switch (value) {
                        case 'change_photo':
                          _changeProfileImage();
                          break;

                        case 'edit_profile':
                          _showEditProfile();
                          break;
                        case 'logout':
                          _logout();
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'change_photo',
                        child: ListTile(
                          leading: Icon(Icons.photo_camera,
                              color: Color.fromARGB(255, 3, 96, 40)),
                          title: Text('Change Photo'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'edit_profile',
                        child: ListTile(
                          leading: Icon(Icons.person_outline),
                          title: Text('Edit Profile'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'logout',
                        child: ListTile(
                          leading: Icon(Icons.logout, color: Colors.red),
                          title: Text('Logout',
                              style: TextStyle(color: Colors.red)),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Profile Image
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            color: Colors.white.withOpacity(0.1),
                          ),
                          child: _isLoadingProfile
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                )
                              : _profileImageUrl != null
                                  ? ClipOval(
                                      child: Image.network(
                                        _profileImageUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return const Icon(
                                            Icons.person,
                                            color: Colors.white,
                                            size: 24,
                                          );
                                        },
                                      ),
                                    )
                                  : const Icon(
                                      Icons.person,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.tanodId,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome, ${widget.tanodId}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Color.fromARGB(255, 3, 96, 40),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Create Report',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color.fromARGB(255, 3, 96, 40)
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.qr_code_scanner,
                                  size: 16,
                                  color: Color.fromARGB(255, 3, 96, 40),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'QR Scanner',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color.fromARGB(255, 3, 96, 40),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _titleController,
                              decoration: InputDecoration(
                                labelText: 'Title',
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
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Please enter a title';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _detailsController,
                              maxLines: 5,
                              decoration: InputDecoration(
                                labelText: 'Details',
                                alignLabelWithHint: true,
                                filled: true,
                                fillColor: Colors.grey[100],
                                suffixIcon: Padding(
                                  padding: const EdgeInsets.only(
                                      top: 8.0, right: 8.0),
                                  child: IconButton(
                                    onPressed: _scanQRCode,
                                    icon: const Icon(
                                      Icons.qr_code_scanner,
                                      color: Color.fromARGB(255, 3, 96, 40),
                                    ),
                                    tooltip: 'Scan QR Code',
                                  ),
                                ),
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
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Please enter details';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _locationController,
                              decoration: InputDecoration(
                                labelText: 'Location (optional)',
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
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _isSubmitting ? null : _submitReport,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      const Color.fromARGB(255, 3, 96, 40),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: _isSubmitting
                                    ? const SizedBox(
                                        height: 18,
                                        width: 18,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text(
                                        'Submit Report',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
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
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text(
                    'My Reports',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () {
                      // Force refresh by rebuilding the widget
                      setState(() {});
                    },
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh Reports',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _reportsStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            CircularProgressIndicator(
                              color: Color.fromARGB(255, 3, 96, 40),
                            ),
                            SizedBox(height: 8),
                            Text('Loading reports...'),
                          ],
                        ),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    debugPrint('Reports loading error: ${snapshot.error}');
                    return Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          const Text('Failed to load reports'),
                          const SizedBox(height: 8),
                          Text(
                            'Error: ${snapshot.error}',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.red),
                          ),
                        ],
                      ),
                    );
                  }
                  final docs = snapshot.data?.docs ?? [];

                  // Sort documents by createdAt manually to avoid Firestore index requirement
                  docs.sort((a, b) {
                    final aTime = a.data()['createdAt'];
                    final bTime = b.data()['createdAt'];

                    if (aTime == null && bTime == null) return 0;
                    if (aTime == null) return 1;
                    if (bTime == null) return -1;

                    if (aTime is Timestamp && bTime is Timestamp) {
                      return bTime
                          .compareTo(aTime); // Descending order (newest first)
                    }

                    return 0;
                  });

                  if (docs.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text('No reports yet'),
                    );
                  }
                  return ListView.separated(
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final data = docs[index].data();
                      final title = data['title'] as String? ?? 'Untitled';
                      final details = data['details'] as String? ?? '';
                      final location = data['location'] as String?;
                      final ts = data['createdAt'];
                      DateTime? createdAt;
                      if (ts is Timestamp) createdAt = ts.toDate();
                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          title: Text(title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (details.isNotEmpty) Text(details),
                              if (location != null && location.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.location_on,
                                          size: 14, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          location,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (createdAt != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Text(
                                    'Created: ${createdAt.toLocal()}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Separate QR Scanner Screen Widget
class _QRScannerScreen extends StatefulWidget {
  @override
  State<_QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<_QRScannerScreen> {
  bool _isScanned = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        backgroundColor: const Color.fromARGB(255, 3, 96, 40),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('QR Code Scanner Help'),
                  content: const Text(
                      'Point your camera at a QR code to scan it.\n\n'
                      'The scanner can handle:\n'
                      '• Plain text (goes to Details field)\n'
                      '• JSON data (auto-fills Title, Details, Location)\n\n'
                      'Example JSON format:\n'
                      '{"title": "Incident Report", "details": "Description here", "location": "Street Address"}'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.help_outline),
            tooltip: 'Help',
          ),
        ],
      ),
      body: MobileScanner(
        onDetect: (BarcodeCapture capture) {
          if (_isScanned) return; // Prevent multiple scans

          final List<Barcode> barcodes = capture.barcodes;
          for (final barcode in barcodes) {
            if (barcode.rawValue != null) {
              setState(() {
                _isScanned = true;
              });

              // Return the scanned data to the previous screen
              Navigator.pop(context, barcode.rawValue!);
              return;
            }
          }
        },
      ),
    );
  }
}
