import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:ui' as ui;

class PetDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> petData;
  final String petId;

  const PetDetailsScreen(
      {super.key, required this.petData, required this.petId});

  @override
  State<PetDetailsScreen> createState() => _PetDetailsScreenState();
}

class _PetDetailsScreenState extends State<PetDetailsScreen> {
  String? _qrCodeData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchQRCode();
  }

  Future<void> _fetchQRCode() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Get the pet document directly from the pets collection
        final petDoc = await FirebaseFirestore.instance
            .collection('pets')
            .doc(widget.petId)
            .get();

        if (petDoc.exists && petDoc.data() != null) {
          setState(() {
            _qrCodeData = petDoc.data()!['qrCode'];
            _isLoading = false;
          });
        } else {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching QR code: $e');
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kDebugMode) {
      print('petData: ${widget.petData}');
    }

    if (widget.petData['age'] != null) {
    } else if (widget.petData['birthDate'] != null &&
        widget.petData['birthDate'] is Timestamp) {
      (widget.petData['birthDate'] as Timestamp).toDate();
    } else {}

    String vaccinationStatus = 'Vaccinated';
    if (widget.petData['vaccinationStatus'] != null) {
      final status =
          widget.petData['vaccinationStatus'].toString().toLowerCase().trim();
      if (status.contains('vaccinated')) {
        vaccinationStatus = 'Vaccinated';
      } else if (status.contains('not vaccinated')) {
        vaccinationStatus = 'Not vaccinated';
      } else {
        vaccinationStatus = widget.petData['vaccinationStatus'].toString();
      }
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 1, 50, 20),
        title: Text(
          widget.petData['petName'] ?? 'Pet Details',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pet Image
            Center(
              child: GestureDetector(
                onTap: () {
                  if (widget.petData['imageUrl'] != null) {
                    showDialog(
                      context: context,
                      builder: (BuildContext context) {
                        return Dialog(
                          backgroundColor: Colors.transparent,
                          insetPadding: EdgeInsets.zero,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: Container(
                                  color: Colors.black87,
                                  width: double.infinity,
                                  height: double.infinity,
                                ),
                              ),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: Image.network(
                                        widget.petData['imageUrl'],
                                        fit: BoxFit.contain,
                                        width: double.infinity,
                                        height:
                                            MediaQuery.of(context).size.height *
                                                0.7,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  TextButton(
                                    onPressed: () async {
                                      Navigator.pop(context);
                                      await _downloadQRCode();
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(30),
                                      ),
                                      child: const Text(
                                        'Close',
                                        style: TextStyle(
                                          color: Color.fromARGB(255, 1, 50, 20),
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  }
                },
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color.fromARGB(255, 1, 50, 20),
                      width: 3,
                    ),
                  ),
                  child: ClipOval(
                    child: widget.petData['imageUrl'] != null
                        ? Image.network(
                            widget.petData['imageUrl'],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.pets,
                                size: 100,
                                color: Color.fromARGB(255, 1, 50, 20),
                              );
                            },
                          )
                        : const Icon(
                            Icons.pets,
                            size: 100,
                            color: Color.fromARGB(255, 1, 50, 20),
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Pet Information Cards
            _buildInfoCard(
              title: 'Basic Information',
              items: [
                _buildInfoItem('Name', widget.petData['petName']),
                _buildInfoItem('Type', widget.petData['petType']),
                _buildInfoItem('Breed', widget.petData['breed']),
                _buildInfoItem('Gender', widget.petData['gender']),
                _buildInfoItem(
                    'Date of Birth',
                    _formatDate(widget.petData['birthDate'] ??
                        widget.petData['dateOfBirth'])),
              ],
            ),
            const SizedBox(height: 16),

            _buildInfoCard(
              title: 'Physical Characteristics',
              items: [
                _buildInfoItem(
                    'Weight',
                    widget.petData['weight'] != null
                        ? '${widget.petData['weight']} kg'
                        : 'Not provided'),
                _buildInfoItem(
                    'Color', widget.petData['color'] ?? 'Not provided'),
              ],
            ),
            const SizedBox(height: 16),

            _buildInfoCard(
              title: 'Health Information',
              items: [
                _buildInfoItem('Vaccination Status', vaccinationStatus),
              ],
            ),
            const SizedBox(height: 16),

            _buildInfoCard(
              title: 'Additional Information',
              items: [
                _buildInfoItem('Registration Date',
                    _formatDate(widget.petData['createdAt'])),
                _buildInfoItem(
                    'Last Updated', _formatDate(widget.petData['updatedAt'])),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Center(
                    child: _isLoading
                        ? const CircularProgressIndicator(
                            color: Color.fromARGB(255, 1, 50, 20),
                          )
                        : _qrCodeData != null
                            ? Column(
                                children: [
                                  QrImageView(
                                    data: _qrCodeData!,
                                    version: QrVersions.auto,
                                    size: 120.0,
                                  ),
                                  const SizedBox(height: 8),
                                  SelectableText(
                                    _qrCodeData!,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.black87,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              )
                            : const Text(
                                'QR Code not found',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required List<Widget> items,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color.fromARGB(255, 1, 50, 20),
              ),
            ),
            const SizedBox(height: 12),
            ...items,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value ?? 'Not provided',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Not provided';
    if (timestamp is Timestamp) {
      final date = timestamp.toDate();
      return '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.year}';
    }
    // Try to parse string dates as well
    if (timestamp is String) {
      try {
        final date = DateTime.parse(timestamp);
        return '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.year}';
      } catch (_) {
        return timestamp;
      }
    }
    return timestamp.toString();
  }

  Future<void> _downloadQRCode() async {
    try {
      // Request storage permission
      var status = await Permission.storage.request();
      if (!status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Storage permission denied.')),
        );
        return;
      }

      // Render QR code to image
      final qrValidationResult = QrValidator.validate(
        data: _qrCodeData!,
        version: QrVersions.auto,
        errorCorrectionLevel: QrErrorCorrectLevel.L,
      );
      if (qrValidationResult.status != QrValidationStatus.valid) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to generate QR code image.')),
        );
        return;
      }
      final qrCode = qrValidationResult.qrCode;
      final painter = QrPainter.withQr(
        qr: qrCode!,
        color: const Color(0xFF000000),
        emptyColor: const Color(0xFFFFFFFF),
        gapless: true,
      );
      final picData =
          await painter.toImageData(600, format: ui.ImageByteFormat.png);
      if (picData == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to generate QR code image.')),
        );
        return;
      }
      final bytes = picData.buffer.asUint8List();

      // Get Downloads directory
      Directory? downloadsDir;
      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');
      } else {
        downloadsDir = await getDownloadsDirectory();
      }
      if (downloadsDir == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not access Downloads folder.')),
        );
        return;
      }

      // Save file
      final file = File(
          '${downloadsDir.path}/pet_qr_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('QR code saved to ${downloadsDir.path}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving QR code: $e')),
      );
    }
  }
}
