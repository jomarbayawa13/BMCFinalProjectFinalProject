import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/order_card.dart'; // 1. Import our new card (use relative path since package name is 'myapp')

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // 2. Get the current user
    final User? user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders'),
      ),
      // 3. Check if the user is logged in
      body: user == null
          ? const Center(
              child: Text('Please log in to see your orders.'),
            )
          // 4. If logged in, show the StreamBuilder
          : StreamBuilder<QuerySnapshot>(
              
              // 5. --- THIS IS THE CRITICAL NEW QUERY ---
        // NOTE: Removed server-side orderBy to avoid requiring a composite index.
        // We'll sort by createdAt DESC on the client after fetching.
        stream: FirebaseFirestore.instance
          .collection('orders')
          .where('userId', isEqualTo: user.uid)
          .snapshots(),
              
              builder: (context, snapshot) {
                // 8. Handle loading state
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                // 9. Handle error state
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                // 10. Handle no data (no orders)
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('You have not placed any orders yet.'),
                  );
                }

                // 11. We have data! Get and sort the list of order documents (newest first)
                final orderDocs = snapshot.data!.docs.toList()
                  ..sort((a, b) {
                    final aData = a.data() as Map<String, dynamic>;
                    final bData = b.data() as Map<String, dynamic>;
                    final at = aData['createdAt'] as Timestamp?;
                    final bt = bData['createdAt'] as Timestamp?;
                    if (at == null && bt == null) return 0;
                    if (at == null) return 1; // nulls last
                    if (bt == null) return -1; // nulls last
                    return bt.compareTo(at); // DESC
                  });

                // 12. Use ListView.builder to show the list
                return ListView.builder(
                  itemCount: orderDocs.length,
                  itemBuilder: (context, index) {
                    // 13. Get the data for a single order
                    final orderData = orderDocs[index].data() as Map<String, dynamic>;
                    
                    // 14. Return our custom OrderCard widget
                    return OrderCard(orderData: orderData);
                  },
                );
              },
            ),
    );
  }
}
