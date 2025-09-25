import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../services/fcm_helper.dart' as FCMHelper;
import 'welcome_screen.dart';
import 'attendance_page.dart'; // <-- Make sure this is imported
import 'login_logger.dart'; // <-- Your existing file for logging location
import '../services/fcm_helper.dart';

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _mobController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool isLoading = false;

  Future<void> login() async {
    final mob = _mobController.text.trim();
    final password = _passwordController.text;

    if (mob.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enter mobile & password')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('https://krishnatechslg.co.in/citystyle/native_app/login.php?subject=login&action=chk'),
        body: {'mob': mob, 'password': password},
      );

      final data = jsonDecode(response.body);

      if (data['status']) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('userName', data['name']);
        await prefs.setString('mob', mob);
        await prefs.setString('userId', data['user_id'].toString());

        // ✅ Update FCM token
        await FCMHelper.updateFcmToken(data['user_id'].toString());


        // Log location (if implemented)
        await logLoginToServer(
          userId: data['user_id'].toString(),
          name: data['name'],
          mob: mob,
        );

        // Check if attendance is already given
        final attCheckResponse = await http.post(
          Uri.parse('https://krishnatechslg.co.in/citystyle/native_app/attendance.php?subject=att&action=chk'),
          body: {'user_id': data['user_id'].toString()},
        );

        final attCheckData = jsonDecode(attCheckResponse.body);

        if (attCheckData['status'] == true && attCheckData['att_show'] == true) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => AttendancePage()),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => WelcomeScreen(justMarkedAttendance: true)),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invalid login')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Something went wrong')),
      );
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        height: MediaQuery.of(context).size.height,
        width: MediaQuery.of(context).size.width,
        decoration: const BoxDecoration(
          image: DecorationImage(image: AssetImage("images/background5.png"), fit: BoxFit.cover,),
          color: Color(0XFFf7ca65),
        ),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            // Image.network('https://morehost.co.in/app/images/LION-NEW-LOGO-24-25.png'),
            SizedBox(height: 70.0,),
            Image.asset('images/logo.png',
              width: 240.0,
            ),
            SizedBox(height: 50.0,),
            Text('LOGIN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 30.0, color: Color(0xFFcc4c99)),),
            Text('Enter Mobile Number And Password', style: TextStyle(fontWeight: FontWeight.normal, fontSize: 18.0, color: Color(0XFF7b1a4f)),),
            SizedBox(height: 20.0,),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30.0),
              child: TextField(
                controller: _mobController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Mobile Number',
                  labelStyle: TextStyle(
                    color: Color(0xFF5d1344), // Label color
                  ),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFF5d1344), // Default underline color
                      width: 2.0, // Thickness
                    ),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFF5d1344), // Focused underline color
                      width: 2.0, // Thickness
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 15),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30.0),
              child: TextField(
                controller: _passwordController,
                keyboardType: TextInputType.phone,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password',
                  labelStyle: TextStyle(
                    color: Color(0xFF5d1344), // Label color
                  ),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFF5d1344), // Default underline color
                      width: 2.0, // Thickness
                    ),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFF5d1344), // Focused underline color
                      width: 2.0, // Thickness
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 60),

            isLoading
                ? CircularProgressIndicator()
                : SizedBox(
              width: 300.0, // Makes button full width of parent
              child: ElevatedButton.icon(
                onPressed: login,
                icon: Icon(Icons.login, color: Colors.white),
                label: Text(
                  'Login',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF600d41),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30.0),
                  ),
                  padding: EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),




          ],
        ),






      ),
    );
  }
}
