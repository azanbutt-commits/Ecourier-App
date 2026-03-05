import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:rcourier_service/global_variable/global_variable.dart';

class DriverParcelscreen extends StatefulWidget {
  const DriverParcelscreen({super.key});

  @override
  State<DriverParcelscreen> createState() => _DriverParcelscreenState();
}

class _DriverParcelscreenState extends State<DriverParcelscreen> {
  Stream<QuerySnapshot> getDriverParcelsStream() {
    final driverId = GlobalVariable.user_id;
    if (driverId.isEmpty) return const Stream.empty();

    return FirebaseFirestore.instance
        .collection('verify_parcel')
        .where('driver_id', isEqualTo: driverId)
        .orderBy('verified_at', descending: true)
        .snapshots();
  }

  // Calculate driver's amount (5% less than original)
  double _calculateDriverAmount(double originalAmount) {
    return originalAmount * 0.95; // 5% reduction
  }

  Future<Map<String, String>> getNames(String userId, String driverId) async {
    final userSnap =
        await FirebaseFirestore.instance.collection('Users').doc(userId).get();
    final driverSnap = await FirebaseFirestore.instance
        .collection('Users')
        .doc(driverId)
        .get();

    final userName = userSnap.data()?['name'] ?? 'Unknown User';
    final driverName = driverSnap.data()?['name'] ?? 'Unknown Driver';

    return {
      'user': userName,
      'driver': driverName,
    };
  }

  Widget _buildStatusChip(String status) {
    Color chipColor;
    switch (status.toLowerCase()) {
      case 'completed':
        chipColor = Colors.green;
        break;
      case 'in progress':
        chipColor = Colors.orange;
        break;
      case 'pending':
        chipColor = Colors.blue;
        break;
      case 'cancelled':
        chipColor = Colors.red;
        break;
      default:
        chipColor = Colors.grey;
    }

    return Chip(
      label: Text(
        status.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: chipColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Assigned Parcels',
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      backgroundColor: Colors.grey[50],
      body: StreamBuilder<QuerySnapshot>(
        stream: getDriverParcelsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_shipping,
                      size: 50, color: Colors.indigo[300]),
                  const SizedBox(height: 16),
                  Text(
                    'No assigned parcels found',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.indigo[800],
                    ),
                  ),
                ],
              ),
            );
          }

          final parcels = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: parcels.length,
            itemBuilder: (context, index) {
              final parcelData = parcels[index].data() as Map<String, dynamic>;
              final userId = parcelData['user_id'] ?? '';
              final driverId = parcelData['driver_id'] ?? '';
              final status = parcelData['status'] ?? 'Pending';
              final imageUrls = (parcelData['image_urls'] as List<dynamic>?)
                      ?.cast<String>() ??
                  [];
              final originalAmount =
                  (parcelData['amount'] as num?)?.toDouble() ?? 0.0;
              final driverAmount = _calculateDriverAmount(originalAmount);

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
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Parcel #${index + 1}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.indigo,
                                ),
                              ),
                              _buildStatusChip(status),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (imageUrls.isNotEmpty)
                            SizedBox(
                              height: 100,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: imageUrls.length,
                                itemBuilder: (context, imgIndex) {
                                  return Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        imageUrls[imgIndex],
                                        width: 100,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return Container(
                                            width: 100,
                                            color: Colors.grey[200],
                                            child:
                                                const Icon(Icons.broken_image),
                                          );
                                        },
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          const SizedBox(height: 12),
                          const Divider(),
                          _buildInfoRow('Description:',
                              parcelData['description'] ?? 'N/A'),
                          _buildInfoRow(
                              'Pickup City:', parcelData['pickup_city'] ?? ''),
                          _buildInfoRow('Pickup Address:',
                              parcelData['pickup_address'] ?? ''),
                          _buildInfoRow(
                              'Drop City:', parcelData['drop_city'] ?? ''),
                          _buildInfoRow('Drop Address:',
                              parcelData['drop_address'] ?? ''),
                          const Divider(),
                          _buildInfoRow('Distance:',
                              '${parcelData['distance'] ?? '0'} km'),
                          _buildInfoRow('Your Earnings:',
                              'Rs ${driverAmount.toStringAsFixed(2)}'),
                          _buildInfoRow('Customer:', userName),
                          if (driverName.isNotEmpty)
                            _buildInfoRow('Driver:', driverName),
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
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.indigo[700],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
