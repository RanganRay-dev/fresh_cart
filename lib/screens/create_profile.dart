import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../services/api_services.dart';
import 'home_screen.dart';

class CreateProfileScreen extends StatefulWidget {
  final String name;
  final String email;
  final String phone;

  const CreateProfileScreen({
    super.key,
    required this.name,
    required this.email,
    required this.phone,
  });

  @override
  CreateProfileScreenState createState() => CreateProfileScreenState();
}

class CreateProfileScreenState extends State<CreateProfileScreen> {
  final _formKeyPage1 = GlobalKey<FormState>();
  final _formKeyPage3 = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Page 1: Personal Details
  File? _profileImage;
  String? _imageError;
  Position? _currentPosition;
  String? _locationError;
  String _address = '';
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _aadhaarNumberController = TextEditingController();
  final _dobController = TextEditingController();
  final _mobileNumberController = TextEditingController();
  final _emergencyNumberController = TextEditingController();
  final _residenceAddressController = TextEditingController();
  final _cartLocationController = TextEditingController();

  // Page 2: Document Uploads
  File? _aadhaarImage;
  File? _voterIdImage;
  String? _aadhaarImageError;
  String? _voterIdImageError;

  // Page 3: Questions
  final _question1Controller = TextEditingController();
  final _question2Controller = TextEditingController();
  final _question3Controller = TextEditingController();
  final _question4Controller = TextEditingController();
  final _question5Controller = TextEditingController();

  bool _isSubmitting = false;
  final _apiService = ERPNextApiService();

  @override
  void initState() {
    super.initState();
    final nameParts = widget.name.trim().split(RegExp(r'\s+'));
    _firstNameController.text = nameParts.first;
    if (nameParts.length > 1) {
      _lastNameController.text = nameParts.sublist(1).join(' ');
    }
    _mobileNumberController.text = widget.phone.startsWith('+91')
        ? widget.phone.substring(3)
        : widget.phone;
  }

  @override
  void dispose() {
    _pageController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _aadhaarNumberController.dispose();
    _dobController.dispose();
    _mobileNumberController.dispose();
    _emergencyNumberController.dispose();
    _residenceAddressController.dispose();
    _cartLocationController.dispose();
    _question1Controller.dispose();
    _question2Controller.dispose();
    _question3Controller.dispose();
    _question4Controller.dispose();
    _question5Controller.dispose();
    super.dispose();
  }

  Future<void> _pickImage(BuildContext context, String type) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final source = await showDialog<ImageSource>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.selectImageSource,
              style: Theme.of(context).textTheme.titleMedium),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, ImageSource.camera),
              child: Text(l10n.takePhoto,
                  style: const TextStyle(color: Colors.green)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, ImageSource.gallery),
              child: Text(l10n.chooseFromGallery,
                  style: const TextStyle(color: Colors.green)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child:
                  Text(l10n.cancel, style: const TextStyle(color: Colors.grey)),
            ),
          ],
        ),
      );

      if (!mounted) return;
      if (source == null) return;

      final pickedFile = await _picker.pickImage(source: source);
      if (!mounted) return;
      if (pickedFile != null) {
        if (kIsWeb) {
          final extension = pickedFile.name.toLowerCase();
          if (!extension.endsWith('.png') &&
              !extension.endsWith('.jpg') &&
              !extension.endsWith('.jpeg')) {
            setState(() {
              if (type == 'profile') {
                _imageError = l10n.invalidImageType;
                _profileImage = null;
              } else if (type == 'aadhaar') {
                _aadhaarImageError = l10n.invalidImageType;
                _aadhaarImage = null;
              } else {
                _voterIdImageError = l10n.invalidImageType;
                _voterIdImage = null;
              }
            });
            return;
          }
        }
        setState(() {
          if (type == 'profile') {
            _profileImage = File(pickedFile.path);
            _imageError = null;
          } else if (type == 'aadhaar') {
            _aadhaarImage = File(pickedFile.path);
            _aadhaarImageError = null;
          } else {
            _voterIdImage = File(pickedFile.path);
            _voterIdImageError = null;
          }
        });
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.imageSelected),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (type == 'profile') {
          _imageError = l10n.imagePickError;
          _profileImage = null;
        } else if (type == 'aadhaar') {
          _aadhaarImageError = l10n.imagePickError;
          _aadhaarImage = null;
        } else {
          _voterIdImageError = l10n.imagePickError;
          _voterIdImage = null;
        }
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.imagePickError),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _getCurrentLocation(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _locationError = null;
    });

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!mounted) return;
    if (!serviceEnabled) {
      setState(() {
        _locationError = l10n.locationServicesDisabled;
      });
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (!mounted) return;
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (!mounted) return;
      if (permission == LocationPermission.denied) {
        setState(() {
          _locationError = l10n.locationPermissionDenied;
        });
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _locationError = l10n.locationPermissionDeniedForever;
      });
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        _address =
            l10n.unknownAddress; // Placeholder; implement geocoding if needed
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.locationFetched),
          backgroundColor: Colors.green,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locationError = l10n.locationFetchError;
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.locationFetchError),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _submitProfile(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (_formKeyPage1.currentState!.validate() &&
        _formKeyPage3.currentState!.validate()) {
      if (_aadhaarImage == null || _voterIdImage == null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.completeRequiredFields),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        _isSubmitting = true;
      });

      try {
        final firstName = _firstNameController.text.trim();
        final lastName = _lastNameController.text.trim();
        final customerName = '$firstName $lastName';
        await _apiService.createCustomer({
          'firstName': firstName,
          'lastName': lastName,
          'mobileNumber': '+91${_mobileNumberController.text.trim()}',
          'email': widget.email,
          'dob': _dobController.text.trim(),
          'aadhaarNumber': _aadhaarNumberController.text.trim(),
          'emergencyNumber': '+91${_emergencyNumberController.text.trim()}',
        });

        await _apiService.uploadFile(
          _aadhaarImage!,
          'aadhaar-${widget.email}.jpg',
          'Customer',
          customerName,
          'aadhaar_image',
        );
        await _apiService.uploadFile(
          _voterIdImage!,
          'voter-id-${widget.email}.jpg',
          'Customer',
          customerName,
          'voter_id_image',
        );
        if (_profileImage != null) {
          await _apiService.uploadFile(
            _profileImage!,
            'profile-${widget.email}.jpg',
            'Customer',
            customerName,
            'profile_photo',
          );
        }

        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.profileCreated(firstName)),
            backgroundColor: Colors.green,
          ),
        );
        navigator.pushReplacement(
          MaterialPageRoute(
            builder: (_) => HomeScreen(
              name: '$firstName $lastName',
              email: widget.email,
              phone: widget.phone,
            ),
          ),
        );
      } catch (_) {
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.profileFailed),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
          });
        }
      }
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.completeRequiredFields),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _nextPage() {
    if (_currentPage == 0 && !_formKeyPage1.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.completeRequiredFields),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() {
        _currentPage++;
      });
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() {
        _currentPage--;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.createProfile,
            style: const TextStyle(color: Colors.white)),
        backgroundColor: Colors.green,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Page Indicator
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                  3,
                  (index) => Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4.0),
                        width: 10.0,
                        height: 10.0,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _currentPage == index
                              ? Colors.green
                              : Colors.grey[300],
                        ),
                      )),
            ),
          ),
          // PageView
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              children: [
                // Page 1: Personal Details
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKeyPage1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.completeYourProfile,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: Colors.green[900],
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 24),
                        // Profile Photo
                        Center(
                          child: GestureDetector(
                            onTap: () => _pickImage(context, 'profile'),
                            child: CircleAvatar(
                              radius: 60,
                              backgroundColor: Colors.green[100],
                              backgroundImage: _profileImage != null
                                  ? FileImage(_profileImage!)
                                  : null,
                              child: _profileImage == null
                                  ? Icon(Icons.person,
                                      size: 60, color: Colors.green[700])
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: TextButton(
                            onPressed: () => _pickImage(context, 'profile'),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.green,
                              textStyle: const TextStyle(fontSize: 16),
                            ),
                            child: Text(l10n.selectProfilePhoto),
                          ),
                        ),
                        if (_imageError != null)
                          Center(
                            child: Text(
                              _imageError!,
                              style: const TextStyle(
                                  color: Colors.red, fontSize: 14),
                            ),
                          ),
                        const SizedBox(height: 24),
                        // Form Fields
                        TextFormField(
                          controller: _firstNameController,
                          decoration: InputDecoration(
                            labelText: l10n.firstName,
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: const BorderSide(
                                  color: Colors.green, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.green[50],
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.requiredField;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _lastNameController,
                          decoration: InputDecoration(
                            labelText: l10n.lastName,
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: const BorderSide(
                                  color: Colors.green, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.green[50],
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.requiredField;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _aadhaarNumberController,
                          decoration: InputDecoration(
                            labelText: l10n.aadhaarNumber,
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: const BorderSide(
                                  color: Colors.green, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.green[50],
                          ),
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.requiredField;
                            }
                            if (!RegExp(r'^\d{12}$').hasMatch(value)) {
                              return l10n.invalidAadhaarNumber;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _dobController,
                          decoration: InputDecoration(
                            labelText: l10n.dob,
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: const BorderSide(
                                  color: Colors.green, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.green[50],
                          ),
                          readOnly: true,
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now(),
                              firstDate: DateTime(1900),
                              lastDate: DateTime.now(),
                              builder: (context, child) {
                                return Theme(
                                  data: Theme.of(context).copyWith(
                                    colorScheme: const ColorScheme.light(
                                      primary: Colors.green,
                                      onPrimary: Colors.white,
                                      onSurface: Colors.black,
                                    ),
                                  ),
                                  child: child!,
                                );
                              },
                            );
                            if (date != null) {
                              _dobController.text =
                                  date.toIso8601String().split('T')[0];
                            }
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.requiredField;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _mobileNumberController,
                          decoration: InputDecoration(
                            labelText: l10n.mobileNumber,
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: const BorderSide(
                                  color: Colors.green, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.green[50],
                          ),
                          keyboardType: TextInputType.phone,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.requiredField;
                            }
                            if (!RegExp(r'^\d{10}$').hasMatch(value)) {
                              return l10n.invalidPhoneNumber;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _emergencyNumberController,
                          decoration: InputDecoration(
                            labelText: l10n.emergencyNumber,
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: const BorderSide(
                                  color: Colors.green, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.green[50],
                          ),
                          keyboardType: TextInputType.phone,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.requiredField;
                            }
                            if (!RegExp(r'^\d{10}$').hasMatch(value)) {
                              return l10n.invalidPhoneNumber;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _residenceAddressController,
                          decoration: InputDecoration(
                            labelText: l10n.residenceAddress,
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: const BorderSide(
                                  color: Colors.green, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.green[50],
                          ),
                          maxLines: 3,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.requiredField;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _cartLocationController,
                          decoration: InputDecoration(
                            labelText: l10n.cartLocation,
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: const BorderSide(
                                  color: Colors.green, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.green[50],
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.requiredField;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),
                        // Location Button
                        ElevatedButton.icon(
                          onPressed: () => _getCurrentLocation(context),
                          icon: const Icon(Icons.location_on,
                              color: Colors.white),
                          label: Text(
                            l10n.getCurrentLocation,
                            style: const TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                vertical: 16.0, horizontal: 24.0),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            minimumSize: const Size(double.infinity, 50),
                          ),
                        ),
                        if (_locationError != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Text(
                              _locationError!,
                              style: const TextStyle(
                                  color: Colors.red, fontSize: 14),
                            ),
                          ),
                        if (_currentPosition != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            '${l10n.location}: ${_currentPosition!.latitude}, ${_currentPosition!.longitude}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          Text(
                            '${l10n.address}: $_address',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 200,
                            child: _currentPosition != null
                                ? GoogleMap(
                                    initialCameraPosition: CameraPosition(
                                      target: LatLng(
                                        _currentPosition!.latitude,
                                        _currentPosition!.longitude,
                                      ),
                                      zoom: 15,
                                    ),
                                    markers: {
                                      Marker(
                                        markerId:
                                            const MarkerId('current_location'),
                                        position: LatLng(
                                          _currentPosition!.latitude,
                                          _currentPosition!.longitude,
                                        ),
                                      ),
                                    },
                                  )
                                : const Center(child: Text('Map unavailable')),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                // Page 2: Document Uploads
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.uploadDocuments,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: Colors.green[900],
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 24),
                      // Aadhaar Image
                      Center(
                        child: GestureDetector(
                          onTap: () => _pickImage(context, 'aadhaar'),
                          child: Container(
                            width: 200,
                            height: 120,
                            decoration: BoxDecoration(
                              color: Colors.green[100],
                              borderRadius: BorderRadius.circular(12.0),
                              image: _aadhaarImage != null
                                  ? DecorationImage(
                                      image: FileImage(_aadhaarImage!),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: _aadhaarImage == null
                                ? Icon(Icons.upload_file,
                                    size: 60, color: Colors.green[700])
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: () => _pickImage(context, 'aadhaar'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.green,
                            textStyle: const TextStyle(fontSize: 16),
                          ),
                          child: Text(l10n.uploadAadhaar),
                        ),
                      ),
                      if (_aadhaarImageError != null)
                        Center(
                          child: Text(
                            _aadhaarImageError!,
                            style: const TextStyle(
                                color: Colors.red, fontSize: 14),
                          ),
                        ),
                      const SizedBox(height: 24),
                      // Voter ID Image
                      Center(
                        child: GestureDetector(
                          onTap: () => _pickImage(context, 'voterId'),
                          child: Container(
                            width: 200,
                            height: 120,
                            decoration: BoxDecoration(
                              color: Colors.green[100],
                              borderRadius: BorderRadius.circular(12.0),
                              image: _voterIdImage != null
                                  ? DecorationImage(
                                      image: FileImage(_voterIdImage!),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: _voterIdImage == null
                                ? Icon(Icons.upload_file,
                                    size: 60, color: Colors.green[700])
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: () => _pickImage(context, 'voterId'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.green,
                            textStyle: const TextStyle(fontSize: 16),
                          ),
                          child: Text(l10n.uploadVoterId),
                        ),
                      ),
                      if (_voterIdImageError != null)
                        Center(
                          child: Text(
                            _voterIdImageError!,
                            style: const TextStyle(
                                color: Colors.red, fontSize: 14),
                          ),
                        ),
                    ],
                  ),
                ),
                // Page 3: Questions
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKeyPage3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.additionalQuestions,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: Colors.green[900],
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _question1Controller,
                          decoration: InputDecoration(
                            labelText: l10n.question1,
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: const BorderSide(
                                  color: Colors.green, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.green[50],
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.requiredField;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _question2Controller,
                          decoration: InputDecoration(
                            labelText: l10n.question2,
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: const BorderSide(
                                  color: Colors.green, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.green[50],
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.requiredField;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _question3Controller,
                          decoration: InputDecoration(
                            labelText: l10n.question3,
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: const BorderSide(
                                  color: Colors.green, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.green[50],
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.requiredField;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _question4Controller,
                          decoration: InputDecoration(
                            labelText: l10n.question4,
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: const BorderSide(
                                  color: Colors.green, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.green[50],
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.requiredField;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _question5Controller,
                          decoration: InputDecoration(
                            labelText: l10n.question5,
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.0),
                              borderSide: const BorderSide(
                                  color: Colors.green, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.green[50],
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.requiredField;
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Navigation Buttons
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (_currentPage > 0)
                  ElevatedButton(
                    onPressed: _previousPage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                          vertical: 16.0, horizontal: 24.0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      minimumSize: const Size(120, 50),
                    ),
                    child: Text(
                      l10n.previous,
                      style: const TextStyle(fontSize: 16),
                    ),
                  )
                else
                  const SizedBox(width: 120),
                ElevatedButton(
                  onPressed: _currentPage == 2
                      ? () => _submitProfile(context)
                      : _nextPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        vertical: 16.0, horizontal: 24.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    minimumSize: const Size(120, 50),
                  ),
                  child: Text(
                    _currentPage == 2 ? l10n.submitProfile : l10n.next,
                    style: const TextStyle(fontSize: 16, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          if (_isSubmitting)
            const Center(
                child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.green))),
        ],
      ),
    );
  }
}
