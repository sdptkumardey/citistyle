import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;

Future<void> updateFcmToken(String userId) async {
  final token = await FirebaseMessaging.instance.getToken();
  if (token != null) {
    try {
      final response = await http.post(
        Uri.parse("https://krishnatechslg.co.in/citystyle/native_app/save_fcm_token.php?subject=fcm&action=token"),
        body: {
          "user_id": userId,
          "fcm_token": token,
        },
      );
      print("✅ FCM Token Updated: ${response.body}");
    } catch (e) {
      print("⚠️ FCM Token update failed: $e");
    }
  }
}