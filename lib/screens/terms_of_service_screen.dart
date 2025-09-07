import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TermsOfServiceScreen extends StatefulWidget {
  const TermsOfServiceScreen({super.key});

  @override
  State<TermsOfServiceScreen> createState() => _TermsOfServiceScreenState();
}

class _TermsOfServiceScreenState extends State<TermsOfServiceScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _termsContent;

  @override
  void initState() {
    super.initState();
    _fetchTermsOfService();
  }

  Future<void> _fetchTermsOfService() async {
    try {
      final docSnapshot =
          await _firestore.collection('terms_of_service').doc('current').get();

      if (kDebugMode) {
        print('Firestore doc exists: ${docSnapshot.exists}');
      }
      if (kDebugMode) {
        print('Firestore doc data: ${docSnapshot.data()}');
      }

      if (docSnapshot.exists) {
        setState(() {
          _termsContent = docSnapshot.data();
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Terms of service not found';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading terms of service: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF014D40),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Terms of Service',
          style: TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_termsContent?['lastUpdated'] != null)
                        Text(
                          'Last Updated: ${_termsContent?['lastUpdated']}',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      const SizedBox(height: 20),
                      if (_termsContent?['sections'] != null)
                        ...(_termsContent?['sections'] as List<dynamic>)
                            .map((section) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                section['title'] ?? '',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                section['content'] ?? '',
                                style: const TextStyle(fontSize: 16),
                              ),
                              const SizedBox(height: 20),
                            ],
                          );
                        }).toList(),
                      if (_termsContent?['sections'] == null &&
                          _termsContent?['content'] != null)
                        Text(
                          _termsContent?['content'],
                          style: const TextStyle(fontSize: 16),
                        ),
                    ],
                  ),
                ),
    );
  }
}
