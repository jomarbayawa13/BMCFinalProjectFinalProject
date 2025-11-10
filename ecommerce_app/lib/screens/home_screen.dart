import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../screens/admin_panel_screen.dart';
// Part 1: Imports (using relative paths because pubspec name is 'myapp')
import '../widgets/product_card.dart';
import '../screens/product_detail_screen.dart'; 
import '../providers/cart_provider.dart';
import '../screens/cart_screen.dart'; 
import 'package:provider/provider.dart'; 
import '../screens/order_history_screen.dart'; // 1. ADD THIS

// Part 2: Widget Definition
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _signingOut = false;
  // 1. Role state (defaults to 'user')
  String _userRole = 'user';
  // 2. Current user
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  // 3. Runs once
  @override
  void initState() {
    super.initState();
    // 4. Fetch role on load
    _fetchUserRole();
  }

  // 5. Firestore read
  Future<void> _fetchUserRole() async {
    if (_currentUser == null) return; // 6.
    try {
    final doc = await FirebaseFirestore.instance
      .collection('users')
      .doc(_currentUser.uid) // _currentUser already checked
      .get();
      if (doc.exists && doc.data() != null) {
        setState(() {
          _userRole = (doc.data()!['role'] ?? 'user') as String; // 9.
        });
      }
    } catch (e) {
      debugPrint('Error fetching user role: $e');
    }
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(()=> _signingOut = true);
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Logout failed: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(()=> _signingOut = false);
      // AuthWrapper will rebuild automatically.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentUser != null ? 'Welcome, ${_currentUser.email}' : 'Home'),
        actions: [          
          // 1. Your existing Cart Icon
          Consumer<CartProvider>(
            builder:(context, cart, child) {
              return Badge(
                label: Text(cart.itemCount.toString()),
                isLabelVisible: cart.itemCount>0,
                child: IconButton(
                  icon: const Icon(Icons.shopping_cart),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder:(context) => const CartScreen(),
                      ),
                    );
                  },
                ),
              );
            },
          ),

          // 2. --- ADD THIS NEW BUTTON ---
          IconButton(
            icon: const Icon(Icons.receipt_long), // A "receipt" icon
            tooltip: 'My Orders',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const OrderHistoryScreen(),
                ),
              );
            },
          ),

          // 3. Your existing Admin Icon (if admin)
          if (_userRole == 'admin')
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              tooltip: 'Admin Panel',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const AdminPanelScreen(),
                  ),
                );
              },
            ),

          
          // 4. The logout button (always visible)
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _signOut, // 5. Call our _signOut function
          ),
        ],
      ),

      // 1. REPLACED body with StreamBuilder listing products
      body: StreamBuilder<QuerySnapshot>(
        // 2. Firestore query for products ordered by createdAt (newest first)
        stream: FirebaseFirestore.instance
            .collection('products')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          // 5. Loading state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // 6. Error state
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          // 7. Empty state
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('No products found. Add some in the Admin Panel!'),
            );
          }
          // 8. Data state
          final products = snapshot.data!.docs;
          // 9. Grid of products
          return GridView.builder(
            padding: const EdgeInsets.all(10.0),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 3 / 4,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) {
              // 1. Get the whole document
              final productDoc = products[index];
              // 2. Get the data map
              final productData = productDoc.data() as Map<String, dynamic>;

              // 3. Find your old ProductCard
              return ProductCard(
                productName: productData['name'],
                price: productData['price'],
                imageUrl: productData['imageUrl'],
                
                // 4. --- THIS IS THE NEW PART ---
                //    Add the onTap property
                onTap: () {
                  // 5. Navigate to the new screen
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ProductDetailScreen(
                        // 6. Pass the data to the new screen
                        productData: productData,
                        productId: productDoc.id, // 7. Pass the unique ID!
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
