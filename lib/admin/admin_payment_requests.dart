import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AdminPaymentRequestsScreen extends StatefulWidget {
  const AdminPaymentRequestsScreen({super.key});

  @override
  State<AdminPaymentRequestsScreen> createState() =>
      _AdminPaymentRequestsScreenState();
}

class _AdminPaymentRequestsScreenState
    extends State<AdminPaymentRequestsScreen> {
  final currencyFormat = NumberFormat.currency(
    symbol: 'Rs ',
    decimalDigits: 2,
  );

  Stream<QuerySnapshot> getPaymentRequestsStream() {
    return FirebaseFirestore.instance
        .collection('payment_requests')
        .where('status', isEqualTo: 'pending')
        .orderBy('request_date', descending: true)
        .snapshots();
  }

  Future<void> updateRequestStatus(
      String requestId, String status, String? receiptUrl) async {
    await FirebaseFirestore.instance
        .collection('payment_requests')
        .doc(requestId)
        .update({
      'status': status,
      'processed_date': FieldValue.serverTimestamp(),
      if (receiptUrl != null) 'receipt_url': receiptUrl,
    });
  }

  Future<void> deductFromWallet(String driverId, double amount) async {
    await FirebaseFirestore.instance
        .collection('driver_wallets')
        .doc(driverId)
        .update({
      'balance': FieldValue.increment(-amount),
      'last_updated': FieldValue.serverTimestamp(),
    });

    // Add transaction record
    await FirebaseFirestore.instance
        .collection('driver_wallets')
        .doc(driverId)
        .collection('transactions')
        .add({
      'amount': amount,
      'type': 'debit',
      'timestamp': FieldValue.serverTimestamp(),
      'status': 'completed',
      'description': 'Payment withdrawal',
    });
  }

  Future<void> _uploadReceiptAndProcess(BuildContext context, String requestId,
      String driverId, double amount) async {
    // TODO: Implement receipt upload functionality
    // This would be similar to your existing Cloudinary upload code
    // For now, we'll just use a placeholder URL
    const receiptUrl = 'https://example.com/receipt.jpg';

    try {
      // Update request status
      await updateRequestStatus(requestId, 'approved', receiptUrl);

      // Deduct from driver's wallet
      await deductFromWallet(driverId, amount);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment processed successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error processing payment: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Payment Requests',
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        iconTheme: IconThemeData(
          color: Colors.white,
          size: 30,
        ),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: getPaymentRequestsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('No pending payment requests'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final request = snapshot.data!.docs[index];
              final data = request.data() as Map<String, dynamic>;
              final amount = data['amount']?.toDouble() ?? 0.0;
              final requestDate = (data['request_date'] as Timestamp).toDate();
              final number = data['account_number'] ?? 0.0;

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.indigo.shade100,
                            child:
                                const Icon(Icons.payment, color: Colors.indigo),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data['driver_name'] ?? 'Driver',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  'Requested ${DateFormat('MMM dd, yyyy').format(requestDate)}',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            currencyFormat.format(amount),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                          'Payment Method:', data['method'] ?? 'N/A'),
                      _buildDetailRow('Account Number:', number ?? 'N/A'),
                      if (data['method'] == 'Bank Transfer')
                        _buildDetailRow(
                            'Account Number:', data['account_number'] ?? 'N/A'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.close, size: 20),
                              label: const Text('Reject'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(color: Colors.red),
                              ),
                              onPressed: () async {
                                await updateRequestStatus(
                                    request.id, 'rejected', null);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Request rejected'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(
                                Icons.check,
                                size: 20,
                                color: Colors.white,
                              ),
                              label: const Text(
                                'Approve',
                                style: TextStyle(color: Colors.white),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                              ),
                              onPressed: () => _uploadReceiptAndProcess(
                                context,
                                request.id,
                                data['driver_id'],
                                amount,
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
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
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
}
