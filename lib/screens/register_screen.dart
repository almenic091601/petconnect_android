import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _colorController = TextEditingController();
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _ownerPhoneController = TextEditingController();
  final _ownerAddressController = TextEditingController();
  final _vaccineTypeController = TextEditingController();

  File? _petImage;
  String _selectedPetType = 'Dog';
  String _selectedGender = 'Male';
  DateTime? _birthDate;
  bool _isLoading = true;
  bool _isVaccinated = false;
  String? _selectedVaccineType;
  DateTime? _vaccinationDate;
  DateTime? _revaccinationDate;
  File? _vaccineFormImage;
  // Pet origin & habitat
  bool _originLocal = false;
  bool _originOtherSelected = false;
  final TextEditingController _originOtherController = TextEditingController();
  bool _habitatCaged = false;
  bool _habitatLeashed = false;
  bool _habitatFreeRoaming = false;
  bool _habitatHouseOnly = false;
  bool _habitatOtherSelected = false;
  final TextEditingController _habitatOtherController = TextEditingController();

  final List<String> _petTypes = ['Dog', 'Cat', 'Bird', 'Other'];
  final List<String> _genders = ['Male', 'Female'];
  final List<String> _vaccineTypes = [
    'Rabies',
    'DHPP',
    'Bordetella',
    'FVRCP',
    'FeLV',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists && userDoc.data() != null) {
          final userData = userDoc.data()!;

          // Get address components
          final address = userData['address'] as Map<String, dynamic>?;

          // Combine address components in the specified order
          final completeAddress = address != null
              ? [
                  '${address['street'] ?? ''}',
                  '${address['barangay'] ?? ''}',
                  '${address['city'] ?? ''}',
                  '${address['province'] ?? ''}',
                  '${address['zipCode'] ?? ''}'
                ].where((component) => component.isNotEmpty).join(', ')
              : '';

          setState(() {
            _ownerNameController.text = userData['fullName'] ?? '';
            _ownerPhoneController.text = userData['phoneNumber'] ?? '';
            _ownerAddressController.text = completeAddress;
            _isLoading = false;
          });

          if (mounted && completeAddress.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Owner information loaded from your account'),
                backgroundColor: Color.fromARGB(255, 1, 50, 20),
              ),
            );
          }
        } else {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading user data: $e');
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _petImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _pickVaccineFormImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _vaccineFormImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _selectVaccinationDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null && picked != _vaccinationDate) {
      setState(() {
        _vaccinationDate = picked;
      });
    }
  }

  Future<void> _selectRevaccinationDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null && picked != _revaccinationDate) {
      setState(() {
        _revaccinationDate = picked;
      });
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _birthDate) {
      setState(() {
        _birthDate = picked;
        // Calculate age when birth date is selected
        final ageInfo = _calculateAge(picked);
        _ageController.text = ageInfo;
      });
    }
  }

  String _calculateAge(DateTime birthDate) {
    final today = DateTime.now();

    int years = today.year - birthDate.year;
    int months = today.month - birthDate.month;
    int days = today.day - birthDate.day;

    // Adjust for negative months or days
    if (days < 0) {
      months--;
      // Get the last day of the previous month
      final lastMonth = DateTime(today.year, today.month - 1, 0);
      days += lastMonth.day;
    }
    if (months < 0) {
      years--;
      months += 12;
    }

    // Format the age string
    String ageString = '';
    if (years > 0) {
      ageString += '$years year${years > 1 ? 's' : ''} ';
    }
    if (months > 0) {
      ageString += '$months month${months > 1 ? 's' : ''} ';
    }
    if (days > 0) {
      ageString += '$days day${days > 1 ? 's' : ''}';
    }

    return ageString.trim();
  }

  Future<void> _registerPet() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Additional vaccination validations when vaccinated is true
    if (_isVaccinated) {
      if (_selectedVaccineType == null || _selectedVaccineType!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please select vaccine type'),
              backgroundColor: Colors.red),
        );
        return;
      }
      if (_vaccinationDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please select vaccination date'),
              backgroundColor: Colors.red),
        );
        return;
      }
      if (_revaccinationDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please select revaccination date'),
              backgroundColor: Colors.red),
        );
        return;
      }
      if (_vaccineFormImage == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  Text('Please attach the vet-signed vaccination form image'),
              backgroundColor: Colors.red),
        );
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please sign in to register a pet'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Upload pet image if selected
      String? imageUrl;
      if (_petImage != null) {
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('pet_images')
            .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

        await storageRef.putFile(_petImage!);
        imageUrl = await storageRef.getDownloadURL();
      }

      // Convert image to Base64 and store directly in Firestore
      String? imageBase64;
      if (_petImage != null) {
        final bytes = await _petImage!.readAsBytes();
        imageBase64 = base64Encode(bytes);
      }

      // Upload vet-signed vaccination form if provided
      String? vaccineFormUrl;
      if (_vaccineFormImage != null) {
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('vaccine_forms')
            .child('${DateTime.now().millisecondsSinceEpoch}.jpg');
        await storageRef.putFile(_vaccineFormImage!);
        vaccineFormUrl = await storageRef.getDownloadURL();
      }

      // Create pet registration document
      await FirebaseFirestore.instance.collection('petRequests').add({
        'userId': user.uid,
        'petName': _nameController.text,
        'petType': _selectedPetType,
        'breed': _breedController.text,
        'color': _colorController.text,
        'gender': _selectedGender,
        'birthDate': _birthDate?.toIso8601String(),
        'age': int.tryParse(_ageController.text),
        'weight': double.tryParse(_weightController.text),
        'description': _descriptionController.text,
        'isVaccinated': _isVaccinated,
        'vaccineType': _isVaccinated ? _selectedVaccineType : null,
        'vaccinationDate':
            _isVaccinated ? _vaccinationDate?.toIso8601String() : null,
        'revaccinationDate':
            _isVaccinated ? _revaccinationDate?.toIso8601String() : null,
        'vaccineFormUrl': _isVaccinated ? vaccineFormUrl : null,
        'ownerName': _ownerNameController.text,
        'ownerPhone': _ownerPhoneController.text,
        'ownerAddress': _ownerAddressController.text,
        // 'imageUrl': imageUrl,
        'imageUrl': imageBase64,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        // Origin & Habitat
        'origin': _originLocal
            ? 'local'
            : (_originOtherSelected && _originOtherController.text.isNotEmpty
                ? 'other'
                : null),
        'originOther':
            _originOtherSelected ? _originOtherController.text.trim() : null,
        'habitat': {
          'caged': _habitatCaged,
          'leashed': _habitatLeashed,
          'freeRoaming': _habitatFreeRoaming,
          'houseOnly': _habitatHouseOnly,
          'other': _habitatOtherSelected
              ? _habitatOtherController.text.trim()
              : null,
        },
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pet registration request submitted successfully'),
            backgroundColor: Color.fromARGB(255, 1, 50, 20),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error registering pet: $e');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting registration: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 1, 50, 20),
        title: const Text(
          'Register Pet',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Pet Image Upload
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        height: 200,
                        decoration: BoxDecoration(
                          color: const Color.fromARGB(255, 1, 50, 20)
                              .withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color.fromARGB(255, 1, 50, 20),
                            width: 2,
                          ),
                        ),
                        child: _petImage != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.file(
                                  _petImage!,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_a_photo,
                                    size: 50,
                                    color: Color.fromARGB(255, 1, 50, 20),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Tap to add pet photo',
                                    style: TextStyle(
                                      color: Color.fromARGB(255, 1, 50, 20),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Pet Type Dropdown
                    DropdownButtonFormField<String>(
                      initialValue: _selectedPetType,
                      decoration: InputDecoration(
                        labelText: 'Pet Type',
                        labelStyle: const TextStyle(
                            color: Color.fromARGB(255, 1, 50, 20)),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20), width: 2),
                        ),
                        prefixIcon: const Icon(Icons.pets,
                            color: Color.fromARGB(255, 1, 50, 20)),
                        filled: true,
                        fillColor: const Color.fromARGB(255, 1, 50, 20)
                            .withOpacity(0.05),
                      ),
                      items: _petTypes.map((String type) {
                        return DropdownMenuItem<String>(
                          value: type,
                          child: Text(type),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedPetType = newValue!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    // Pet Name
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Pet Name',
                        labelStyle: const TextStyle(
                            color: Color.fromARGB(255, 1, 50, 20)),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20), width: 2),
                        ),
                        prefixIcon: const Icon(Icons.pets,
                            color: Color.fromARGB(255, 1, 50, 20)),
                        filled: true,
                        fillColor: const Color.fromARGB(255, 1, 50, 20)
                            .withOpacity(0.05),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter pet name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Breed
                    TextFormField(
                      controller: _breedController,
                      decoration: InputDecoration(
                        labelText: 'Breed',
                        labelStyle: const TextStyle(
                            color: Color.fromARGB(255, 1, 50, 20)),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20), width: 2),
                        ),
                        prefixIcon: const Icon(Icons.category,
                            color: Color.fromARGB(255, 1, 50, 20)),
                        filled: true,
                        fillColor: const Color.fromARGB(255, 1, 50, 20)
                            .withOpacity(0.05),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter breed';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Color/Markings
                    TextFormField(
                      controller: _colorController,
                      decoration: InputDecoration(
                        labelText: 'Color/Markings',
                        labelStyle: const TextStyle(
                            color: Color.fromARGB(255, 1, 50, 20)),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20), width: 2),
                        ),
                        prefixIcon: const Icon(Icons.palette,
                            color: Color.fromARGB(255, 1, 50, 20)),
                        filled: true,
                        fillColor: const Color.fromARGB(255, 1, 50, 20)
                            .withOpacity(0.05),
                        helperText: 'e.g., Black and white, Tabby, Spotted',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter color or markings';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Gender Dropdown
                    DropdownButtonFormField<String>(
                      initialValue: _selectedGender,
                      decoration: InputDecoration(
                        labelText: 'Gender',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.male),
                      ),
                      items: _genders.map((String gender) {
                        return DropdownMenuItem<String>(
                          value: gender,
                          child: Text(gender),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedGender = newValue!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    // Birth Date
                    InkWell(
                      onTap: () => _selectDate(context),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Birth Date',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: const Icon(Icons.calendar_today),
                        ),
                        child: Text(
                          _birthDate != null
                              ? '${_birthDate!.day}/${_birthDate!.month}/${_birthDate!.year}'
                              : 'Select birth date',
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Age
                    TextFormField(
                      controller: _ageController,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: 'Age',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.cake),
                        helperText:
                            'Age is automatically calculated from birth date',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please select birth date to calculate age';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Weight
                    TextFormField(
                      controller: _weightController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Weight (in kg)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.monitor_weight),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter weight';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Description
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.description),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter description';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Vaccination Section
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(255, 1, 50, 20)
                            .withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color.fromARGB(255, 1, 50, 20),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Vaccination Information',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color.fromARGB(255, 1, 50, 20),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Vaccination Status Switch
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Is your pet vaccinated?',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Color.fromARGB(255, 1, 50, 20),
                                ),
                              ),
                              Switch(
                                value: _isVaccinated,
                                onChanged: (value) {
                                  setState(() {
                                    _isVaccinated = value;
                                    if (!value) {
                                      _selectedVaccineType = null;
                                    }
                                  });
                                },
                                activeThumbColor:
                                    const Color.fromARGB(255, 1, 50, 20),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Vaccine Type Dropdown
                          if (_isVaccinated)
                            DropdownButtonFormField<String>(
                              initialValue: _selectedVaccineType,
                              decoration: InputDecoration(
                                labelText: 'Vaccine Type',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: const Icon(Icons.medical_services),
                              ),
                              items: _vaccineTypes.map((String type) {
                                return DropdownMenuItem<String>(
                                  value: type,
                                  child: Text(type),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                setState(() {
                                  _selectedVaccineType = newValue;
                                });
                              },
                              validator: (value) {
                                if (_isVaccinated &&
                                    (value == null || value.isEmpty)) {
                                  return 'Please select vaccine type';
                                }
                                return null;
                              },
                            ),

                          if (_isVaccinated) const SizedBox(height: 16),

                          // Vaccination Date
                          if (_isVaccinated)
                            InkWell(
                              onTap: () => _selectVaccinationDate(context),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Vaccination Date',
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(12)),
                                  ),
                                  prefixIcon: Icon(Icons.event_available),
                                ),
                                child: Text(
                                  _vaccinationDate != null
                                      ? '${_vaccinationDate!.month}/${_vaccinationDate!.day}/${_vaccinationDate!.year}'
                                      : 'Select vaccination date',
                                ),
                              ),
                            ),

                          if (_isVaccinated) const SizedBox(height: 16),

                          // Revaccination Date
                          if (_isVaccinated)
                            InkWell(
                              onTap: () => _selectRevaccinationDate(context),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Revaccination Date',
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(12)),
                                  ),
                                  prefixIcon: Icon(Icons.event_repeat),
                                ),
                                child: Text(
                                  _revaccinationDate != null
                                      ? '${_revaccinationDate!.month}/${_revaccinationDate!.day}/${_revaccinationDate!.year}'
                                      : 'Select revaccination date',
                                ),
                              ),
                            ),

                          if (_isVaccinated) const SizedBox(height: 16),

                          // Vet-signed vaccination form image attachment
                          if (_isVaccinated)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Attach Vet-signed Vaccination Form',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 8),
                                GestureDetector(
                                  onTap: _pickVaccineFormImage,
                                  child: Container(
                                    height: 140,
                                    decoration: BoxDecoration(
                                      color:
                                          const Color.fromARGB(255, 1, 50, 20)
                                              .withOpacity(0.06),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color.fromARGB(
                                            255, 1, 50, 20),
                                      ),
                                    ),
                                    child: _vaccineFormImage != null
                                        ? ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            child: Image.file(
                                              _vaccineFormImage!,
                                              fit: BoxFit.cover,
                                              width: double.infinity,
                                            ),
                                          )
                                        : const Center(
                                            child: Text(
                                                'Tap to attach form image'),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Note: Ayaw ligoa ang iro/iring sulod sa 5 ka adlaw gikan pag bakuna.',
                                  style: TextStyle(color: Colors.redAccent),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Pet Origin
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(255, 1, 50, 20)
                            .withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color.fromARGB(255, 1, 50, 20),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pet Origin',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color.fromARGB(255, 1, 50, 20),
                            ),
                          ),
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Local'),
                            value: _originLocal,
                            onChanged: (v) {
                              setState(() {
                                _originLocal = v ?? false;
                                if (_originLocal) _originOtherSelected = false;
                              });
                            },
                          ),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Others (please specify)'),
                            value: _originOtherSelected,
                            onChanged: (v) {
                              setState(() {
                                _originOtherSelected = v ?? false;
                                if (_originOtherSelected) _originLocal = false;
                              });
                            },
                          ),
                          if (_originOtherSelected)
                            TextFormField(
                              controller: _originOtherController,
                              decoration: const InputDecoration(
                                labelText: 'Specify origin',
                                border: OutlineInputBorder(),
                              ),
                              validator: (value) {
                                if (_originOtherSelected &&
                                    (value == null || value.isEmpty)) {
                                  return 'Please specify the origin';
                                }
                                return null;
                              },
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Habitat
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(255, 1, 50, 20)
                            .withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color.fromARGB(255, 1, 50, 20),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Habitat',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color.fromARGB(255, 1, 50, 20),
                            ),
                          ),
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Caged'),
                            value: _habitatCaged,
                            onChanged: (v) {
                              setState(() => _habitatCaged = v ?? false);
                            },
                          ),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Leashed'),
                            value: _habitatLeashed,
                            onChanged: (v) {
                              setState(() => _habitatLeashed = v ?? false);
                            },
                          ),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Free roaming'),
                            value: _habitatFreeRoaming,
                            onChanged: (v) {
                              setState(() => _habitatFreeRoaming = v ?? false);
                            },
                          ),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('House only'),
                            value: _habitatHouseOnly,
                            onChanged: (v) {
                              setState(() => _habitatHouseOnly = v ?? false);
                            },
                          ),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Others (please specify)'),
                            value: _habitatOtherSelected,
                            onChanged: (v) {
                              setState(
                                  () => _habitatOtherSelected = v ?? false);
                            },
                          ),
                          if (_habitatOtherSelected)
                            TextFormField(
                              controller: _habitatOtherController,
                              decoration: const InputDecoration(
                                labelText: 'Specify habitat',
                                border: OutlineInputBorder(),
                              ),
                              validator: (value) {
                                if (_habitatOtherSelected &&
                                    (value == null || value.isEmpty)) {
                                  return 'Please specify the habitat';
                                }
                                return null;
                              },
                            ),
                        ],
                      ),
                    ),

                    // Owner Information Section
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(255, 1, 50, 20)
                            .withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color.fromARGB(255, 1, 50, 20),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Owner Information',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color.fromARGB(255, 1, 50, 20),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color.fromARGB(255, 1, 50, 20)
                                      .withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Auto-filled from your account',
                                  style: TextStyle(
                                    fontSize: 8,
                                    color: Color.fromARGB(255, 1, 50, 20),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Owner Name
                          TextFormField(
                            controller: _ownerNameController,
                            decoration: InputDecoration(
                              labelText: 'Owner Name',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              prefixIcon: const Icon(Icons.person),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter owner name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Owner Phone
                          TextFormField(
                            controller: _ownerPhoneController,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: 'Contact Number',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              prefixIcon: const Icon(Icons.phone),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter contact number';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Owner Address
                          TextFormField(
                            controller: _ownerAddressController,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: 'Address',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              prefixIcon: const Icon(Icons.location_on),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter address';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Register Button
                    ElevatedButton(
                      onPressed: _registerPet,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 1, 50, 20),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 4,
                        shadowColor: const Color.fromARGB(255, 1, 50, 20)
                            .withOpacity(0.4),
                      ),
                      child: const Text(
                        'Register Pet',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _colorController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _descriptionController.dispose();
    _ownerNameController.dispose();
    _ownerPhoneController.dispose();
    _ownerAddressController.dispose();
    _vaccineTypeController.dispose();
    _originOtherController.dispose();
    _habitatOtherController.dispose();
    super.dispose();
  }
}