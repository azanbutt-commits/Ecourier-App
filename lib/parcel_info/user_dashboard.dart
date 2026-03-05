import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:get/get.dart';
import 'package:rcourier_service/global_variable/global_variable.dart';
import 'package:rcourier_service/parcel_info/parcel_info_controller.dart';

class UserDashboardscreen extends StatefulWidget {
  const UserDashboardscreen({super.key, required this.pickup});
  final String pickup;

  @override
  State<UserDashboardscreen> createState() => _UserDashboardscreenState();
}

class _UserDashboardscreenState extends State<UserDashboardscreen> {
  ParcelInfoController controller = Get.put(ParcelInfoController());

  Future<List<Map<String, dynamic>>> fetchVerifiedDriverData() async {
    final List<Map<String, dynamic>> driverList = [];

    QuerySnapshot driverSnapshot = await FirebaseFirestore.instance
        .collection('drivers')
        .where('user_type', isEqualTo: 'verify')
        .get();

    for (var doc in driverSnapshot.docs) {
      var driverData = doc.data() as Map<String, dynamic>;
      String? userId = driverData['user_id'];
      Map<String, dynamic>? userInfo;

      if (userId != null) {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('Users')
            .doc(userId)
            .get();
        if (userDoc.exists) {
          userInfo = userDoc.data() as Map<String, dynamic>;

          if ((userInfo['address'] as String?)?.toLowerCase().trim() ==
              GlobalVariable.user_address.toLowerCase().trim()) {
            driverList.add({
              'driver': driverData,
              'user': userInfo,
            });
          }
        }
      }
    }

    return driverList;
  }

  Future<double> getAverageRating(String driverId) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('driver_rating')
        .where('driver_id', isEqualTo: driverId)
        .get();

    if (snapshot.docs.isEmpty) return 0.0;

    double total = 0;
    for (var doc in snapshot.docs) {
      total += (doc['rating'] ?? 0).toDouble();
    }

    return total / snapshot.docs.length;
  }

  Future<bool> hasUserRated(String driverId) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('driver_rating')
        .where('user_id', isEqualTo: GlobalVariable.user_id)
        .where('driver_id', isEqualTo: driverId)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  Future<List<Map<String, dynamic>>> getTopReviews(String driverId) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('driver_rating')
        .where('driver_id', isEqualTo: driverId)
        .orderBy('timestamp', descending: true)
        .limit(3)
        .get();

    return snapshot.docs
        .map((doc) => doc.data() as Map<String, dynamic>)
        .toList();
  }

  void showRatingDialog(BuildContext context, String driverId) async {
    final alreadyRated = await hasUserRated(driverId);
    double rating = 0.0;

    if (alreadyRated) {
      final reviews = await getTopReviews(driverId);
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title:
              const Text('Top Reviews', style: TextStyle(color: Colors.indigo)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: reviews.map((review) {
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                color: Colors.indigo[50],
                child: ListTile(
                  title: RatingBarIndicator(
                    rating: review['rating']?.toDouble() ?? 0.0,
                    itemBuilder: (context, _) =>
                        const Icon(Icons.star, color: Colors.amber),
                    itemCount: 5,
                    itemSize: 20.0,
                  ),
                  subtitle: Text(review['comment'] ?? 'No comment',
                      style: const TextStyle(fontSize: 14)),
                ),
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child:
                  const Text('Close', style: TextStyle(color: Colors.indigo)),
            ),
          ],
        ),
      );
    } else {
      final commentController = TextEditingController();

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.white,
          title:
              const Text('Rate Driver', style: TextStyle(color: Colors.indigo)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RatingBar.builder(
                initialRating: rating,
                minRating: 1,
                direction: Axis.horizontal,
                allowHalfRating: false,
                itemCount: 5,
                itemBuilder: (context, _) => const Icon(
                  Icons.star,
                  color: Colors.amber,
                ),
                onRatingUpdate: (value) {
                  rating = value;
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: commentController,
                decoration: InputDecoration(
                  labelText: 'Comment',
                  labelStyle: TextStyle(color: Colors.indigo[700]),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.indigo),
                  ),
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child:
                  const Text('Cancel', style: TextStyle(color: Colors.indigo)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
              ),
              onPressed: () async {
                final comment = commentController.text;
                if (rating >= 1 && rating <= 5 && comment.isNotEmpty) {
                  await FirebaseFirestore.instance
                      .collection('driver_rating')
                      .add({
                    'user_id': GlobalVariable.user_id,
                    'driver_id': driverId,
                    'rating': rating,
                    'comment': comment,
                    'timestamp': FieldValue.serverTimestamp(),
                  });

                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Thanks for your feedback!'),
                      backgroundColor: Colors.indigo,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                }
              },
              child:
                  const Text('Submit', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'Verified Drivers',
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        elevation: 0,
      ),
      backgroundColor: Colors.grey[50],
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: fetchVerifiedDriverData(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.indigo),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.directions_car,
                      size: 50, color: Colors.indigo[300]),
                  const SizedBox(height: 16),
                  Text(
                    "No verified drivers found in your area",
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.indigo[800],
                    ),
                  ),
                ],
              ),
            );
          }

          final drivers = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: drivers.length,
            itemBuilder: (context, index) {
              final driver = drivers[index]['driver'];
              final user = drivers[index]['user'];

              return FutureBuilder<double>(
                future: getAverageRating(driver['user_id']),
                builder: (context, ratingSnapshot) {
                  final averageRating = ratingSnapshot.data ?? 0.0;

                  return Card(
                    color: Colors.white,
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 30,
                                backgroundColor: Colors.indigo[100],
                                backgroundImage: driver['avatarUrl'] != null
                                    ? NetworkImage(driver['avatarUrl'])
                                    : null,
                                child: driver['avatarUrl'] == null
                                    ? Icon(Icons.person,
                                        size: 30, color: Colors.indigo)
                                    : null,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user?['name'] ?? 'N/A',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.indigo,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${user?['address'] ?? ''}',
                                      style: TextStyle(color: Colors.grey[700]),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${user?['phoneNo'] ?? ''}',
                                      style: TextStyle(color: Colors.grey[700]),
                                    ),
                                    const Divider(height: 20),
                                    Row(
                                      children: [
                                        Icon(Icons.credit_card,
                                            size: 18, color: Colors.indigo),
                                        const SizedBox(width: 8),
                                        Text(
                                            'CNIC: ${driver['cnic'] ?? 'N/A'}'),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(Icons.directions_car,
                                            size: 18, color: Colors.indigo),
                                        const SizedBox(width: 8),
                                        Text(
                                            'Vehicle: ${driver['vehicle'] ?? 'N/A'}'),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(Icons.verified,
                                            size: 18, color: Colors.indigo),
                                        const SizedBox(width: 8),
                                        const Text('Status: Verified'),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Text(
                                          "Rating: ",
                                          style: TextStyle(
                                              color: Colors.indigo[700]),
                                        ),
                                        RatingBarIndicator(
                                          rating: averageRating,
                                          itemBuilder: (context, _) =>
                                              const Icon(Icons.star,
                                                  color: Colors.amber),
                                          itemCount: 5,
                                          itemSize: 20.0,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          averageRating.toStringAsFixed(1),
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.indigo[800]),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.indigo,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  onPressed: () {
                                    controller.submitParcel(
                                      context: context,
                                      imageFiles: controller.selectedImages,
                                      description:
                                          controller.descController.text,
                                      pickupcity:
                                          controller.pickupcityController.text,
                                      pickupaddress: controller
                                          .pickupaddressController.text,
                                      dropcity:
                                          controller.dropcityController.text,
                                      dropaddress:
                                          controller.dropaddressController.text,
                                      driver_id: driver['user_id'],
                                    );
                                  },
                                  child: const Text(
                                    'SELECT DRIVER',
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: Colors.indigo),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  onPressed: () {
                                    showRatingDialog(
                                        context, driver['user_id'] ?? '');
                                  },
                                  child: Text(
                                    'RATE/REVIEWS',
                                    style: TextStyle(color: Colors.indigo),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
