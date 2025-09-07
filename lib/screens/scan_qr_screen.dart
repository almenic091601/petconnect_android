import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:convert';
import 'my_pets_screen.dart';

class ScanQRScreen extends StatefulWidget {
  const ScanQRScreen({super.key});

  @override
  State<ScanQRScreen> createState() => _ScanQRScreenState();
}

class _ScanQRScreenState extends State<ScanQRScreen>
    with SingleTickerProviderStateMixin {
  final MobileScannerController cameraController = MobileScannerController();
  bool _isScanning = true;
  String? _scannedData;
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0, end: 1).animate(_animationController);
  }

  @override
  void dispose() {
    cameraController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _handleBarcode(BarcodeCapture barcodes) {
    if (!mounted) return;

    final Barcode barcode = barcodes.barcodes.first;
    setState(() {
      _scannedData = barcode.rawValue;
      _isScanning = false;
    });

    try {
      Map<String, dynamic> data = {};

      // Try to parse as JSON first
      try {
        data = json.decode(_scannedData ?? '') as Map<String, dynamic>;
      } catch (e) {
        // If JSON parsing fails, try to parse as URL parameters
        try {
          data = Map<String, dynamic>.from(
              Uri.splitQueryString(_scannedData ?? '').map(
                  (key, value) => MapEntry(key, Uri.decodeComponent(value))));
        } catch (e) {
          // If both parsing attempts fail, just use the raw data
          data = {'raw_data': _scannedData};
        }
      }

      // If qrData exists, use it
      final qrData = data['qrData'] is Map<String, dynamic>
          ? data['qrData'] as Map<String, dynamic>
          : null;

      // Show the information dialog
      showDialog(
        context: context,
        builder: (context) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with QR icon
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(255, 3, 96, 40)
                            .withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.qr_code,
                        color: Color.fromARGB(255, 3, 96, 40),
                        size: 50,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Title
                  const Text(
                    'QR Code Information',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(255, 3, 96, 40),
                    ),
                  ),
                  const SizedBox(height: 15),

                  // Display only qrData fields if present
                  if (qrData != null)
                    ...qrData.entries.map((entry) => _buildInfoRow(
                          entry.key.replaceAll('_', ' ').toUpperCase(),
                          entry.value.toString(),
                        ))
                  else
                    ...data.entries.map((entry) => _buildInfoRow(
                          entry.key.replaceAll('_', ' ').toUpperCase(),
                          entry.value.toString(),
                        )),

                  const SizedBox(height: 20),

                  // Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          setState(() {
                            _isScanning = true;
                            _scannedData = null;
                          });
                        },
                        child: const Text(
                          'Scan Again',
                          style: TextStyle(
                            color: Color.fromARGB(255, 3, 96, 40),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(context);
                          setState(() {
                            _isScanning = true;
                            _scannedData = null;
                          });
                          await Future.delayed(
                              const Duration(milliseconds: 200));
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const MyPetsScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(255, 3, 96, 40),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (e) {
      // Show error dialog if QR code data is invalid
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error'),
          content: Text('Error processing QR code: ${e.toString()}'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  _isScanning = true;
                  _scannedData = null;
                });
              },
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCornerMarker(
      bool isTopLeft, bool isTopRight, bool isBottomLeft, bool isBottomRight) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Colors.white,
            width: isTopLeft || isTopRight ? 3 : 0,
          ),
          bottom: BorderSide(
            color: Colors.white,
            width: isBottomLeft || isBottomRight ? 3 : 0,
          ),
          left: BorderSide(
            color: Colors.white,
            width: isTopLeft || isBottomLeft ? 3 : 0,
          ),
          right: BorderSide(
            color: Colors.white,
            width: isTopRight || isBottomRight ? 3 : 0,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 1, 50, 20),
        title: const Text(
          'Scan QR Code',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          IconButton(
            icon: ValueListenableBuilder(
              valueListenable: cameraController.hasTorchState,
              builder: (context, state, child) {
                if (state == true) {
                  return const Icon(Icons.flash_on, color: Colors.white);
                }
                return const Icon(Icons.flash_off, color: Colors.white);
              },
            ),
            onPressed: () => cameraController.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: cameraController,
            onDetect: _handleBarcode,
          ),
          if (_isScanning) ...[
            // Gradient overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.black.withOpacity(0.5),
                    Colors.black.withOpacity(0.7),
                  ],
                ),
              ),
            ),
            // Scanning frame
            Center(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.white.withOpacity(0.3),
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Stack(
                  children: [
                    // Corner markers
                    Positioned(
                      top: 0,
                      left: 0,
                      child: _buildCornerMarker(true, false, false, false),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: _buildCornerMarker(false, true, false, false),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      child: _buildCornerMarker(false, false, true, false),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: _buildCornerMarker(false, false, false, true),
                    ),
                    // Scanning line
                    Center(
                      child: AnimatedBuilder(
                        animation: _animation,
                        builder: (context, child) {
                          return Container(
                            width: 280,
                            height: 2,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: const [
                                  Colors.transparent,
                                  Color.fromARGB(255, 3, 96, 40),
                                  Colors.transparent,
                                ],
                                stops: [
                                  0.0,
                                  _animation.value,
                                  1.0,
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Instructions
            const Positioned(
              bottom: 100,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  Text(
                    'Align QR Code within frame',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Keep the code steady and well-lit',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
