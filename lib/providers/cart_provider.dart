import 'dart:async'; // 1. We need this for StreamSubscription

import 'package:cloud_firestore/cloud_firestore.dart'; // 2. Firestore for cart + orders
import 'package:firebase_auth/firebase_auth.dart'; // 3. Firebase Auth to know the user
import 'package:flutter/foundation.dart'; // 4. Gives us ChangeNotifier

// 1. A simple class to hold the data for an item in the cart
class CartItem {
  final String id;       // The unique product ID
  final String name;
  final double price;
  int quantity;        // Quantity can change, so it's not final
  CartItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1, // Default to 1 when added
  });

  // NEW: Convert this CartItem into a Map so Firestore understands it
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'quantity': quantity,
    };
  }

  // NEW: Create a CartItem back from Firestore data (Map<String, dynamic>)
  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id'],
      name: json['name'],
      price: (json['price'] as num).toDouble(), // Make sure it's a double
      quantity: (json['quantity'] as num).toInt(),
    );
  }
}

// 1. The CartProvider class "mixes in" ChangeNotifier
class CartProvider with ChangeNotifier {
  
  // 2. This is the private list of items.
  //    No one outside this class can access it directly.
  List<CartItem> _items = []; // Not final anymore because we replace the list from Firestore

  // NEW: Track who the current user is
  String? _userId;

  // NEW: Keep the auth listener so we can clean it up
  StreamSubscription<User?>? _authSubscription;

  // NEW: Instances of FirebaseAuth and FirebaseFirestore so we can reuse them
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 3. A public "getter" to let widgets *read* the list of items
  List<CartItem> get items => _items;
  // 4. A public "getter" to calculate the total number of items
  int get itemCount {
    int total = 0;
    for (var item in _items) {
      total += item.quantity;
    }
    return total;
  }
  // 5. A public "getter" to calculate the total price
  double get totalPrice {
    double total = 0.0;
    for (var item in _items) {
      total += (item.price * item.quantity);
    }
    return total;
  }

  // NEW: As soon as this provider is created, listen for auth changes
  CartProvider() {
    print('CartProvider initialized');
    _authSubscription = _auth.authStateChanges().listen((User? user) {
      if (user == null) {
        // User logged out: clear everything so UI resets
        print('User logged out, clearing cart.');
        _userId = null;
        _items = [];
      } else {
        // User logged in: remember their ID and pull their cart
        print('User logged in: ${user.uid}. Fetching cart...');
        _userId = user.uid;
        _fetchCart();
      }
      // Always notify so badges and screens update instantly
      notifyListeners();
    });
  }

  // Helper: Load the cart from Firestore for the current user
  Future<void> _fetchCart() async {
    if (_userId == null) return; // No user, nothing to fetch
    try {
      final doc = await _firestore.collection('userCarts').doc(_userId).get();
      final data = doc.data();

      if (doc.exists && data != null && data['cartItems'] != null) {
        final List<dynamic> cartData = data['cartItems'];
        _items = cartData
            .map((item) => CartItem.fromJson(Map<String, dynamic>.from(item)))
            .toList();
        print('Cart fetched successfully: ${_items.length} items');
      } else {
        _items = [];
      }
    } catch (e) {
      print('Error fetching cart: $e');
      _items = [];
    }
    notifyListeners(); // Refresh UI after loading
  }

  // Helper: Save the current cart to Firestore
  Future<void> _saveCart() async {
    if (_userId == null) return; // No user, nowhere to save
    try {
      final List<Map<String, dynamic>> cartData =
          _items.map((item) => item.toJson()).toList();

      await _firestore.collection('userCarts').doc(_userId).set({
        'cartItems': cartData,
      });
      print('Cart saved to Firestore');
    } catch (e) {
      print('Error saving cart: $e');
    }
  }
  // 6. The main logic: "Add Item to Cart"
  void addItem(String id, String name, double price) {
    // 7. Check if the item is already in the cart
    var index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      // 8. If YES: just increase the quantity
      _items[index].quantity++;
    } else {
      // 9. If NO: add it to the list as a new item
      _items.add(CartItem(id: id, name: name, price: price));
    }
    // NEW: Persist the updated cart for this user
    _saveCart();
    // 10. CRITICAL: This tells all "listening" widgets to rebuild!
    notifyListeners();
  }
  // 11. The "Remove Item from Cart" logic
  void removeItem(String id) {
    _items.removeWhere((item) => item.id == id);
    // NEW: Save the empty (or updated) cart as well
    _saveCart();
    notifyListeners(); // Tell widgets to rebuild
  }

  // NEW: Create an order document in Firestore using the current cart
  Future<void> placeOrder() async {
    if (_userId == null || _items.isEmpty) {
      throw Exception('Cart is empty or user is not logged in.');
    }
    try {
      final cartData = _items.map((item) => item.toJson()).toList();
      final double total = totalPrice;
      final int count = itemCount;

      await _firestore.collection('orders').add({
        'userId': _userId,
        'items': cartData,
        'totalPrice': total,
        'itemCount': count,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      print('Order placed for $_userId with $count items.');
    } catch (e) {
      print('Error placing order: $e');
      throw e;
    }
  }

  // NEW: Clear the cart locally and remotely after ordering
  Future<void> clearCart() async {
    _items = [];
    if (_userId != null) {
      try {
        await _firestore.collection('userCarts').doc(_userId).set({
          'cartItems': [],
        });
        print('Firestore cart cleared.');
      } catch (e) {
        print('Error clearing Firestore cart: $e');
      }
    }
    notifyListeners();
  }

  // NEW: Always stop listening when provider is destroyed
  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}


