import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminOrderScreen extends StatefulWidget {
  const AdminOrderScreen({super.key});

  @override
  State<AdminOrderScreen> createState() => _AdminOrderScreenState();
}

class _AdminOrderScreenState extends State<AdminOrderScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 1. MODIFY this function to accept userId
  Future<void> _updateOrderStatus(String orderId, String newStatus, String userId) async {
    try {
      // 2. Update the order status
      await _firestore.collection('orders').doc(orderId).update({
        'status': newStatus,
      });

      // 3. --- ADD THIS NEW LOGIC ---
      //    Create a new notification document
      await _firestore.collection('notifications').add({
        'userId': userId, // 4. The user this notification is for
        'title': 'Order Status Updated',
        'body': 'Your order ($orderId) has been updated to "$newStatus".',
        'orderId': orderId,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false, // 5. Mark it as unread
      });
      // --- END OF NEW LOGIC ---

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order status updated!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update status: $e')),
      );
    }
  }

  // 1. MODIFY this function to accept userId
  void _showStatusDialog(String orderId, String currentStatus, String userId) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final List<String> statuses = <String>[
          'Pending',
          'Processing',
          'Shipped',
          'Delivered',
          'Cancelled',
        ];

        return AlertDialog(
          title: const Text('Update Order Status'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: statuses.map((status) {
                return ListTile(
                  title: Text(status),
                  trailing: currentStatus == status
                      ? const Icon(Icons.check, color: Colors.green)
                      : null,
                  onTap: () {
                    // 2. PASS userId to our update function
                    _updateOrderStatus(orderId, status, userId);
                    Navigator.of(dialogContext).pop();
                  },
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin - Orders'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No orders found.'));
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final order = docs[index];
              final data = order.data() as Map<String, dynamic>;

              final String orderId = order.id;
              final String status = (data['status'] ?? 'Pending') as String;
              final String userId = (data['userId'] ?? 'Unknown User') as String; // from order data
              final int itemCount = (data['itemCount'] ?? 0) as int;
              final double subtotal = (data['subtotal'] ?? 0.0).toDouble();
              final double vat = (data['vat'] ?? 0.0).toDouble();
              final double totalPrice = (data['totalPrice'] ?? 0.0).toDouble();
              final Timestamp? createdAtTs = data['createdAt'] as Timestamp?;
              final String createdAt = createdAtTs != null
                  ? createdAtTs.toDate().toString()
                  : 'N/A';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: ListTile(
                  title: Text('Order: $orderId'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('User: $userId'),
                      Text('Items: $itemCount'),
                      Text('Subtotal: ₱${subtotal.toStringAsFixed(2)}  VAT: ₱${vat.toStringAsFixed(2)}'),
                      Text('Total: ₱${totalPrice.toStringAsFixed(2)}'),
                      Text('Status: $status'),
                      Text('Created: $createdAt'),
                    ],
                  ),
                  onTap: () {
                    // 3. PASS userId from the order data to our dialog
                    _showStatusDialog(orderId, status, userId);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
