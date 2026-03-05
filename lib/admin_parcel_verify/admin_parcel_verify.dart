import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminParcelVerifyscreen extends StatefulWidget {
  const AdminParcelVerifyscreen({super.key});

  @override
  State<AdminParcelVerifyscreen> createState() =>
      _AdminParcelVerifyscreenState();
}

class _AdminParcelVerifyscreenState extends State<AdminParcelVerifyscreen> {
  final double ratePerKm = 20.0;
  final Map<String, TextEditingController> distanceControllers = {};
  final Map<String, FocusNode> focusNodes = {};
  final Map<String, double?> calculatedAmounts = {};

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  void _initializeControllers() async {
    final parcels = await FirebaseFirestore.instance.collection('parcel').get();
    for (var parcel in parcels.docs) {
      final parcelId = parcel.id;
      if (!distanceControllers.containsKey(parcelId)) {
        distanceControllers[parcelId] = TextEditingController();
        focusNodes[parcelId] = FocusNode();
      }
    }
  }

  @override
  void dispose() {
    distanceControllers.values.forEach((controller) => controller.dispose());
    focusNodes.values.forEach((node) => node.dispose());
    super.dispose();
  }

  Stream<QuerySnapshot> getParcelsStream() {
    return FirebaseFirestore.instance.collection('parcel').snapshots();
  }

  void _calculateAmount(String parcelId, String value) {
    final distance = double.tryParse(value);
    setState(() {
      calculatedAmounts[parcelId] =
          distance != null ? distance * ratePerKm : null;
    });
  }

  Future<void> verifyParcel(
      DocumentSnapshot parcelDoc, double distance, double amount) async {
    final data = parcelDoc.data() as Map<String, dynamic>;

    // Get images from either image_url or image_urls field
    final List<String> images = [];
    if (data['image_url'] != null) {
      if (data['image_url'] is String) {
        images.add(data['image_url']);
      } else if (data['image_url'] is List) {
        images.addAll((data['image_url'] as List).cast<String>());
      }
    }
    if (data['image_urls'] != null) {
      if (data['image_urls'] is String) {
        images.add(data['image_urls']);
      } else if (data['image_urls'] is List) {
        images.addAll((data['image_urls'] as List).cast<String>());
      }
    }

    // Add to verify_parcel collection with all images
    await FirebaseFirestore.instance.collection('verify_parcel').add({
      'description': data['description'],
      'pickup_city': data['pickup_city'],
      'pickup_address': data['pickup_address'],
      'drop_city': data['drop_city'],
      'drop_address': data['drop_address'],
      'user_id': data['user_id'],
      'driver_id': data['driver_id'] ?? '',
      'distance': distance,
      'amount': amount,
      'verified_at': Timestamp.now(),
      'images': images, // Store all images in a single array field
    });

    // Delete from original parcel collection
    await parcelDoc.reference.delete();

    // Clear the input fields after verification
    distanceControllers[parcelDoc.id]?.clear();
    calculatedAmounts.remove(parcelDoc.id);

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 60),
              SizedBox(height: 20),
              Text(
                'Parcel Verified!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.indigo,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'Rs ${amount.toStringAsFixed(2)} has been calculated',
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text('OK', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showImageDialog(
      BuildContext context, List<String> imageUrls, int initialIndex) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text("Parcel Images"),
              actions: [
                IconButton(
                  icon: Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.7,
              width: MediaQuery.of(context).size.width * 0.9,
              child: PageView.builder(
                itemCount: imageUrls.length,
                controller: PageController(initialPage: initialIndex),
                itemBuilder: (context, index) {
                  return InteractiveViewer(
                    panEnabled: true,
                    minScale: 0.5,
                    maxScale: 4.0,
                    child: CachedNetworkImage(
                      imageUrl: imageUrls[index],
                      fit: BoxFit.contain,
                      placeholder: (context, url) => Center(
                        child: CircularProgressIndicator(),
                      ),
                      errorWidget: (context, url, error) => Icon(Icons.error),
                    ),
                  );
                },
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
        centerTitle: true,
        title: Text('Verify Parcel', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.indigo,
        elevation: 10,
        shadowColor: Colors.indigo.withOpacity(0.5),
        iconTheme: IconThemeData(color: Colors.white),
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
        child: StreamBuilder<QuerySnapshot>(
          stream: getParcelsStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.indigo),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Center(
                child: Text(
                  "No parcels to verify",
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey.shade700,
                  ),
                ),
              );
            }

            final parcels = snapshot.data!.docs;

            return ListView.builder(
              padding: EdgeInsets.all(12),
              itemCount: parcels.length,
              itemBuilder: (context, index) {
                final parcel = parcels[index];
                final parcelId = parcel.id;
                final data = parcel.data() as Map<String, dynamic>;

                // Get images from both possible fields
                final List<String> images = [];
                if (data['image_url'] != null) {
                  if (data['image_url'] is String) {
                    images.add(data['image_url']);
                  } else if (data['image_url'] is List) {
                    images.addAll((data['image_url'] as List).cast<String>());
                  }
                }
                if (data['image_urls'] != null) {
                  if (data['image_urls'] is String) {
                    images.add(data['image_urls']);
                  } else if (data['image_urls'] is List) {
                    images.addAll((data['image_urls'] as List).cast<String>());
                  }
                }

                if (!distanceControllers.containsKey(parcelId)) {
                  distanceControllers[parcelId] = TextEditingController();
                  focusNodes[parcelId] = FocusNode();
                }

                final distanceController = distanceControllers[parcelId]!;
                final focusNode = focusNodes[parcelId]!;
                final amount = calculatedAmounts[parcelId];

                return _ParcelCard(
                  key: ValueKey(parcelId),
                  description: data['description'] ?? 'N/A',
                  pickupCity: data['pickup_city'] ?? 'N/A',
                  pickupAddress: data['pickup_address'] ?? 'N/A',
                  dropCity: data['drop_city'] ?? 'N/A',
                  dropAddress: data['drop_address'] ?? 'N/A',
                  images: images,
                  distanceController: distanceController,
                  focusNode: focusNode,
                  amount: amount,
                  onChanged: (value) => _calculateAmount(parcelId, value),
                  onVerify: amount != null
                      ? () => verifyParcel(
                          parcel, double.parse(distanceController.text), amount)
                      : null,
                  onImageTap: (index) =>
                      _showImageDialog(context, images, index),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _ParcelCard extends StatefulWidget {
  final String description;
  final String pickupCity;
  final String pickupAddress;
  final String dropCity;
  final String dropAddress;
  final List<String> images;
  final TextEditingController distanceController;
  final FocusNode focusNode;
  final double? amount;
  final ValueChanged<String> onChanged;
  final VoidCallback? onVerify;
  final ValueChanged<int> onImageTap;

  const _ParcelCard({
    required Key key,
    required this.description,
    required this.pickupCity,
    required this.pickupAddress,
    required this.dropCity,
    required this.dropAddress,
    required this.images,
    required this.distanceController,
    required this.focusNode,
    this.amount,
    required this.onChanged,
    this.onVerify,
    required this.onImageTap,
  }) : super(key: key);

  @override
  State<_ParcelCard> createState() => _ParcelCardState();
}

class _ParcelCardState extends State<_ParcelCard> {
  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 4,
      margin: EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Parcel information
            _buildDetailRow('Description', widget.description, bold: true),
            _buildDetailRow('Pickup City', widget.pickupCity),
            _buildDetailRow('Pickup Address', widget.pickupAddress),
            _buildDetailRow('Drop City', widget.dropCity),
            _buildDetailRow('Drop Address', widget.dropAddress),

            // Display images if available
            if (widget.images.isNotEmpty) ...[
              SizedBox(height: 12),
              Text(
                'Parcel Images:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade700,
                ),
              ),
              SizedBox(height: 8),
              SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.images.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => widget.onImageTap(index),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(
                            imageUrl: widget.images[index],
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: Colors.grey.shade200,
                              child: Center(child: CircularProgressIndicator()),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.grey.shade200,
                              child: Icon(Icons.error),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            SizedBox(height: 16),

            // Distance input
            TextField(
              controller: widget.distanceController,
              focusNode: widget.focusNode,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Enter distance (km)',
                labelStyle: TextStyle(color: Colors.indigo),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.indigo),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.indigo, width: 2),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              onChanged: widget.onChanged,
            ),

            SizedBox(height: 12),

            // Amount display
            if (widget.amount != null)
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.indigo.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.money, color: Colors.indigo),
                    SizedBox(width: 10),
                    Text(
                      'Calculated Amount:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo.shade800,
                      ),
                    ),
                    Spacer(),
                    Text(
                      'Rs ${widget.amount!.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.green.shade800,
                      ),
                    ),
                  ],
                ),
              ),

            SizedBox(height: 16),

            // Verify button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      widget.onVerify != null ? Colors.indigo : Colors.grey,
                  padding: EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 3,
                  shadowColor: Colors.indigo.withOpacity(0.3),
                ),
                onPressed: widget.onVerify,
                child: Text(
                  'VERIFY PARCEL',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool bold = false}) {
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
            child: Text(value,
                style: TextStyle(
                  color: Colors.grey.shade800,
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                )),
          ),
        ],
      ),
    );
  }
}
