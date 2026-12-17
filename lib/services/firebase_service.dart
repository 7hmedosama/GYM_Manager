import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  FirebaseFirestore get firestore => FirebaseFirestore.instance;
  FirebaseAuth get auth => FirebaseAuth.instance;

  // Collection references
  CollectionReference get gyms => firestore.collection('gyms');
  CollectionReference get users => firestore.collection('users');
  CollectionReference get members => firestore.collection('members');
  CollectionReference get subscriptions =>
      firestore.collection('subscriptions');
  CollectionReference get payments => firestore.collection('payments');
  CollectionReference get expenses => firestore.collection('expenses');
  CollectionReference get notifications =>
      firestore.collection('notifications');

  // Helper to get gym-scoped query
  Query gymScopedQuery(CollectionReference collection, String gymId) {
    return collection.where('gymId', isEqualTo: gymId);
  }
}
