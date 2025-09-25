import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

Future<void> logLoginToServer({
  required String userId,
  required String name,
  required String mob,
}) async {
  try {
    // Check location permissions
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        print('Location permission denied.');
        return;
      }
    }

    // Get current location
    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.bestForNavigation,
    );

    // Send to server
    final response = await http.post(
      Uri.parse('https://krishnatechslg.co.in/citystyle/native_app/login_log.php?subject=login&action=log'),
      body: {
        'user_id': userId,
        'name': name,
        'mob': mob,
        'lat': position.latitude.toString(),
        'lon': position.longitude.toString(),
      },
    );

    print('Location log response: ${response.body}');
  } catch (e) {
    print('Error logging location: $e');
  }
}
