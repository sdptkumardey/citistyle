import 'package:citi/screen/attendance_report.dart';
import 'package:citi/screen/welcome_screen.dart';
import 'package:citi/screen/attendance_report.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screen/login_screen.dart';
import 'lead_report.dart';
import 'manual_entry_page.dart';

class CustomDrawer extends StatelessWidget {
  final String userName;

  const CustomDrawer({required this.userName});

  Future<void> logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Color(0xFF80174f),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: Text(
                    userName.isNotEmpty ? userName[0].toUpperCase() : '',
                    style: TextStyle(
                      color: Color(0xFF80174f),
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                    ),
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  userName,
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
              ],
            ),
          ),
          ListTile(
            leading: Icon(Icons.home, color: Colors.black),
            title: Text('Home'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => WelcomeScreen()),
              );
            },
          ),


          ListTile(
            leading: Icon(Icons.account_circle, color: Colors.black),
            title: Text('Add Lead'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ManualEntryPage()),
              );
            },
          ),

          ListTile(
            leading: Icon(Icons.access_time_outlined, color: Colors.black),
            title: Text('Attendance Report'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AttendanceReport()),
              );
            },
          ),




          ListTile(
            leading: Icon(Icons.leaderboard_sharp, color: Colors.black),
            title: Text('Lead Closure Report'),
            onTap: () {

              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => LeadClosureReport()),
              );

            },



          ),
          ListTile(
            leading: Icon(Icons.logout, color: Colors.black),
            title: Text('Logout'),
            onTap: () {
              Navigator.pop(context);
              logout(context);
            },
          ),
        ],
      ),
    );
  }
}
