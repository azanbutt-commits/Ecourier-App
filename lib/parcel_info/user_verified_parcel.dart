import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:rcourier_service/global_variable/global_variable.dart';

import '../chat_screen.dart';

class UserVerifiedParcelsScreen extends StatefulWidget {
  const UserVerifiedParcelsScreen({super.key});

  @override
  State<UserVerifiedParcelsScreen> createState() =>
      _UserVerifiedParcelsScreenState();
}

class _UserVerifiedParcelsScreenState extends State<UserVerifiedParcelsScreen> {
  final ImagePicker _picker = ImagePicker();
  File? _receiptImage;
  bool _isUploading = false;
  String? _processingParcelId;

  Stream<QuerySnapshot> getVerifiedParcelsStream() {
    final userId = GlobalVariable.user_id;
    if (userId == null) return const Stream.empty();

    return FirebaseFirestore.instance
        .collection('verify_parcel')
        .where('user_id', isEqualTo: userId)
        .orderBy('verified_at', descending: true)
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
    GlobalVariable.userName = userName;
    final driverName = driverSnap?.data()?['name'] ?? 'Driver not assigned';

    return {
      'user': userName,
      'driver': driverName,
    };
  }

  Future<void> _pickReceiptImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _receiptImage = File(pickedFile.path);
      });
    }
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

  Future<void> _submitPayment(String parcelId, double amount) async {
    if (_receiptImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload payment receipt')),
      );
      return;
    }

    setState(() {
      _isUploading = true;
      _processingParcelId = parcelId;
    });

    try {
      // 1. Upload receipt image to Cloudinary
      final receiptUrls = await uploadImagesToCloudinary([_receiptImage!]);
      if (receiptUrls.isEmpty) throw Exception('Failed to upload receipt');

      // 2. Get parcel data to access driver_id
      final parcelDoc = await FirebaseFirestore.instance
          .collection('verify_parcel')
          .doc(parcelId)
          .get();

      final parcelData = parcelDoc.data() as Map<String, dynamic>;
      final driverId = parcelData['driver_id'] ?? '';
      if (driverId.isEmpty) throw Exception('Driver ID not found');

      // 3. Calculate driver's share (90% of amount)
      final driverShare = amount * 0.9;

      // 4. Update Firestore in a batch to ensure atomic operation
      final batch = FirebaseFirestore.instance.batch();

      // Update parcel payment status
      final parcelRef =
          FirebaseFirestore.instance.collection('verify_parcel').doc(parcelId);

      batch.update(parcelRef, {
        'user_paid': true,
        'user_receipt_url': receiptUrls.first,
        'payment_date': FieldValue.serverTimestamp(),
      });

      // Add to driver's wallet
      final walletRef = FirebaseFirestore.instance
          .collection('driver_wallets')
          .doc(driverId)
          .collection('transactions')
          .doc(); // Auto-generated ID

      batch.set(walletRef, {
        'amount': driverShare,
        'parcel_id': parcelId,
        'timestamp': FieldValue.serverTimestamp(),
        'type': 'credit',
        'status': 'pending',
      });

      // Update driver's wallet balance
      final driverWalletRef =
          FirebaseFirestore.instance.collection('driver_wallets').doc(driverId);

      batch.set(
          driverWalletRef,
          {
            'balance': FieldValue.increment(driverShare),
            'last_updated': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true));

      // Commit the batch
      await batch.commit();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment submitted successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error submitting payment: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isUploading = false;
        _processingParcelId = null;
        _receiptImage = null;
      });
    }
  }

  void _showPaymentDialog(String parcelId, double amount) {
    //TODO: change number accordingly
    final randomRef = 'Number: 03012985335';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Complete Payment'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.mobile_friendly, size: 50, color: Colors.green),
              const SizedBox(height: 16),
              Text(
                'Amount to Pay: Rs ${amount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Reference: $randomRef',
                style: TextStyle(
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Please pay via EasyPaisa and upload receipt below',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              if (_receiptImage != null)
                Column(
                  children: [
                    Image.file(
                      _receiptImage!,
                      height: 100,
                      width: 100,
                      fit: BoxFit.cover,
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _pickReceiptImage,
                      child: const Text('Change Receipt'),
                    ),
                  ],
                )
              else
                ElevatedButton.icon(
                  onPressed: _pickReceiptImage,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Upload Receipt'),
                ),
              if (_isUploading && _processingParcelId == parcelId)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: CircularProgressIndicator(),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            onPressed:
                _isUploading ? null : () => _submitPayment(parcelId, amount),
            child: const Text(
              'Submit Payment',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.indigo,
        title: const Text(
          'Verified Parcels',
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(
          color: Colors.white,
          size: 30,
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: getVerifiedParcelsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No verified parcels found.'));
          }

          final parcels = snapshot.data!.docs;

          return ListView.builder(
            itemCount: parcels.length,
            itemBuilder: (context, index) {
              final parcelDoc = parcels[index];
              final parcelData = parcelDoc.data() as Map<String, dynamic>;
              final userId = parcelData['user_id'] ?? '';
              final driverId = parcelData['driver_id'] ?? '';
              final verifiedAt =
                  (parcelData['verified_at'] as Timestamp).toDate();
              final amount = (parcelData['amount'] ?? 0).toDouble();
              final isPaid = parcelData['user_paid'] ?? false;
              final isProcessing = _processingParcelId == parcelDoc.id;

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
                          // Verification status and timestamp
                          Row(
                            children: [
                              Icon(Icons.verified, color: Colors.green),
                              const SizedBox(width: 8),
                              Text(
                                'Verified',
                                style: TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'Verified on: ${DateFormat('MMM dd, yyyy').format(verifiedAt)}',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Divider(),
                          Text(
                            'Description: ${parcelData['description'] ?? 'N/A'}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildInfoRow(
                              'Pickup City:', parcelData['pickup_city']),
                          _buildInfoRow(
                              'Pickup Address:', parcelData['pickup_address']),
                          _buildInfoRow('Drop City:', parcelData['drop_city']),
                          _buildInfoRow(
                              'Drop Address:', parcelData['drop_address']),
                          const SizedBox(height: 8),
                          _buildInfoRow('User:', userName),
                          _buildInfoRow('Driver:', driverName),

                          // Payment information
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
                                _buildHighlightedInfoRow(
                                  'Amount:',
                                  'Rs ${amount.toStringAsFixed(2)}',
                                  Icons.monetization_on,
                                ),
                                _buildHighlightedInfoRow(
                                  'Distance:',
                                  '${parcelData['distance'] ?? '0'} km',
                                  Icons.directions_car,
                                ),
                                if (isPaid)
                                  _buildHighlightedInfoRow(
                                    'Payment Status:',
                                    'Paid',
                                    Icons.check_circle,
                                    color: Colors.green,
                                  )
                                else
                                  _buildHighlightedInfoRow(
                                    'Payment Status:',
                                    'Pending',
                                    Icons.pending,
                                    color: Colors.orange,
                                  ),
                              ],
                            ),
                          ),

                          // Action buttons
                          Row(
                            children: [
                              Expanded(
                                child: isProcessing
                                    ? const Center(
                                        child: CircularProgressIndicator(),
                                      )
                                    : ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: isPaid
                                              ? Colors.grey
                                              : Colors.green,
                                        ),
                                        onPressed: isPaid
                                            ? null
                                            : () => _showPaymentDialog(
                                                parcelDoc.id, amount),
                                        icon: const Icon(Icons.payment,
                                            color: Colors.white),
                                        label: const Text(
                                          'Pay Now',
                                          style: TextStyle(color: Colors.white),
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => ChatScreen(
                                          otherUserId: driverId,
                                          otherUserName: driverName,
                                          isDriver: true,
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.chat),
                                  label: const Text('Chat'),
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

  Widget _buildHighlightedInfoRow(
    String label,
    String value,
    IconData icon, {
    Color color = Colors.indigo,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
