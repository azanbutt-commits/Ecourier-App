import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:rcourier_service/driver_dashboard/kdriver_dashboard.dart';
import 'package:rcourier_service/global_variable/global_variable.dart';

class DriverInfoscreen extends StatefulWidget {
  const DriverInfoscreen({super.key});

  @override
  State<DriverInfoscreen> createState() => _DriverInfoscreenState();
}

class _DriverInfoscreenState extends State<DriverInfoscreen> {
  final _formKey = GlobalKey<FormState>();
  File? _avatar, _cnicFront, _cnicBack, _licensePic, _carPic;
  final picker = ImagePicker();

  final _cnicController = TextEditingController();
  final _licenseController = TextEditingController();
  final _vehicleController = TextEditingController();

  Future<void> pickImage(ImageSource source, Function(File) setImage) async {
    final pickedFile = await picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        setImage(File(pickedFile.path));
      });
    }
  }

  Future<String?> uploadToCloudinary(File imageFile) async {
    const cloudName = 'dm3frosyu';
    const uploadPreset = 'courier';

    final url =
        Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
    final request = http.MultipartRequest('POST', url)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

    final response = await request.send();
    if (response.statusCode == 200) {
      final resData = jsonDecode(await response.stream.bytesToString());
      return resData['secure_url'];
    } else {
      print("Image upload failed: ${response.statusCode}");
      return null;
    }
  }

  Future<void> uploadData() async {
    if (!_formKey.currentState!.validate()) return;

    if (_avatar == null ||
        _cnicFront == null ||
        _cnicBack == null ||
        _licensePic == null ||
        _carPic == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please upload all required images")),
      );
      return;
    }

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Uploading images...')),
      );

      String? avatarUrl = await uploadToCloudinary(_avatar!);
      String? cnicFrontUrl = await uploadToCloudinary(_cnicFront!);
      String? cnicBackUrl = await uploadToCloudinary(_cnicBack!);
      String? licenseUrl = await uploadToCloudinary(_licensePic!);
      String? carUrl = await uploadToCloudinary(_carPic!);

      DocumentReference docRef =
          FirebaseFirestore.instance.collection('drivers').doc();

      await docRef.set({
        'docId': docRef.id,
        'user_id': GlobalVariable.user_id,
        'cnic': _cnicController.text.trim(),
        'license': _licenseController.text.trim(),
        'vehicle': _vehicleController.text.trim(),
        'avatarUrl': avatarUrl,
        'cnicFrontUrl': cnicFrontUrl,
        'cnicBackUrl': cnicBackUrl,
        'licenseUrl': licenseUrl,
        'carPhotoUrl': carUrl,
        'user_type': 'unverify',
        'timestamp': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Driver Info Added')),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => KdriverDashboardscreen()),
      );
    } catch (e) {
      print('Upload Error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to upload driver info')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Driver Info', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Text("Driver Verification Info",
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 24)),
                const SizedBox(height: 20),
                imagePickerTile('Upload profile photo with clear face', _avatar,
                    (f) => _avatar = f),
                inputField(
                  'Enter CNIC number',
                  _cnicController,
                  (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'CNIC is required';
                    } else if (!RegExp(r'^\d{13}$').hasMatch(value)) {
                      return 'CNIC must be exactly 13 digits';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                imagePickerTile('Upload CNIC Front photo', _cnicFront,
                    (f) => _cnicFront = f),
                imagePickerTile(
                    'Upload CNIC Back photo', _cnicBack, (f) => _cnicBack = f),
                imagePickerTile('Upload License Photo with clear face',
                    _licensePic, (f) => _licensePic = f),
                imagePickerTile('Vehicle Photo', _carPic, (f) => _carPic = f),
                const SizedBox(height: 20),
                inputField(
                  'Driver License Number',
                  _licenseController,
                  (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'License is required';
                    } else if (!RegExp(r'^[A-Z]{2,3}[- ]?\d{6,13}$')
                        .hasMatch(value)) {
                      return 'Invalid license format (e.g. LHR1234567)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                inputField(
                  'Vehicle Type',
                  _vehicleController,
                  (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Vehicle type is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: uploadData,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    minimumSize: Size(320, 50),
                  ),
                  child: Text('ADD', style: TextStyle(color: Colors.white)),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget inputField(String hint, TextEditingController controller,
      String? Function(String?) validator) {
    return Container(
      width: 350,
      child: TextFormField(
        controller: controller,
        validator: validator,
        decoration: InputDecoration(
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 18),
        ),
      ),
    );
  }

  Widget imagePickerTile(String label, File? image, Function(File) setImage) {
    return Column(
      children: [
        GestureDetector(
          onTap: () {
            showModalBottomSheet(
              context: context,
              builder: (_) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: Icon(Icons.camera_alt),
                    title: Text('Take a Photo'),
                    onTap: () {
                      Navigator.pop(context);
                      pickImage(ImageSource.camera, setImage);
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.photo),
                    title: Text('Choose from Gallery'),
                    onTap: () {
                      Navigator.pop(context);
                      pickImage(ImageSource.gallery, setImage);
                    },
                  ),
                ],
              ),
            );
          },
          child: Container(
            height: 120,
            width: 200,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(12),
              color: Colors.grey.shade200,
            ),
            child: image != null
                ? Image.file(image, fit: BoxFit.cover)
                : Center(
                    child:
                        Icon(Icons.add_a_photo, size: 30, color: Colors.grey)),
          ),
        ),
        const SizedBox(height: 8),
        Text(label,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
      ],
    );
  }
}
