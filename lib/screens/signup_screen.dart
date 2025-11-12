import 'package:ecommerce_app/screens/login_screen.dart';
import 'package:flutter/material.dart';


// Part 1: Imports and State Variables
import 'package:firebase_auth/firebase_auth.dart'; // 1. Add Firebase Auth import
import 'package:cloud_firestore/cloud_firestore.dart'; // 1. ADD THIS IMPORT


// ... (class SignUpScreen)

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  // ... (_formKey, controllers)
  
  // 2. Add loading state and auth instance
  bool _isLoading = false;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance; // 2. ADD THIS 

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // ... (dispose method)
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
  
  // We will add the _signUp function here...

  // Part 2: The _signUp Function
  
  Future<void> _signUp() async {

    // 1. This part is the same: validate the form

    if (!_formKey.currentState!.validate()) {

      return;

    }

    // 2. This is the same: set loading to true

    setState(() {

      _isLoading = true;

    });

    try {

      // 3. This is the same: create the user

      final UserCredential userCredential = 

          await _auth.createUserWithEmailAndPassword(

        email: _emailController.text.trim(),

        password: _passwordController.text.trim(),

      );

      // 4. --- THIS IS THE NEW PART ---

      // After creating the user, save their info to Firestore

      if (userCredential.user != null) {

        // 5. Create a document in a 'users' collection

        //    We use the user's unique UID as the document ID

        await _firestore.collection('users').doc(userCredential.user!.uid).set({

          'email': _emailController.text.trim(),

          'role': 'user', // 6. Set the default role to 'user'

          'createdAt': FieldValue.serverTimestamp(), // For our records

        });

      }

      // 7. The AuthWrapper will handle navigation automatically

      // ...

    } on FirebaseAuthException catch (e) {
      String message = 'Failed to sign up.';
      if (e.code == 'email-already-in-use') {
        message = 'That email is already registered. Try logging in instead.';
      } else if (e.code == 'invalid-email') {
        message = 'Please enter a valid email address.';
      } else if (e.code == 'weak-password') {
        message = 'Choose a stronger password (at least 6 characters).';
      } else if (e.message != null && e.message!.isNotEmpty) {
        message = e.message!;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unexpected error: $e')),
        );
      }
    } finally {

      if(mounted) {

        setState(() {

          _isLoading = false;

        });

      }

    }

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign Up'), // CHANGE 1
      ),
      // ... (body is the same)
      // ... (form fields are the same)

      // ... In the Column's children:
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const SizedBox(height: 20),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Please enter your email';
                    if (!value.contains('@')) return 'Please enter a valid email';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Please enter your password';
                    if (value.length < 6) return 'Password must be at least 6 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  // ... (style is the same)
                  style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                  onPressed: _signUp, 
                  
                  // 2. Show a spinner OR text
                  child: _isLoading 
                      ? const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ) 
                      : const Text('Sign Up'), // CHANGE 2
                ),

                const SizedBox(height: 10),

                TextButton(
                  onPressed: () {
                    // 3. Navigate BACK to the Login screen
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                    );
                  },
                  // CHANGE 4
                  child: const Text("Already have an account? Login"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}