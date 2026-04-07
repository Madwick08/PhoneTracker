// File: lib/firebase_options.dart
// Auto-configured with real Firebase project credentials
// Project: phonetrack-d5acb

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'Web platform is not configured. Please add a web Firebase app.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'iOS is not configured yet. Please add an iOS Firebase app.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDq_6eLY_BFStkzAcOZla2AsiM04rUCSqc',
    appId: '1:526751275693:android:06139b5438a667dd6c8424',
    messagingSenderId: '526751275693',
    projectId: 'phonetrack-d5acb',
    storageBucket: 'phonetrack-d5acb.firebasestorage.app',
  );
}
