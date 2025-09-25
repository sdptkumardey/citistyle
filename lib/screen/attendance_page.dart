import 'package:citi/screen/welcome_screen.dart';
import 'package:citi/screen/custom_drawer.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class AttendancePage extends StatefulWidget {
  @override
  _AttendancePageState createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  bool isLoading = false;
  String userName = '';

  @override
  void initState() {
    super.initState();
    loadUserName();
  }

  Future<void> loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      userName = prefs.getString('userName') ?? '';
    });
  }

  Future<void> markAttendance(int attSt) async {
    setState(() => isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';
    final name = prefs.getString('userName') ?? '';
    final mob = prefs.getString('mob') ?? '';

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.bestForNavigation,
    );

    final response = await http.post(
      Uri.parse("https://krishnatechslg.co.in/citystyle/native_app/attendance.php?subject=att&action=register"),
      body: {
        'user_id': userId,
        'name': name,
        'mob': mob,
        'lat': position.latitude.toString(),
        'lon': position.longitude.toString(),
        'att_st': attSt.toString()
      },
    );

    final result = jsonDecode(response.body);
    if (result['status'] == true) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => WelcomeScreen(justMarkedAttendance: true),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to save attendance")),
      );
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF80174f),
        iconTheme: IconThemeData(color: Colors.white),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white,
              child: Text(
                userName.isNotEmpty ? userName[0].toUpperCase() : '',
                style: TextStyle(
                  color: Color(0xFF80174f),
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                userName,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      drawer: CustomDrawer(userName: userName),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Image.asset(
              'images/att3.png',
              height: 400,
            ),
            Text("Please mark your attendance for today : ", style: TextStyle(fontSize: 20.0),),
            SizedBox(height: 30),
            SizedBox(
              width: 300.0,
              child: ElevatedButton.icon(
                icon: Icon(Icons.check, color: Colors.white,),
                label: Text("Present", style: TextStyle(color: Colors.white, fontSize: 16),),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30.0),
                  ),
                  padding: EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => markAttendance(1),
              ),
            ),
            SizedBox(height: 20),
            SizedBox(
              width: 300.0,
              child: ElevatedButton.icon(
                icon: Icon(Icons.close, color: Colors.white,),
                label: Text("Absent", style: TextStyle(color: Colors.white, fontSize: 16),),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30.0),
                  ),
                  padding: EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => markAttendance(0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
