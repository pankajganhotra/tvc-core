import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Firebase init shared by every TVC app: Firebase core, optional App Check, offline Firestore.
/// Call from `main()` before `runApp`. Options come from android/app/google-services.json.
Future<void> bootstrapFirebase({bool appCheck = true}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  if (appCheck) {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode ? const AndroidDebugProvider() : const AndroidPlayIntegrityProvider(),
    );
  }
  FirebaseFirestore.instance.settings =
      const Settings(persistenceEnabled: true, cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED);
}
