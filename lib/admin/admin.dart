import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rcourier_service/admin/admin_payment_requests.dart';
import 'package:rcourier_service/admin/admin_verfied_drivers.dart';
import 'package:rcourier_service/admin_parcel_verify/admin_parcel_verify.dart';

import 'admin_verified_parcels.dart';

class Admin extends StatefulWidget {
  const Admin({super.key});

  @override
  State<Admin> createState() => _AdminState();
}

class _AdminState extends State<Admin> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _currentUser = _auth.currentUser;
  }

  Future<List<Map<String, dynamic>>> fetchDriverData() async {
    final List<Map<String, dynamic>> driverList = [];

    QuerySnapshot driverSnapshot =
        await FirebaseFirestore.instance.collection('drivers').get();

    for (var doc in driverSnapshot.docs) {
      var driverData = doc.data() as Map<String, dynamic>;
      driverData['docId'] = doc.id; // Make sure to include document ID

      // Match user info (like address) from Users collection using userId
      String? userId = driverData['user_id']; // make sure this key exists

      Map<String, dynamic>? userInfo;

      if (userId != null) {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('Users')
            .doc(userId)
            .get();

        if (userDoc.exists) {
          userInfo = userDoc.data() as Map<String, dynamic>;
        }
      }

      driverList.add({
        'driver': driverData,
        'user': userInfo,
      });
    }

    return driverList;
  }

  void _showImageDialog(BuildContext context, String imageUrl, String title) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.all(20),
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 20,
                    spreadRadius: 2,
                  )
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: InteractiveViewer(
                  panEnabled: true,
                  minScale: 0.5,
                  maxScale: 3.0,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.grey[200],
                      child: Icon(Icons.error, color: Colors.red),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.close, color: Colors.white),
                ),
              ),
            ),
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    title,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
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
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _auth.signOut();
      if (mounted) {
        Navigator.pop(context); // Close the drawer
        Navigator.pop(context); // Close the drawer
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        iconTheme: IconThemeData(
          color: Colors.white,
          size: 30,
        ),
        centerTitle: true,
        title: Text('Admin Panel', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.indigo,
        elevation: 10,
        shadowColor: Colors.indigo.withOpacity(0.5),
        actions: [
          IconButton(
            icon: Icon(Icons.local_shipping, color: Colors.white),
            onPressed: () {
              Get.to(() => AdminParcelVerifyscreen(),
                  transition: Transition.rightToLeftWithFade);
            },
          ),
        ],
      ),
      drawer: Drawer(
        width: MediaQuery.of(context).size.width * 0.7,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.indigo,
                Colors.indigoAccent,
              ],
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    DrawerHeader(
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.white24, width: 1),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundColor: Colors.white,
                            child: _currentUser?.photoURL != null
                                ? ClipOval(
                                    child: Image.network(
                                      _currentUser!.photoURL!,
                                      width: 76,
                                      height: 76,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : const Icon(
                                    Icons.admin_panel_settings,
                                    size: 40,
                                    color: Colors.indigo,
                                  ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _currentUser?.displayName ?? 'Admin',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.dashboard, color: Colors.white),
                      title: const Text(
                        'Admin Dashboard',
                        style: TextStyle(color: Colors.white),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                      },
                    ),

                    const Divider(color: Colors.white24, height: 1),
                    // New Verified Parcels Button
                    ListTile(
                      leading: const Icon(Icons.verified, color: Colors.white),
                      title: const Text(
                        'Verified Parcels',
                        style: TextStyle(color: Colors.white),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        // Navigate to verified parcels screen
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AdminVerifiedParcels(),
                          ),
                        );
                      },
                    ),
                    const Divider(color: Colors.white24, height: 1),
                    // New Verified Drivers Button
                    ListTile(
                      leading:
                          const Icon(Icons.people_alt, color: Colors.white),
                      title: const Text(
                        'Verified Drivers',
                        style: TextStyle(color: Colors.white),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        // Navigate to verified drivers screen
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AdminVerifiedDrivers(),
                          ),
                        );
                      },
                    ),
                    const Divider(color: Colors.white24, height: 1),
                    ListTile(
                      leading:
                          const Icon(Icons.credit_card, color: Colors.white),
                      title: const Text(
                        'Manage Request',
                        style: TextStyle(color: Colors.white),
                      ),
                      onTap: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    AdminPaymentRequestsScreen()));
                      },
                    ),
                    const Divider(color: Colors.white24, height: 1),
                    ListTile(
                      leading: const Icon(Icons.logout, color: Colors.white),
                      title: const Text(
                        'Logout',
                        style: TextStyle(color: Colors.white),
                      ),
                      onTap: () => _logout(context),
                    ),
                  ],
                ),
              ),
              // Version info at bottom
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'App Version 1.0.0',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.indigo.shade50,
              Colors.white,
            ],
          ),
        ),
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: fetchDriverData(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.indigo),
                ),
              );
            }
            final drivers = snapshot.data!;

            if (drivers
                    .where(
                        (driver) => driver['driver']['user_type'] != 'verify')
                    .length ==
                0) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 80,
                      color: Colors.indigo.withOpacity(0.5),
                    ),
                    SizedBox(height: 20),
                    Text(
                      "No drivers available for verification",
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "All drivers are currently verified",
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              itemCount: drivers
                  .where((driver) => driver['driver']['user_type'] != 'verify')
                  .length,
              itemBuilder: (context, index) {
                // Filter only unverified drivers
                var unverifiedDrivers = drivers
                    .where(
                        (driver) => driver['driver']['user_type'] != 'verify')
                    .toList();
                var driver = unverifiedDrivers[index]['driver'];
                var user = unverifiedDrivers[index]['user'];

                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Card(
                    color: Colors.white,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: () {},
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Column(
                          children: [
                            // Profile header
                            Row(
                              children: [
                                if (driver['avatarUrl'] != null)
                                  GestureDetector(
                                    onTap: () => _showImageDialog(context,
                                        driver['avatarUrl'], 'Profile'),
                                    child: Hero(
                                      tag: 'profile_${driver['docId']}',
                                      child: CircleAvatar(
                                        radius: 30,
                                        backgroundImage:
                                            NetworkImage(driver['avatarUrl']),
                                      ),
                                    ),
                                  )
                                else
                                  CircleAvatar(
                                    radius: 30,
                                    backgroundColor: Colors.indigo.shade100,
                                    child: Icon(Icons.person,
                                        size: 30, color: Colors.indigo),
                                  ),
                                SizedBox(width: 15),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user?['name'] ?? 'Unknown',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'Unverified Driver',
                                        style: TextStyle(
                                          color: Colors.orange,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 15),

                            // Document images grid
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: NeverScrollableScrollPhysics(),
                              childAspectRatio: 1.5,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              children: [
                                _buildDocumentTile(
                                  context,
                                  driver['cnicFrontUrl'],
                                  'CNIC Front',
                                  'cnic_front_${driver['docId']}',
                                ),
                                _buildDocumentTile(
                                  context,
                                  driver['cnicBackUrl'],
                                  'CNIC Back',
                                  'cnic_back_${driver['docId']}',
                                ),
                                _buildDocumentTile(
                                  context,
                                  driver['licenseUrl'],
                                  'License',
                                  'license_${driver['docId']}',
                                ),
                                _buildDocumentTile(
                                  context,
                                  driver['carPhotoUrl'],
                                  'Vehicle',
                                  'vehicle_${driver['docId']}',
                                ),
                              ],
                            ),
                            SizedBox(height: 15),

                            // Driver details
                            _buildDetailRow('CNIC', driver['cnic'] ?? 'N/A'),
                            _buildDetailRow(
                                'License No', driver['license'] ?? 'N/A'),
                            _buildDetailRow(
                                'Vehicle', driver['vehicle'] ?? 'N/A'),
                            _buildDetailRow(
                                'Address', user?['address'] ?? 'N/A'),
                            _buildDetailRow(
                                'Phone', user?['phoneNo'] ?? 'Unknown'),

                            SizedBox(height: 15),

                            // Verification buttons
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                // Verify Button - Larger and more prominent
                                SizedBox(
                                  width: MediaQuery.of(context).size.width *
                                      0.35, // 35% of screen width
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green.shade600,
                                      padding: EdgeInsets.symmetric(
                                          vertical: 16, horizontal: 8),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 4,
                                      shadowColor:
                                          Colors.green.withOpacity(0.4),
                                    ),
                                    onPressed: () async {
                                      // Show confirmation dialog
                                      bool confirm = await showDialog(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          backgroundColor: Colors.white,
                                          title: Text("Confirm Verification"),
                                          content: Text(
                                              "Are you sure you want to verify this driver?"),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context, false),
                                              child: Text("Cancel"),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context, true),
                                              child: Text("Verify",
                                                  style: TextStyle(
                                                      color: Colors.green)),
                                            ),
                                          ],
                                        ),
                                      );

                                      if (confirm == true) {
                                        await FirebaseFirestore.instance
                                            .collection('drivers')
                                            .doc(driver['docId'])
                                            .update({'user_type': 'verify'});

                                        setState(() {
                                          drivers.removeWhere((d) =>
                                              d['driver']['docId'] ==
                                              driver['docId']);
                                        });

                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                                "Driver verified successfully!"),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                      }
                                    },
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.verified_user,
                                            size: 24, color: Colors.white),
                                        SizedBox(width: 10),
                                        Text(
                                          'APPROVE',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                // Reject Button - Equally prominent but distinct
                                SizedBox(
                                  width: MediaQuery.of(context).size.width *
                                      0.35, // 35% of screen width
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red.shade600,
                                      padding: EdgeInsets.symmetric(
                                          vertical: 16, horizontal: 8),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 4,
                                      shadowColor: Colors.red.withOpacity(0.4),
                                    ),
                                    onPressed: () async {
                                      // Show confirmation dialog with reason input
                                      String? rejectReason = await showDialog(
                                        context: context,
                                        builder: (context) {
                                          final reasonController =
                                              TextEditingController();
                                          return AlertDialog(
                                            backgroundColor: Colors.white,
                                            title: Text("Reject Driver"),
                                            content: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                    "Please specify reason for rejection:"),
                                                SizedBox(height: 10),
                                                TextField(
                                                  controller: reasonController,
                                                  decoration: InputDecoration(
                                                    hintText:
                                                        "Reason for rejection...",
                                                    border:
                                                        OutlineInputBorder(),
                                                  ),
                                                  maxLines: 3,
                                                ),
                                              ],
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(context),
                                                child: Text("Cancel"),
                                              ),
                                              TextButton(
                                                onPressed: () => Navigator.pop(
                                                    context,
                                                    reasonController.text),
                                                child: Text("Reject",
                                                    style: TextStyle(
                                                        color: Colors.red)),
                                              ),
                                            ],
                                          );
                                        },
                                      );

                                      if (rejectReason != null &&
                                          rejectReason.isNotEmpty) {
                                        await FirebaseFirestore.instance
                                            .collection('drivers')
                                            .doc(driver['docId'])
                                            .update({
                                          'user_type': 'rejected',
                                          'rejection_reason': rejectReason,
                                          'rejected_at':
                                              FieldValue.serverTimestamp(),
                                        });

                                        setState(() {
                                          drivers.removeWhere((d) =>
                                              d['driver']['docId'] ==
                                              driver['docId']);
                                        });

                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                                "Driver rejected with reason: $rejectReason"),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    },
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.block,
                                            size: 24, color: Colors.white),
                                        SizedBox(width: 10),
                                        Text(
                                          'REJECT',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildDocumentTile(
      BuildContext context, String? imageUrl, String title, String heroTag) {
    return GestureDetector(
      onTap: imageUrl != null
          ? () => _showImageDialog(context, imageUrl, title)
          : null,
      child: Card(
        color: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (imageUrl != null)
              Hero(
                tag: heroTag,
                child: ClipRRect(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(10),
                    topRight: Radius.circular(10),
                  ),
                  child: Image.network(
                    imageUrl,
                    height: 70,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        height: 70,
                        child: Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                                : null,
                            strokeWidth: 2,
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 70,
                      color: Colors.grey[200],
                      child: Center(
                        child: Icon(Icons.error, color: Colors.red),
                      ),
                    ),
                  ),
                ),
              )
            else
              Container(
                height: 70,
                color: Colors.grey[200],
                child: Center(
                  child: Icon(Icons.image_not_supported,
                      color: Colors.grey, size: 30),
                ),
              ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Colors.grey.shade800),
            ),
          ),
        ],
      ),
    );
  }
}
