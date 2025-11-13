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
import '../screens/profile_screen.dart'; 
import '../widgets/notification_icon.dart' as bell;
import '../screens/admin_order_screen.dart';
import '../screens/chat_screen.dart';
import '../screens/admin_chat_list_screen.dart';

// Part 2: Widget Definition
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // 1. Role state (defaults to 'user')
  String _userRole = 'user';
  // 2. Current user
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // Search state
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  // Category filter state
  final List<String> _categories = const [
    'All',
    'Hardware',
    'Appliance',
    'Home Improvement',
    'Housewares',
    'Automotive',
  ];
  String _selectedCategory = 'All';

  // 3. Runs once
  @override
  void initState() {
    super.initState();
    // 4. Fetch role on load
    _fetchUserRole();
    _searchController.addListener(() {
      final q = _searchController.text.trim();
      if (q != _searchQuery) {
        setState(() => _searchQuery = q);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  // Note: Logout is now handled from ProfileScreen. Removed local _signOut().

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Use branded logo in the AppBar title
        title: Image.asset(
          'assets/images/app_logo.png',
          height: 40,
        ),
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
          const bell.NotificationIcon(),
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

          // 3. Admin tools (only if admin)
          if (_userRole == 'admin') ...[
            // 3a. Chats (Admin)
            IconButton(
              icon: const Icon(Icons.support_agent),
              tooltip: 'Active Chats',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const AdminChatListScreen(),
                  ),
                );
              },
            ),
            // 3a. Manage Orders
            IconButton(
              icon: const Icon(Icons.list_alt),
              tooltip: 'Manage Orders',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const AdminOrderScreen(),
                  ),
                );
              },
            ),
            // 3b. Admin Panel (Add Product)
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
          ],

          
          // 4. The logout button (always visible)
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(),
                ),
              );
            },
          ),
        ],
      ),

      // 1. Body now includes a search bar under the AppBar, then the products
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search products...',
                prefixIcon: Icon(Icons.search),
              ),
              textInputAction: TextInputAction.search,
            ),
          ),
          // Category chips under the search bar
          SizedBox(
            height: 44,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: _categories.map((cat) {
                  final selected = _selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: selected,
                      onSelected: (_) {
                        setState(() => _selectedCategory = cat);
                      },
                      selectedColor: const Color(0xFF4962BF),
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : null,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // Firestore query for products ordered by createdAt (newest first)
              stream: FirebaseFirestore.instance
                  .collection('products')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                // Loading
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                // Error
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                // No products at all
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('No products found. Add some in the Admin Panel!'),
                  );
                }

                // Data state
                final allDocs = snapshot.data!.docs;
                // Client-side filter: by search query and category
                final q = _searchQuery.toLowerCase();
                final selectedCat = _selectedCategory.toLowerCase();
                final filtered = allDocs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? '').toString().toLowerCase();
                  final matchesSearch = q.isEmpty || name.contains(q);
                  final categoryValue = (data['category'] ?? '').toString().toLowerCase().trim();
                  final matchesCategory = _selectedCategory == 'All' || categoryValue == selectedCat;
                  return matchesSearch && matchesCategory;
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('No results match your search.'));
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(10.0),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 3 / 4,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final productDoc = filtered[index];
                    final productData = productDoc.data() as Map<String, dynamic>;
                    return ProductCard(
                      productName: productData['name'],
                      price: productData['price'],
                      imageUrl: productData['imageUrl'],
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => ProductDetailScreen(
                              productData: productData,
                              productId: productDoc.id,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      // 1. --- REPLACE/ADD 'floatingActionButton:' ---
      floatingActionButton: (_userRole == 'user' && _currentUser != null)
          ? StreamBuilder<DocumentSnapshot>(
              // 3. Listen to this user's chat document
              stream: _firestore.collection('chats').doc(_currentUser.uid).snapshots(),
              builder: (context, snapshot) {
                int unreadCount = 0;
                if (snapshot.hasData && snapshot.data!.exists) {
                  final data = snapshot.data!.data();
                  if (data != null) {
                    unreadCount = (data as Map<String, dynamic>)['unreadByUserCount'] ?? 0;
                  }
                }

                return Badge(
                  label: Text('$unreadCount'),
                  isLabelVisible: unreadCount > 0,
                  child: FloatingActionButton.extended(
                    icon: const Icon(Icons.support_agent),
                    label: const Text('Contact Admin'),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => ChatScreen(
                            chatRoomId: _currentUser.uid,
                            userName: _currentUser.email,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            )
          : null,
    );
  }
}
