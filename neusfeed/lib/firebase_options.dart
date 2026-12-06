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
    apiKey: 'AIzaSyCajr4NaRE0_QTOULq4v0gcewdf7LBWyqQ',
    appId: '1:346418554765:web:82d6b38df8d43026caffc4',
    messagingSenderId: '346418554765',
    projectId: 'neusfeed-portal-e2a19',
    authDomain: 'neusfeed-portal-e2a19.firebaseapp.com',
    storageBucket: 'neusfeed-portal-e2a19.firebasestorage.app',
    measurementId: 'G-T5WZVP5D8F',
);

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAgslKdXuSTuKHFgch6wwP49CTH4vaiEaE',
    appId: '1:859272904804:web:9d0264da69354abc0c9f71',
    messagingSenderId: '859272904804',
    projectId: 'cics-portal',
    storageBucket: 'cics-portal.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAgslKdXuSTuKHFgch6wwP49CTH4vaiEaE',
    appId: '1:859272904804:web:9d0264da69354abc0c9f71',
    messagingSenderId: '859272904804',
    projectId: 'cics-portal',
    storageBucket: 'cics-portal.firebasestorage.app',
    iosBundleId: 'com.example.neusfeed',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyAgslKdXuSTuKHFgch6wwP49CTH4vaiEaE',
    appId: '1:859272904804:web:9d0264da69354abc0c9f71',
    messagingSenderId: '859272904804',
    projectId: 'cics-portal',
    storageBucket: 'cics-portal.firebasestorage.app',
    iosBundleId: 'com.example.neusfeed',
  );
}