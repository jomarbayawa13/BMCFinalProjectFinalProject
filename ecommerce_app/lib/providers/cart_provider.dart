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

  // Public getters
  List<CartItem> get items => List.unmodifiable(_items);
  int get itemCount => _items.fold<int>(0, (t, i) => t + i.quantity);
  double get totalPrice =>
      _items.fold<double>(0.0, (t, i) => t + (i.price * i.quantity));

  CartProvider() {
    // Listen to auth changes and sync the cart
    _authSubscription = _auth.authStateChanges().listen((user) async {
      if (user == null) {
        _userId = null;
        _items = [];
        notifyListeners();
      } else {
        _userId = user.uid;
        await _fetchCart();
      }
    });
  }

  // Add or increment an item
  void addItem(String id, String name, double price) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      _items[index].quantity++;
    } else {
      _items.add(CartItem(id: id, name: name, price: price));
    }
    notifyListeners();
    _saveCart();
  }

  // Remove an item entirely
  void removeItem(String id) {
    _items.removeWhere((item) => item.id == id);
    notifyListeners();
    _saveCart();
  }

  // Place an order: create an order document from current cart
  Future<void>placeOrder() async {
    if(_userId == null || _items.isEmpty) {
      throw Exception('Cart is empty or user is not logged in.');
    }
    try {
      final List<Map<String, dynamic>> cartData = _items.map((item) => item.toJson()).toList();
      final double total = totalPrice;
      final int count = itemCount;
      await _firestore.collection('orders').add({
        'userId': _userId,
        'items': cartData,
        'totalPrice': total,
        'itemCount': count,
        'status': 'Pending', // for admin verification
        'createdAt': FieldValue.serverTimestamp(), //for sorting
      });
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