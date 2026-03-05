import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:rcourier_service/global_variable/global_variable.dart';

class UserParcelscreen extends StatefulWidget {
  const UserParcelscreen({super.key});

  @override
  State<UserParcelscreen> createState() => _UserParcelscreenState();
}

class _UserParcelscreenState extends State<UserParcelscreen> {
  Stream<QuerySnapshot> getUserParcelsStream() {
    final userId = GlobalVariable.user_id;
    if (userId == null) return const Stream.empty();

    return FirebaseFirestore.instance
        .collection('parcel')
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .snapshots();
  }

  Future<Map<String, String>> getNames(String userId, String driverId) async {
    final userSnap =
        await FirebaseFirestore.instance.collection('Users').doc(userId).get();

    final driverSnap = driverId.isNotEmpty
        ? await FirebaseFirestore.instance
            .collection('Users')
            .doc(driverId)
            .get()
        : null;

    final userName = userSnap.data()?['name'] ?? 'Unknown User';
    final driverName = driverSnap?.data()?['name'] ?? 'Driver not assigned';

    return {
      'user': userName,
      'driver': driverName,
    };
  }

  void _showImageDialog(
      BuildContext context, List<String> imageUrls, int initialIndex) {
    showGeneralDialog(
      context: context,
      pageBuilder: (context, animation, secondaryAnimation) {
        return Scaffold(
          backgroundColor: Colors.black.withOpacity(0.9),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: Center(
            child: PageView.builder(
              itemCount: imageUrls.length,
              controller: PageController(initialPage: initialIndex),
              itemBuilder: (context, index) {
                return InteractiveViewer(
                  panEnabled: true,
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Hero(
                    tag: 'image_$index',
                    child: Image.network(
                      imageUrls[index],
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
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Icon(Icons.broken_image,
                              color: Colors.white, size: 50),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.5, end: 1.0).animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.fastOutSlowIn,
              ),
            ),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 300),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.indigo,
        title: const Text(
          'Pending Parcels',
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(
          color: Colors.white,
          size: 30,
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: getUserParcelsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 50, color: Colors.green),
                  SizedBox(height: 16),
                  Text(
                    'No pending parcels found.',
                    style: TextStyle(fontSize: 18),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Please check the verified parcels section.',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          final parcels = snapshot.data!.docs;

          return ListView.builder(
            itemCount: parcels.length,
            itemBuilder: (context, index) {
              final parcelData = parcels[index].data() as Map<String, dynamic>;
              final userId = parcelData['user_id'] ?? '';
              final driverId = parcelData['driver_id'] ?? '';
              final imageUrls = (parcelData['image_urls'] as List<dynamic>?)
                      ?.cast<String>() ??
                  [];
              final hasAmount = parcelData['amount'] != null;
              final hasDistance = parcelData['distance'] != null;

              return FutureBuilder<Map<String, String>>(
                future: getNames(userId, driverId),
                builder: (context, nameSnapshot) {
                  if (!nameSnapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: LinearProgressIndicator(),
                    );
                  }

                  final userName = nameSnapshot.data!['user']!;
                  final driverName = nameSnapshot.data!['driver']!;

                  return Card(
                    color: Colors.white,
                    margin:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    elevation: 10,
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (imageUrls.isNotEmpty)
                            SizedBox(
                              height: 150,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: imageUrls.length,
                                itemBuilder: (context, imgIndex) {
                                  return GestureDetector(
                                    onTap: () => _showImageDialog(
                                        context, imageUrls, imgIndex),
                                    child: Hero(
                                      tag: 'image_$imgIndex',
                                      child: Padding(
                                        padding:
                                            const EdgeInsets.only(right: 8.0),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: Image.network(
                                            imageUrls[imgIndex],
                                            width: 150,
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                              return Container(
                                                width: 150,
                                                color: Colors.grey[200],
                                                child: const Icon(
                                                    Icons.broken_image),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          const SizedBox(height: 10),
                          Text(
                            'Description: ${parcelData['description'] ?? 'N/A'}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Divider(),
                          _buildInfoRow(
                              'Pickup City:', parcelData['pickup_city']),
                          _buildInfoRow(
                              'Pickup Address:', parcelData['pickup_address']),
                          _buildInfoRow('Drop City:', parcelData['drop_city']),
                          _buildInfoRow(
                              'Drop Address:', parcelData['drop_address']),
                          const SizedBox(height: 8),
                          _buildInfoRow(
                              'Status:', parcelData['status'] ?? 'Pending'),
                          _buildInfoRow('User:', userName),
                          _buildInfoRow('Driver:', driverName),

                          // Highlighted section for admin-added details
                          if (hasAmount || hasDistance)
                            Container(
                              padding: const EdgeInsets.all(10),
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.indigo.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.indigo.shade100,
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (hasAmount)
                                    _buildHighlightedInfoRow(
                                      'Amount:',
                                      'Rs ${parcelData['amount']}',
                                      Icons.monetization_on,
                                    ),
                                  if (hasDistance)
                                    _buildHighlightedInfoRow(
                                      'Distance:',
                                      '${parcelData['distance']} km',
                                      Icons.directions_car,
                                    ),
                                ],
                              ),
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightedInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.indigo),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.indigo.shade800,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.indigo.shade600,
            ),
          ),
        ],
      ),
    );
  }
}
