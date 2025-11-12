import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Data model for cart items
class CartItem {
  final String id; // product ID
  final String name;
  final double price;
  int quantity; // mutable quantity

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'quantity': quantity,
      };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
        id: json['id'] as String,
        name: json['name'] as String,
        price: (json['price'] as num).toDouble(),
        quantity: (json['quantity'] as num).toInt(),
      );
}

class CartProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? _userId;
  List<CartItem> _items = [];
  StreamSubscription<User?>? _authSubscription;

  // --- THIS IS THE GETTERS SECTION ---
  // Public getters
  List<CartItem> get items => List.unmodifiable(_items);

  // 1. RENAME 'totalPrice' to 'subtotal' (pre-tax total)
  double get subtotal {
    double total = 0.0;
    for (var item in _items) {
      total += (item.price * item.quantity);
    }
    return total;
  }

  // 2. VAT at 12%
  double get vat {
    return subtotal * 0.12;
  }

  // 3. Final total including VAT
  double get totalPriceWithVat {
    return subtotal + vat;
  }

  // 4. Legacy getter kept for compatibility; maps to subtotal
  double get totalPrice => subtotal;

  // Updated itemCount using a clear fold
  int get itemCount {
    return _items.fold(0, (total, item) => total + item.quantity);
  }

  // --- THIS IS THE FIX (PART 1) ---
  // 1. DELETE the entire CartProvider() constructor logic and replace with an empty constructor.
  CartProvider() {
    print('CartProvider created.');
  }

  // 2. ADD this new PUBLIC method. We moved all the logic here.
  void initializeAuthListener() {
    print('CartProvider auth listener initialized');
    _authSubscription = _auth.authStateChanges().listen((User? user) {
      if (user == null) {
        print('User logged out, clearing cart.');
        _userId = null;
        _items = [];
      } else {
        print('User logged in: ${user.uid}. Fetching cart...');
        _userId = user.uid;
        _fetchCart();
      }
      notifyListeners();
    });
  }
  // --- END OF FIX ---

  // Add or increment an item
   void addItem(String id, String name, double price, int quantity) {
    // 3. Check if the item is already in the cart
    var index = _items.indexWhere((item) => item.id == id);

    if (index != -1) {
      // 4. If YES: Add the new quantity to the existing quantity
      _items[index].quantity += quantity;
    } else {
      // 5. If NO: Add the item with the specified quantity
      _items.add(CartItem(
        id: id,
        name: name,
        price: price,
        quantity: quantity, // Use the quantity from the parameter
      ));
    }

    _saveCart(); // This is the same
    notifyListeners(); // This is the same
  }


  // Remove an item entirely
  void removeItem(String id) {
    _items.removeWhere((item) => item.id == id);
    notifyListeners();
    _saveCart();
  }

  // Place an order: create an order document from current cart
  Future<void> placeOrder() async {
    if (_userId == null || _items.isEmpty) {
      throw Exception('Cart is empty or user is not logged in.');
    }
    try {
      final List<Map<String, dynamic>> cartData =
          _items.map((item) => item.toJson()).toList();

      // --- NEW: Use subtotal/vat/totalPriceWithVat breakdown ---
      final double sub = subtotal;
      final double v = vat;
      final double total = totalPriceWithVat; // VAT-inclusive
      final int count = itemCount;

      await _firestore.collection('orders').add({
        'userId': _userId,
        'items': cartData,
        'subtotal': sub,         // pre-tax
        'vat': v,                // 12% VAT
        'totalPrice': total,     // VAT-inclusive price
        'itemCount': count,
        'status': 'Pending', // for admin verification
        'createdAt': FieldValue.serverTimestamp(), // for sorting
      });
      // --- END NEW ---
    } catch (e) {
      print('Error placing order: $e');
      throw e;
    }
  }
  Future<void> clearCart() async {
    _items = [];
    // If logged in, clear the Firestore cart as well
    if (_userId != null) {
      try {
        await _firestore.collection('userCarts').doc(_userId).set({
          'cartItems': [],
        });
      } catch (e) {
        print('Error clearing cart in Firestore: $e');
      }
    }
    notifyListeners();
  }

  // Fetch the user's cart from Firestore
  Future<void> _fetchCart() async {
    if (_userId == null) return;
    try {
      final doc = await _firestore.collection('userCarts').doc(_userId).get();
      if (doc.exists && (doc.data()?['cartItems'] != null)) {
        final List<dynamic> cartData = doc.data()!['cartItems'] as List<dynamic>;
        _items = cartData
            .map((e) => CartItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        _items = [];
      }
    } catch (e) {
      // On error, default to empty cart
      _items = [];
    }
    notifyListeners();
  }

  // Persist the cart to Firestore
  Future<void> _saveCart() async {
    if (_userId == null) return;
    try {
      final data = _items.map((e) => e.toJson()).toList();
      await _firestore.collection('userCarts').doc(_userId).set({
        'cartItems': data,
      });
    } catch (_) {
      // Ignore save errors for now; could add logging
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}