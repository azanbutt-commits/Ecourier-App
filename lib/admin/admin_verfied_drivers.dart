import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AdminVerifiedDrivers extends StatefulWidget {
  const AdminVerifiedDrivers({super.key});

  @override
  State<AdminVerifiedDrivers> createState() => _AdminVerifiedDriversState();
}

class _AdminVerifiedDriversState extends State<AdminVerifiedDrivers> {
  Future<List<Map<String, dynamic>>> fetchVerifiedDrivers() async {
    final List<Map<String, dynamic>> driverList = [];

    QuerySnapshot driverSnapshot = await FirebaseFirestore.instance
        .collection('drivers')
        .where('user_type', isEqualTo: 'verify')
        .get();

    for (var doc in driverSnapshot.docs) {
      var driverData = doc.data() as Map<String, dynamic>;
      driverData['docId'] = doc.id;

      // Get user info from Users collection
      String? userId = driverData['user_id'];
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        iconTheme: IconThemeData(
          color: Colors.white,
          size: 30,
        ),
        centerTitle: true,
        title: Text('Verified Drivers', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.indigo,
        elevation: 10,
        shadowColor: Colors.indigo.withOpacity(0.5),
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
          future: fetchVerifiedDrivers(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.indigo),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Text(
                  "No verified drivers found",
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey.shade700,
                  ),
                ),
              );
            }

            final drivers = snapshot.data!;

            return ListView.builder(
              itemCount: drivers.length,
              itemBuilder: (context, index) {
                var driver = drivers[index]['driver'];
                var user = drivers[index]['user'];

                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Card(
                    color: Colors.white,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Column(
                        children: [
                          // Profile header
                          Row(
                            children: [
                              if (driver['avatarUrl'] != null)
                                GestureDetector(
                                  onTap: () => _showImageDialog(
                                      context, driver['avatarUrl'], 'Profile'),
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
                                      'Verified Driver',
                                      style: TextStyle(
                                        color: Colors.green,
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
                          _buildDetailRow('Address', user?['address'] ?? 'N/A'),
                          _buildDetailRow(
                              'Phone', user?['phoneNo'] ?? 'Unknown'),

                          SizedBox(height: 15),

                          // Reject button only
                          SizedBox(
                            width: double.infinity,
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
                                      title: Text("Unverify Driver"),
                                      content: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                              "Please specify reason for unverifying this driver:"),
                                          SizedBox(height: 10),
                                          TextField(
                                            controller: reasonController,
                                            decoration: InputDecoration(
                                              hintText:
                                                  "Reason for unverifying...",
                                              border: OutlineInputBorder(),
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
                                              context, reasonController.text),
                                          child: Text("Unverify",
                                              style:
                                                  TextStyle(color: Colors.red)),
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
                                    'rejected_at': FieldValue.serverTimestamp(),
                                  });

                                  setState(() {});

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          "Driver unverified with reason: $rejectReason"),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              },
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.block,
                                      size: 24, color: Colors.white),
                                  SizedBox(width: 10),
                                  Text(
                                    'UNVERIFY DRIVER',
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
            child: Text(value, style: TextStyle(color: Colors.grey.shade800)),
          ),
        ],
      ),
    );
  }
}
