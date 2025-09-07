import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../services/location_service.dart';

class PetTrackerScreen extends StatefulWidget {
  const PetTrackerScreen({super.key});

  @override
  State<PetTrackerScreen> createState() => _PetTrackerScreenState();
}

class _PetTrackerScreenState extends State<PetTrackerScreen> {
  final LocationService _locationService = LocationService();
  GoogleMapController? _mapController;
  Position? _currentPosition;
  bool _isLoading = true;
  String _errorMessage = '';
  final Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    if (kDebugMode) {
      print('PetTrackerScreen: initState called');
    }
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    if (kDebugMode) {
      print('PetTrackerScreen: Starting location initialization');
    }
    try {
      // Check if location services are enabled
      bool serviceEnabled = await _locationService.isLocationServiceEnabled();
      if (kDebugMode) {
        print('PetTrackerScreen: Location services enabled: $serviceEnabled');
      }

      if (!serviceEnabled) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              'Location services are disabled. Please enable them to use this feature.';
        });
        return;
      }

      // Check location permission
      LocationPermission permission = await _locationService.checkPermission();
      if (kDebugMode) {
        print('PetTrackerScreen: Initial permission status: $permission');
      }

      if (permission == LocationPermission.denied) {
        permission = await _locationService.requestPermission();
        if (kDebugMode) {
          print('PetTrackerScreen: Permission after request: $permission');
        }

        if (permission == LocationPermission.denied) {
          setState(() {
            _isLoading = false;
            _errorMessage =
                'Location permissions are denied. Please grant permission to use this feature.';
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              'Location permissions are permanently denied. Please enable them in app settings.';
        });
        return;
      }

      // Get current position
      if (kDebugMode) {
        print('PetTrackerScreen: Getting current position');
      }
      final position = await _locationService.getCurrentPosition();
      if (kDebugMode) {
        print(
          'PetTrackerScreen: Got position: ${position.latitude}, ${position.longitude}');
      }

      if (!mounted) return;

      setState(() {
        _currentPosition = position;
        _isLoading = false;
        _markers.add(
          Marker(
            markerId: const MarkerId('current_location'),
            position: LatLng(position.latitude, position.longitude),
            infoWindow: const InfoWindow(title: 'Current Location'),
          ),
        );
      });

      // Start listening to position updates
      _locationService.getPositionStream().listen(
        (position) {
          if (!mounted) return;
          if (_mapController != null) {
            _mapController!.animateCamera(
              CameraUpdate.newLatLng(
                LatLng(position.latitude, position.longitude),
              ),
            );
            setState(() {
              _markers.clear();
              _markers.add(
                Marker(
                  markerId: const MarkerId('current_location'),
                  position: LatLng(position.latitude, position.longitude),
                  infoWindow: const InfoWindow(title: 'Current Location'),
                ),
              );
            });
          }
        },
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('PetTrackerScreen: Error in _initializeLocation: $e');
      }
      if (kDebugMode) {
        print('Stack trace: $stackTrace');
      }
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error getting location: ${e.toString()}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor:
            const Color.fromARGB(255, 1, 50, 20), // dark teal green
        title: const Text(
          'Pet Tracker',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _errorMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.red),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _initializeLocation,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : _currentPosition == null
                  ? const Center(child: Text('Unable to get location'))
                  : GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: LatLng(
                          _currentPosition!.latitude,
                          _currentPosition!.longitude,
                        ),
                        zoom: 15,
                      ),
                      markers: _markers,
                      myLocationEnabled: true,
                      myLocationButtonEnabled: true,
                      onMapCreated: (GoogleMapController controller) {
                        setState(() {
                          _mapController = controller;
                        });
                      },
                    ),
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }
}
