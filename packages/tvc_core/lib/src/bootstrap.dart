import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Firebase init shared by every TVC app: Firebase core, optional App Check, offline Firestore.
/// Call from `main()` before `runApp`. On Android the options come from android/app/google-services.json;
/// on web pass [options] (`DefaultFirebaseOptions.currentPlatform`). App Check on web needs
/// [webRecaptchaSiteKey] (reCAPTCHA v3); without it App Check is skipped on web.
Future<void> bootstrapFirebase({
  bool appCheck = true,
  FirebaseOptions? options,
  String? webRecaptchaSiteKey,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: options);
  if (appCheck && (!kIsWeb || webRecaptchaSiteKey != null)) {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerWeb: webRecaptchaSiteKey == null
          ? null
          : ReCaptchaV3Provider(webRecaptchaSiteKey),
    );
  }
  FirebaseFirestore.instance.settings = Settings(
    persistenceEnabled: true,
    cacheSizeBytes: kIsWeb ? 100 * 1024 * 1024 : Settings.CACHE_SIZE_UNLIMITED,
  );
}
