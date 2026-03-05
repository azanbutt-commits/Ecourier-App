import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AdminVerifiedParcels extends StatefulWidget {
  const AdminVerifiedParcels({super.key});

  @override
  State<AdminVerifiedParcels> createState() => _AdminVerifiedParcelsState();
}

class _AdminVerifiedParcelsState extends State<AdminVerifiedParcels> {
  final currencyFormat = NumberFormat.currency(
    symbol: 'Rs ',
    decimalDigits: 2,
  );

  Stream<QuerySnapshot> getVerifiedParcelsStream() {
    return FirebaseFirestore.instance
        .collection('verify_parcel')
        .orderBy('verified_at', descending: true)
        .snapshots();
  }

  Future<void> unverifyParcel(DocumentSnapshot parcelDoc) async {
    final data = parcelDoc.data() as Map<String, dynamic>;

    // Show confirmation dialog
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Unverify Parcel"),
        content: const Text("Are you sure you want to unverify this parcel?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Unverify", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      // Move back to parcels collection
      await FirebaseFirestore.instance.collection('parcel').add({
        'description': data['description'],
        'pickup_city': data['pickup_city'],
        'pickup_address': data['pickup_address'],
        'drop_city': data['drop_city'],
        'drop_address': data['drop_address'],
        'user_id': data['user_id'],
        'driver_id': data['driver_id'] ?? '',
      });

      // Delete from verified collection
      await parcelDoc.reference.delete();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Parcel unverified successfully"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> rejectPayment(DocumentSnapshot parcelDoc) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Reject Payment"),
        content: const Text("Are you sure you want to reject this payment?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Reject", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await parcelDoc.reference.update({
        'user_paid': false,
        'payment_rejected': true,
        'payment_rejected_at': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Payment rejected successfully"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showReceiptImage(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: const Text("Payment Receipt"),
              actions: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Expanded(
              child: InteractiveViewer(
                panEnabled: true,
                minScale: 0.5,
                maxScale: 4.0,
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
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Icon(Icons.broken_image, size: 50),
                    );
                  },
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
        centerTitle: true,
        title: const Text('Verified Parcels',
            style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.indigo,
        elevation: 10,
        shadowColor: Colors.indigo.withOpacity(0.5),
        iconTheme: const IconThemeData(color: Colors.white),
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
          stream: getVerifiedParcelsStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(Colors.indigo),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.inventory_outlined,
                      size: 80,
                      color: Colors.indigo.withOpacity(0.5),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      "No verified parcels found",
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey.shade700,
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
                final parcel = parcels[index];
                final data = parcel.data() as Map<String, dynamic>;
                final verifiedAt = (data['verified_at'] as Timestamp).toDate();
                final isPaid = data['user_paid'] ?? false;
                final receiptUrl = data['user_receipt_url'] ?? '';

                return _VerifiedParcelCard(
                  key: ValueKey(parcel.id),
                  description: data['description'] ?? 'N/A',
                  pickupCity: data['pickup_city'] ?? 'N/A',
                  pickupAddress: data['pickup_address'] ?? 'N/A',
                  dropCity: data['drop_city'] ?? 'N/A',
                  dropAddress: data['drop_address'] ?? 'N/A',
                  distance: data['distance']?.toDouble() ?? 0.0,
                  amount: data['amount']?.toDouble() ?? 0.0,
                  verifiedAt: verifiedAt,
                  isPaid: isPaid,
                  receiptUrl: receiptUrl,
                  onUnverify: () => unverifyParcel(parcel),
                  onRejectPayment: isPaid ? () => rejectPayment(parcel) : null,
                  onViewReceipt: receiptUrl.isNotEmpty
                      ? () => _showReceiptImage(context, receiptUrl)
                      : null,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _VerifiedParcelCard extends StatelessWidget {
  final String description;
  final String pickupCity;
  final String pickupAddress;
  final String dropCity;
  final String dropAddress;
  final double distance;
  final double amount;
  final DateTime verifiedAt;
  final bool isPaid;
  final String receiptUrl;
  final VoidCallback onUnverify;
  final VoidCallback? onRejectPayment;
  final VoidCallback? onViewReceipt;

  const _VerifiedParcelCard({
    required Key key,
    required this.description,
    required this.pickupCity,
    required this.pickupAddress,
    required this.dropCity,
    required this.dropAddress,
    required this.distance,
    required this.amount,
    required this.verifiedAt,
    required this.isPaid,
    required this.receiptUrl,
    required this.onUnverify,
    this.onRejectPayment,
    this.onViewReceipt,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      symbol: 'Rs ',
      decimalDigits: 2,
    );

    return Card(
      color: Colors.white,
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with verification status
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.green.shade100,
                  child: Icon(Icons.verified, color: Colors.green, size: 20),
                ),
                const SizedBox(width: 10),
                Text(
                  'Verified Parcel',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                Text(
                  DateFormat('MMM dd, yyyy').format(verifiedAt),
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Parcel information
            _buildDetailRow('Description', description, bold: true),
            _buildDetailRow('Pickup City', pickupCity),
            _buildDetailRow('Pickup Address', pickupAddress),
            _buildDetailRow('Drop City', dropCity),
            _buildDetailRow('Drop Address', dropAddress),
            const SizedBox(height: 12),

            // Payment information
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.indigo.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  _buildPaymentRow(
                      'Distance', '${distance.toStringAsFixed(1)} km'),
                  const SizedBox(height: 8),
                  _buildPaymentRow('Amount', currencyFormat.format(amount)),
                  const SizedBox(height: 8),
                  _buildPaymentStatusRow(),
                  if (isPaid && receiptUrl.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _buildReceiptViewButton(),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Action buttons
            Row(
              children: [
                // Unverify Button
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.undo, size: 20),
                    label: const Text('Unverify'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      side: BorderSide(color: Colors.red.shade700),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: onUnverify,
                  ),
                ),

                if (onRejectPayment != null) ...[
                  const SizedBox(width: 12),

                  // Reject Payment Button
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.payment, size: 20),
                      label: const Text('Reject Payment'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange.shade700,
                        side: BorderSide(color: Colors.orange.shade700),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: onRejectPayment,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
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
              style: TextStyle(
                color: Colors.grey.shade800,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentRow(String label, String value) {
    return Row(
      children: [
        Text(
          '$label: ',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.indigo.shade800,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.indigo.shade800,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentStatusRow() {
    return Row(
      children: [
        const Text(
          'Payment: ',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.indigo,
          ),
        ),
        const Spacer(),
        if (isPaid) ...[
          const Icon(Icons.check_circle, color: Colors.green, size: 20),
          const SizedBox(width: 4),
          Text(
            'Paid',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.green.shade800,
            ),
          ),
        ] else ...[
          const Icon(Icons.pending, color: Colors.orange, size: 20),
          const SizedBox(width: 4),
          Text(
            'Pending',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.orange.shade800,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildReceiptViewButton() {
    return OutlinedButton.icon(
      icon: const Icon(Icons.receipt, size: 16),
      label: const Text('View Receipt'),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.indigo,
        side: BorderSide(color: Colors.indigo),
      ),
      onPressed: onViewReceipt,
    );
  }
}
