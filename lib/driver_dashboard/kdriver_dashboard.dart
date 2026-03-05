import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:rcourier_service/driver_dashboard/driver_parcel.dart';
import 'package:rcourier_service/global_variable/global_variable.dart';
import 'package:rcourier_service/parcel_info/parcel_info.dart';

import 'driver_chat_list_screen.dart';

class KdriverDashboardscreen extends StatefulWidget {
  const KdriverDashboardscreen({super.key});

  @override
  State<KdriverDashboardscreen> createState() => _KdriverDashboardscreenState();
}

class _KdriverDashboardscreenState extends State<KdriverDashboardscreen> {
  Map<String, dynamic>? driverData;
  bool isLoading = true;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? _currentUser;
  double walletBalance = 0.0;
  List<Map<String, dynamic>> transactions = [];

  @override
  void initState() {
    super.initState();
    _currentUser = _auth.currentUser;
    loadDriverData();
    loadWalletData();
  }

  Future<void> loadDriverData() async {
    try {
      final currentUser = GlobalVariable.user_id;
      if (currentUser == null) return;

      Map<String, dynamic> data = {};

      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(currentUser)
          .get();

      if (userDoc.exists) {
        data.addAll(userDoc.data() as Map<String, dynamic>);
      }

      QuerySnapshot driversQuery = await FirebaseFirestore.instance
          .collection('drivers')
          .where('user_id', isEqualTo: currentUser)
          .limit(1)
          .get();

      if (driversQuery.docs.isNotEmpty) {
        data.addAll(driversQuery.docs.first.data() as Map<String, dynamic>);
      }

      setState(() {
        driverData = data;
      });
    } catch (e) {
      print('Error loading driver data: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> loadWalletData() async {
    try {
      final currentUser = GlobalVariable.user_id;
      if (currentUser == null) return;

      // Get wallet balance
      DocumentSnapshot walletDoc = await FirebaseFirestore.instance
          .collection('driver_wallets')
          .doc(currentUser)
          .get();

      if (walletDoc.exists) {
        setState(() {
          walletBalance = (walletDoc.data() as Map<String, dynamic>)['balance']
                  ?.toDouble() ??
              0.0;
        });
      }

      // Get transactions
      QuerySnapshot transactionsQuery = await FirebaseFirestore.instance
          .collection('driver_wallets')
          .doc(currentUser)
          .collection('transactions')
          .orderBy('timestamp', descending: true)
          .get();

      setState(() {
        transactions = transactionsQuery.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return {
            'amount': data['amount']?.toDouble() ?? 0.0,
            'type': data['type'] ?? 'credit',
            'timestamp': data['timestamp']?.toDate() ?? DateTime.now(),
            'description': data['description'] ?? '',
            'status': data['status'] ?? 'completed',
            'receipt_url': data['receipt_url'],
          };
        }).toList();
      });
    } catch (e) {
      print('Error loading wallet data: $e');
    }
  }

  void _showTransactionDetails(
      BuildContext context, Map<String, dynamic> transaction) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          transaction['type'] == 'credit'
              ? 'Payment Received'
              : 'Payment Withdrawn',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Amount: Rs ${transaction['amount'].toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Date: ${DateFormat('MMM dd, yyyy - hh:mm a').format(transaction['timestamp'])}',
            ),
            const SizedBox(height: 8),
            Text('Status: ${transaction['status']}'),
            if (transaction['description'] != null &&
                transaction['description'].isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Note: ${transaction['description']}'),
              ),
            if (transaction['receipt_url'] != null) ...[
              const SizedBox(height: 16),
              const Text('Receipt:'),
              GestureDetector(
                onTap: () => _showImageDialog(
                    context, transaction['receipt_url'], 'Payment Receipt'),
                child: Image.network(
                  transaction['receipt_url'],
                  height: 100,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(child: CircularProgressIndicator());
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(Icons.receipt, size: 50);
                  },
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _requestPayment(BuildContext context) async {
    final paymentMethods = [
      'EasyPaisa',
      'JazzCash',
      'NayaPay',
      'SadaPay',
      'Bank Transfer'
    ];
    String? selectedMethod;
    String? accountNumber;
    double? amount;

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Request Payment'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: 'Payment Method',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  items: paymentMethods.map((method) {
                    return DropdownMenuItem(
                      value: method,
                      child: Text(method),
                    );
                  }).toList(),
                  onChanged: (value) => selectedMethod = value,
                  validator: (value) =>
                      value == null ? 'Select a method' : null,
                ),
                const SizedBox(height: 16),
                if (selectedMethod != '')
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Bank Account Number',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (selectedMethod != '' &&
                          (value == null || value.isEmpty)) {
                        return 'Enter account number';
                      }
                      return null;
                    },
                    onSaved: (value) => accountNumber = value,
                  ),
                if (selectedMethod != '') const SizedBox(height: 16),
                TextFormField(
                  decoration: InputDecoration(
                    labelText: 'Amount (Rs)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Enter amount';
                    }
                    final parsed = double.tryParse(value);
                    if (parsed == null || parsed <= 0) {
                      return 'Enter valid amount';
                    }
                    if (parsed > walletBalance) {
                      return 'Amount exceeds wallet balance';
                    }
                    return null;
                  },
                  onSaved: (value) => amount = double.tryParse(value ?? '0'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo,
            ),
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                formKey.currentState?.save();

                try {
                  final currentUser = GlobalVariable.user_id;
                  if (currentUser == null) return;

                  // Create payment request
                  await FirebaseFirestore.instance
                      .collection('payment_requests')
                      .add({
                    'driver_id': currentUser,
                    'amount': amount,
                    'method': selectedMethod,
                    'account_number': accountNumber,
                    'status': 'pending',
                    'request_date': FieldValue.serverTimestamp(),
                    'driver_name': driverData?['name'] ?? 'Unknown Driver',
                  });

                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Payment request submitted successfully!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text('Error submitting request: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Submit Request',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ... [Keep all other existing methods unchanged] ...

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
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
                                  Icons.person,
                                  size: 40,
                                  color: Colors.indigo,
                                ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _currentUser?.displayName ?? 'Driver',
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
                    leading: const Icon(Icons.account_balance_wallet,
                        color: Colors.white),
                    title: const Text(
                      'My Wallet',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _showWalletDetails(context);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.payment, color: Colors.white),
                    title: const Text(
                      'Request Payment',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _requestPayment(context);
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
    );
  }

  void _showWalletDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'My Wallet',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.indigo.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet,
                      size: 40, color: Colors.indigo),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Available Balance',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        'Rs ${walletBalance.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Recent Transactions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: transactions.isEmpty
                  ? const Center(
                      child: Text('No transactions yet'),
                    )
                  : ListView.builder(
                      itemCount: transactions.length,
                      itemBuilder: (context, index) {
                        final transaction = transactions[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: ListTile(
                            onTap: () =>
                                _showTransactionDetails(context, transaction),
                            leading: Icon(
                              transaction['type'] == 'credit'
                                  ? Icons.arrow_circle_down
                                  : Icons.arrow_circle_up,
                              color: transaction['type'] == 'credit'
                                  ? Colors.green
                                  : Colors.red,
                            ),
                            title: Text(
                              transaction['description'] ??
                                  (transaction['type'] == 'credit'
                                      ? 'Payment Received'
                                      : 'Payment Withdrawn'),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              DateFormat('MMM dd, yyyy - hh:mm a')
                                  .format(transaction['timestamp']),
                            ),
                            trailing: Text(
                              'Rs ${transaction['amount'].toStringAsFixed(2)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: transaction['type'] == 'credit'
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            ),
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
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        iconTheme: const IconThemeData(
          color: Colors.white,
          size: 30,
        ),
        title: const Text(
          'My Profile',
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.switch_account, size: 30),
            onPressed: () => _showDriverSwitchConfirmation(context),
          ),
          IconButton(
            icon: const Icon(Icons.chat),
            color: Colors.white,
            onPressed: () => Get.to(() => const DriverChatListScreen()),
          ),
          IconButton(
            icon: const Icon(Icons.local_shipping),
            color: Colors.white,
            onPressed: () => Get.to(() => const DriverParcelscreen()),
          ),
        ],
      ),
      drawer: _buildDrawer(context),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : driverData == null
              ? const Center(child: Text('No driver data found'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 50,
                                backgroundColor: Colors.indigo[100],
                                backgroundImage:
                                    driverData?['avatarUrl'] != null
                                        ? NetworkImage(driverData!['avatarUrl'])
                                        : null,
                                child: driverData?['avatarUrl'] == null
                                    ? const Icon(Icons.person,
                                        size: 50, color: Colors.indigo)
                                    : null,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                driverData?['name'] ?? 'Driver',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.indigo,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                driverData?['address'] ?? 'No address',
                                style: TextStyle(
                                    fontSize: 16, color: Colors.grey[700]),
                              ),
                              const SizedBox(height: 16),
                              const Divider(),
                              _buildInfoRow('Phone Number:',
                                  driverData?['phoneNo'] ?? 'Not available'),
                              _buildInfoRow('CNIC Number:',
                                  driverData?['cnic'] ?? 'Not available'),
                              _buildInfoRow('Vehicle Type:',
                                  driverData?['vehicle'] ?? 'Not specified'),
                              _buildInfoRow('License Number:',
                                  driverData?['license'] ?? 'Not available'),
                              _buildInfoRow('Wallet Balance:',
                                  'Rs ${walletBalance.toStringAsFixed(2)}'),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'My Documents',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        childAspectRatio: 1.2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        children: [
                          _buildDocumentCard(
                              'License', driverData?['licenseUrl']),
                          _buildDocumentCard(
                              'CNIC Front', driverData?['cnicFrontUrl']),
                          _buildDocumentCard(
                              'CNIC Back', driverData?['cnicBackUrl']),
                          _buildDocumentCard(
                              'Vehicle Photo', driverData?['carPhotoUrl']),
                        ],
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

        // Add your logout navigation logic here
      }
    }
  }

  void _showImageDialog(BuildContext context, String imageUrl, String title) {
    showGeneralDialog(
      context: context,
      pageBuilder: (context, animation, secondaryAnimation) {
        return Scaffold(
          backgroundColor: Colors.black.withOpacity(0.9),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              title,
              style: const TextStyle(color: Colors.white),
            ),
          ),
          body: Center(
            child: Hero(
              tag: imageUrl,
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
                      child: Icon(Icons.broken_image,
                          color: Colors.white, size: 50),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.fastOutSlowIn,
              ),
            ),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 400),
    );
  }

  Widget _buildDocumentCard(String title, String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) return const SizedBox();

    return GestureDetector(
      onTap: () => _showImageDialog(context, imageUrl, title),
      child: Card(
        color: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Hero(
                tag: imageUrl,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    imageUrl,
                    width: 120,
                    height: 80,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        width: 120,
                        height: 80,
                        color: Colors.grey[200],
                        child: Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                                : null,
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 120,
                        height: 80,
                        color: Colors.grey[200],
                        child: const Icon(Icons.broken_image),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.indigo,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  void _showDriverSwitchConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Switch to User Mode?'),
        content: Text('Do you want to switch from driver to user mode?'),
        actions: [
          TextButton(
            child: Text('Cancel'),
            onPressed: () => Navigator.pop(context),
          ),
          TextButton(
            child: Text('Confirm'),
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.push(context,
                  MaterialPageRoute(builder: (context) => ParcelInfoscreen()));
            },
          ),
        ],
      ),
    );
  }
}
