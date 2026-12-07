// File generated manually for cics-portal Firebase project
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return web;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    // For Firebase JS SDK v7.20.0 and later, measurementId is optional
    apiKey: "AIzaSyCajr4NaREO_QTOULq4v0gcewdf7LBWyqQ",
    authDomain: "neusfeed-portal-e2a19.firebaseapp.com",
    projectId: "neusfeed-portal-e2a19",
    storageBucket: "neusfeed-portal-e2a19.firebasestorage.app",
    messagingSenderId: "346418554765",
    appId: "1:346418554765:web:82d6b38df8d43026caffc4",
    measurementId: "G-T5WZVP5D8F"

);

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: "AIzaSyCajr4NaREO_QTOULq4v0gcewdf7LBWyqQ",
    authDomain: "neusfeed-portal-e2a19.firebaseapp.com",
    projectId: "neusfeed-portal-e2a19",
    storageBucket: "neusfeed-portal-e2a19.firebasestorage.app",
    messagingSenderId: "346418554765",
    appId: "1:346418554765:web:82d6b38df8d43026caffc4",
    measurementId: "G-T5WZVP5D8F"
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: "AIzaSyCajr4NaREO_QTOULq4v0gcewdf7LBWyqQ",
    authDomain: "neusfeed-portal-e2a19.firebaseapp.com",
    projectId: "neusfeed-portal-e2a19",
    storageBucket: "neusfeed-portal-e2a19.firebasestorage.app",
    messagingSenderId: "346418554765",
    appId: "1:346418554765:web:82d6b38df8d43026caffc4",
    measurementId: "G-T5WZVP5D8F"
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: "AIzaSyCajr4NaREO_QTOULq4v0gcewdf7LBWyqQ",
    authDomain: "neusfeed-portal-e2a19.firebaseapp.com",
    projectId: "neusfeed-portal-e2a19",
    storageBucket: "neusfeed-portal-e2a19.firebasestorage.app",
    messagingSenderId: "346418554765",
    appId: "1:346418554765:web:82d6b38df8d43026caffc4",
  );
}