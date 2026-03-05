import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rcourier_service/driver_dashboard/kdriver_dashboard.dart';
import 'package:rcourier_service/global_variable/global_variable.dart';
import 'package:rcourier_service/parcel_info/parcel_info_controller.dart';
import 'package:rcourier_service/parcel_info/user_dashboard.dart';
import 'package:rcourier_service/parcel_info/user_parcel.dart';
import 'package:rcourier_service/parcel_info/user_verified_parcel.dart';

import '../driver_info/driver_info.dart';

class ParcelInfoscreen extends StatefulWidget {
  const ParcelInfoscreen({super.key});

  @override
  State<ParcelInfoscreen> createState() => _ParcelInfoscreenState();
}

class _ParcelInfoscreenState extends State<ParcelInfoscreen> {
  ParcelInfoController controller = Get.put(ParcelInfoController());
  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? _currentUser;

  final List<String> _cities = ['Rawalpindi', 'Islamabad'];
  String? _selectedPickupCity;
  String? _selectedDropCity;
  bool _isLoading = false;

  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _currentUser = _auth.currentUser;
    _selectedPickupCity = _cities.first;
    _selectedDropCity = _cities.first;
  }

  Widget _buildCityDropdown(
      String label, String? selectedValue, Function(String?) onChanged) {
    return DropdownButtonFormField<String>(
      value: selectedValue,
      decoration: InputDecoration(
        fillColor: Colors.white,
        labelText: label,
        labelStyle: TextStyle(color: Colors.indigo[700]),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.indigo, width: 2),
        ),
      ),
      validator: (value) =>
          value == null || value.isEmpty ? 'Please select a city' : null,
      dropdownColor: Colors.white,
      items: _cities.map((String city) {
        return DropdownMenuItem<String>(
          value: city,
          child: Text(city),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }

  String? _validateDescription(String? value) {
    if (value == null || value.isEmpty) return 'Description is required';
    if (value.length < 25) return 'Must be at least 25 characters';
    if (!RegExp(r'^[a-zA-Z0-9,\s]+$').hasMatch(value)) {
      return 'Only letters, numbers, commas, and spaces allowed';
    }
    return null;
  }

  String? _validateAddress(String? value) {
    if (value == null || value.isEmpty) return 'Address is required';
    if (value.length < 20) return 'Must be at least 20 characters';
    if (!RegExp(r'^[a-zA-Z0-9,\s]+$').hasMatch(value)) {
      return 'Only letters, numbers, commas, and spaces allowed';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parcel Information',
            style: TextStyle(color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: Icon(Icons.directions_car),
            onPressed: () => _showConfirmationDialog(context),
            tooltip: 'Switch to driver mode',
          ),
          IconButton(
            icon: const Icon(Icons.local_shipping, color: Colors.white),
            onPressed: () => Get.to(() => const UserParcelscreen()),
          ),
        ],
      ),
      drawer: _buildDrawer(context),
      backgroundColor: Colors.grey[50],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Text('Add Parcel Details',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo[800])),
              const SizedBox(height: 16),
              _buildImageGrid(),
              const SizedBox(height: 20),
              TextFormField(
                controller: controller.descController,
                decoration: _inputDecoration("Parcel Description"),
                validator: _validateDescription,
              ),
              const SizedBox(height: 12),
              _buildCityDropdown("Pickup City", _selectedPickupCity, (value) {
                setState(() {
                  GlobalVariable.user_address = value!;
                  _selectedPickupCity = value;
                  controller.pickupcityController.text = value;
                });
              }),
              const SizedBox(height: 12),
              TextFormField(
                controller: controller.pickupaddressController,
                decoration: _inputDecoration("Pickup Address"),
                validator: _validateAddress,
              ),
              const SizedBox(height: 12),
              _buildCityDropdown("Drop City", _selectedDropCity, (value) {
                setState(() {
                  _selectedDropCity = value;
                  controller.dropcityController.text = value!;
                });
              }),
              const SizedBox(height: 12),
              TextFormField(
                controller: controller.dropaddressController,
                decoration: _inputDecoration("Drop Address"),
                validator: _validateAddress,
              ),
              const SizedBox(height: 24),
              _isLoading
                  ? const CircularProgressIndicator()
                  : SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          elevation: 3,
                        ),
                        onPressed: () async {
                          if (!_formKey.currentState!.validate() ||
                              controller.selectedImages.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    "Please complete all fields and upload at least one image"),
                                backgroundColor: Colors.red[400],
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                            );
                            return;
                          }

                          setState(() => _isLoading = true);
                          Get.to(() => UserDashboardscreen(
                              pickup: _selectedPickupCity ?? ''));
                          setState(() => _isLoading = false);
                        },
                        child: const Text("SUBMIT PARCEL",
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.indigo[700]),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.indigo, width: 2),
      ),
    );
  }

  Widget _buildImageGrid() {
    return GestureDetector(
      onTap: () async {
        final images = await controller.pickImages();
        if (images != null) {
          setState(() {
            controller.selectedImages = images;
          });
        }
      },
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.indigo.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: controller.selectedImages.isNotEmpty
            ? GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 4,
                  mainAxisSpacing: 4,
                ),
                itemCount: controller.selectedImages.length,
                itemBuilder: (context, index) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(controller.selectedImages[index],
                      fit: BoxFit.cover),
                ),
              )
            : Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                    color: Colors.indigo[50],
                    borderRadius: BorderRadius.circular(12)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo,
                        size: 50, color: Colors.indigo[300]),
                    const SizedBox(height: 8),
                    Text('Tap to add parcel photos',
                        style:
                            TextStyle(color: Colors.indigo[700], fontSize: 16)),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      width: MediaQuery.of(context).size.width * 0.7,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.indigo, Colors.indigoAccent],
          ),
        ),
        child: Column(
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                  border: Border(
                      bottom: BorderSide(color: Colors.white24, width: 1))),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.white,
                    child: _currentUser?.photoURL != null
                        ? ClipOval(
                            child: Image.network(_currentUser!.photoURL!,
                                width: 76, height: 76, fit: BoxFit.cover))
                        : const Icon(Icons.person,
                            size: 40, color: Colors.indigo),
                  ),
                  const SizedBox(height: 10),
                  Text(_currentUser?.displayName ?? 'User',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.verified, color: Colors.white),
              title: const Text('Verified Parcels',
                  style: TextStyle(color: Colors.white)),
              onTap: () => Get.to(() => UserVerifiedParcelsScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.credit_card, color: Colors.white),
              title: const Text('Buy Subscription',
                  style: TextStyle(color: Colors.white)),
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Subscription coming soon!'))),
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.white),
              title:
                  const Text('Logout', style: TextStyle(color: Colors.white)),
              onTap: () => _logout(context),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('App Version 1.0.0',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.6), fontSize: 12)),
            )
          ],
        ),
      ),
    );
  }

  void _showConfirmationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Switch to Driver Mode?'),
          content: Text('Do you want to switch to driver mode?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('Back')),
            TextButton(
              onPressed: () async {
                QuerySnapshot driverSnapshot = await FirebaseFirestore.instance
                    .collection('drivers')
                    .where('user_id', isEqualTo: GlobalVariable.user_id)
                    .limit(1)
                    .get();

                if (driverSnapshot.docs.isNotEmpty) {
                  var driverData =
                      driverSnapshot.docs.first.data() as Map<String, dynamic>;
                  String status = driverData['user_type'] ?? 'unverify';
                  if (status == 'verify') {
                    Get.snackbar(
                        "Access Granted", "User exists and is verified.",
                        backgroundColor: Colors.green, colorText: Colors.white);
                    Get.to(() => KdriverDashboardscreen());
                  } else {
                    Get.snackbar("Pending Verification",
                        "User exists but is not verified.",
                        backgroundColor: Colors.orange,
                        colorText: Colors.white);
                  }
                } else {
                  Get.snackbar("Driver Info Missing",
                      "User does not have driver info yet.",
                      backgroundColor: Colors.red, colorText: Colors.white);
                  Get.off(() => DriverInfoscreen());
                }
              },
              child: Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _logout(BuildContext context) async {
    bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Logout', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      await _auth.signOut();
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }
}
