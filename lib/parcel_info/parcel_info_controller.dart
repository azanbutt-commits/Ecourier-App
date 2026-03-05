import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:rcourier_service/global_variable/global_variable.dart';

class ParcelInfoController extends GetxController {
  List<File> selectedImages = [];
  final descController = TextEditingController();
  final pickupcityController = TextEditingController();
  final pickupaddressController = TextEditingController();
  final dropcityController = TextEditingController();
  final dropaddressController = TextEditingController();
  final picker = ImagePicker();

  @override
  void onInit() {
    print("*********qqqq*******");
    super.onInit();
    fetchUserAddress(GlobalVariable.user_id);
  }

  Future<String?> fetchUserAddress(String userId) async {
    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(userId)
          .get();

      if (userDoc.exists) {
        print(userDoc['address']);
        GlobalVariable.user_address = userDoc['address'];
        return userDoc['address'];
      } else {
        print('User not found');
        return null;
      }
    } catch (e) {
      print('Error fetching user address: $e');
      return null;
    }
  }

  Future<List<File>?> pickImages() async {
    final pickedFiles = await picker.pickMultiImage(imageQuality: 70);
    if (pickedFiles != null) {
      return pickedFiles.map((pickedFile) => File(pickedFile.path)).toList();
    }
    return null;
  }

  Future<List<String>> uploadImagesToCloudinary(List<File> imageFiles) async {
    const cloudName = 'dm3frosyu';
    const uploadPreset = 'courier';
    final List<String> imageUrls = [];

    for (final imageFile in imageFiles) {
      final url =
          Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
      final request = http.MultipartRequest("POST", url)
        ..fields['upload_preset'] = uploadPreset
        ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      final response = await request.send();
      final resData = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        imageUrls.add(jsonDecode(resData)['secure_url'] as String);
      } else {
        debugPrint("Cloudinary Upload Error: $resData");
      }
    }
    return imageUrls;
  }

  Future<void> submitParcel({
    required BuildContext context,
    required List<File> imageFiles,
    required String description,
    required String pickupcity,
    required String pickupaddress,
    required String dropcity,
    required String dropaddress,
    required String driver_id,
  }) async {
    final imageUrls = await uploadImagesToCloudinary(imageFiles);
    if (imageUrls.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Image upload failed")));
      return;
    }

    final parcelData = {
      "description": description,
      "pickup_address": pickupaddress,
      "pickup_city": pickupcity,
      "drop_address": dropaddress,
      "drop_city": dropcity,
      "image_urls": imageUrls,
      "user_id": GlobalVariable.user_id,
      "driver_id": driver_id,
      "created_at": Timestamp.now(),
    };

    print("***************////******************////*************");
    await FirebaseFirestore.instance.collection("parcel").add(parcelData);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Parcel and Driver info added')),
    );
    print("***************////******************////*************");
    Navigator.pop(context);
  }
}
