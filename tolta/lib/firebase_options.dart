import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD4Fn20w4mAwIjYQKTD9Y81ZKNyXGFHyo4',
    appId: '1:118601608816:android:8897f344e267073b038eb5',
    messagingSenderId: '118601608816',
    projectId: 'tolta-b7ece',
    storageBucket: 'tolta-b7ece.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyD4Fn20w4mAwIjYQKTD9Y81ZKNyXGFHyo4',
    appId: '1:118601608816:ios:placeholder',
    messagingSenderId: '118601608816',
    projectId: 'tolta-b7ece',
    storageBucket: 'tolta-b7ece.firebasestorage.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyD4Fn20w4mAwIjYQKTD9Y81ZKNyXGFHyo4',
    appId: '1:118601608816:web:placeholder',
    messagingSenderId: '118601608816',
    projectId: 'tolta-b7ece',
    storageBucket: 'tolta-b7ece.firebasestorage.app',
    authDomain: 'tolta-b7ece.firebaseapp.com',
  );
}
