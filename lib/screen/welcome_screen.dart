import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:citi/screen/login_screen.dart';
import 'package:citi/screen/custom_drawer.dart';
import 'package:citi/screen/attendance_page.dart';
import 'package:citi/model/appointment_model.dart'; // Make sure this model is created
import 'package:url_launcher/url_launcher.dart';
import '../services/fcm_helper.dart' as FCMHelper;
import 'invoice_page.dart';
import 'manual_entry_page.dart';

class WelcomeScreen extends StatefulWidget {
  final bool justMarkedAttendance;

  const WelcomeScreen({this.justMarkedAttendance = false});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with TickerProviderStateMixin {
  bool isSavingDestination = false;
  bool isCheckingAttendance = true;
  bool showAttendancePage = false;
  String userName = '';
  String userId = '';
  String attendanceMessage = '';
  bool isMarkingDestination = false;
  bool navigateToInvoice = false;
  List<Appointment> msAck = [];
  List<Appointment> msInv = [];

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    checkAttendanceStatus();
  }

  Future<void> checkAttendanceStatus() async {
    final prefs = await SharedPreferences.getInstance();
    userId = prefs.getString('userId') ?? '';
    userName = prefs.getString('userName') ?? '';
// ✅ Update FCM Token
    await FCMHelper.updateFcmToken(userId); // <-- Add this line here

    final response = await http.post(
      Uri.parse("https://krishnatechslg.co.in/citystyle/native_app/attendance.php?subject=att&action=chk"),
      body: {'user_id': userId},
    );

    final data = jsonDecode(response.body);
    print("Attendance Status: ${data['status']}, Show: ${data['att_show']}");
    if (data['status'] == true && data['att_show'] == true) {
      setState(() {
        showAttendancePage = true;
        isCheckingAttendance = false;
      });
    } else {
      setState(() {
        showAttendancePage = false;
        isCheckingAttendance = false;
        attendanceMessage = widget.justMarkedAttendance
            ? "Your attendance has been submitted successfully!"
            : "You have already marked your attendance for today.";
        fetchAppointmentReport();
      });
    }
  }

  Future<void> fetchAppointmentReport() async {
    print(userId);

    final response = await http.post(
      Uri.parse("https://krishnatechslg.co.in/citystyle/native_app/scheduler.php?subject=sch&action=report"),
      body: {'user_id': userId},
    );

    final data = jsonDecode(response.body);
    if (data['success'] == 1) {
      setState(() {
        msAck = (data['ms_ack'] as List)
            .map((e) => Appointment.fromJson(e))
            .toList();
        msInv = (data['ms_inv'] as List)
            .map((e) => Appointment.fromJson(e))
            .toList();
      });
    }
  }




  Future<void> markReachedDestination(String id, String appoinment) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';

    try {
      setState(() {
        isSavingDestination = true;
      });

      showDialog(
        context: context,
        barrierDismissible: false, // Prevent closing by tapping outside
        builder: (context) => Center(child: CircularProgressIndicator()),
      );

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        Navigator.pop(context); // Close loading dialog
        await Geolocator.openLocationSettings();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Location permission denied.')));
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Location permissions are permanently denied.')));
        return;
      }

      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      final lat = position.latitude.toString();
      final lon = position.longitude.toString();

      final response = await http.post(
        Uri.parse("https://krishnatechslg.co.in/citystyle/native_app/acknowledgement.php?subject=ack&action=save"),
        body: {
          'user_id': userId,
          'lat': lat,
          'lon': lon,
          'id': id,
          'appoinment': appoinment,
        },
      );

      final data = jsonDecode(response.body);
      Navigator.pop(context); // Close loading dialog

      if (data['success'] == 1) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Success'),
            content: Text('Destination marked successfully!'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() {
                    isCheckingAttendance = true;
                  });
                  checkAttendanceStatus();
                },
                child: Text('OK'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save.')));
      }
    } catch (e) {
      Navigator.pop(context); // Close loading dialog
      print("Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Something went wrong.')));
    } finally {
      setState(() {
        isSavingDestination = false;
      });
    }
  }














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
    if (isCheckingAttendance) {
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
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
                  style: TextStyle(color: Colors.white, fontSize: 18),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabController,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Acknowledged"),
                    if (msAck.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 6.0),
                        child: Container(
                          padding: EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${msAck.length}',
                            style: TextStyle(fontSize: 12, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Invoiced"),
                    if (msInv.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 6.0),
                        child: Container(
                          padding: EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${msInv.length}',
                            style: TextStyle(fontSize: 12, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        drawer: CustomDrawer(userName: userName),
        body: Column(
          children: [
            if (attendanceMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  attendanceMessage,
                  style: TextStyle(fontSize: 16, color: Colors.green),
                  textAlign: TextAlign.center,
                ),
              ),



            if (showAttendancePage)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AttendancePage()),
                    );
                  },
                  icon: Icon(Icons.check_circle_outline, color: Colors.white),
                  label: Text('Mark Attendance', style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF80174f),
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                ),
              ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  buildAppointmentList(msAck, showReached: true),
                  buildAppointmentList(msInv,  navigateToInvoice: true),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            setState(() {
              isCheckingAttendance = true;
            });
            checkAttendanceStatus();
          },
          backgroundColor: Color(0xFF80174f),
          child: Icon(Icons.refresh, color: Colors.white),

        ),
      ),
    );
  }

  Widget buildAppointmentList(List<Appointment> appointments, {bool showReached = false,  bool navigateToInvoice = false,}) {
    if (appointments.isEmpty) {
      return Center(child: Text("No data available"));
    }

    return ListView.builder(
      itemCount: appointments.length,
      itemBuilder: (context, index) {
        final item = appointments[index];
        return Card(
          margin: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: ListTile(
            onTap: navigateToInvoice
                ? () async {
              SharedPreferences prefs = await SharedPreferences.getInstance();
              String? userId = prefs.getString('userId');

              if (userId != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => InvoicePage(
                      id: item.id,
                      appointment: item.appoinment,
                      userId: userId,
                      client: item.client,
                      name: item.name,
                      mob: item.mob,
                      address: item.address,
                      appDate: item.appDate,
                      appTime:  item.appTime,


                    ),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('User ID not found in preferences.')),
                );
              }
            }
                : null,
            title: Text(item.name),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () async {
                    final Uri dialUri = Uri(scheme: 'tel', path: item.mob);
                    try {
                      await launchUrl(dialUri);
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Could not open dialer.')),
                      );
                    }
                  },
                  child: Text(
                    "Mobile: ${item.mob}",
                    style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
                  ),
                ),
                Text("Address: ${item.address}"),
                Text("Date: ${item.appDate} | Time: ${item.appTime}"),
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: "Services : ",
                        style: TextStyle(
                          fontWeight: FontWeight.bold, // <-- Highlight (bold)
                          color: Colors.black, // <-- Color of "Services :"
                        ),
                      ),
                      TextSpan(
                        text: item.appoinment_service,
                        style: TextStyle(
                          color: Color(0XFF434c5e), // <-- Normal text
                        ),
                      ),
                    ],
                  ),
                ),

                if (item.remarks != '')
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: "Note : ",
                          style: TextStyle(
                            fontWeight: FontWeight.bold, // <-- Highlight (bold)
                            color: Colors.black, // <-- Color of "Note :"
                          ),
                        ),
                        TextSpan(
                          text: item.remarks,
                          style: TextStyle(
                            color: Color(0XFF434c5e), // <-- Normal text
                          ),
                        ),
                      ],
                    ),
                  ),
                if (showReached)
                GestureDetector(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text('Confirm'),
                        content: Text('Have you reached the destination?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context), // Close dialog
                            child: Text('No'),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context); // Close dialog
                              markReachedDestination(item.id, item.appoinment);
                              print('Land on Yes function');// Call the function on confirmation
                            },
                            child: Text('Yes'),
                          ),
                        ],
                      ),
                    );
                  },
                  child: Text(
                    'Reached Destination',
                    style: TextStyle(
                      color: Color(0Xff0043f2),
                      fontWeight: FontWeight.bold,
                      decoration: TextDecoration.underline,
                      decorationThickness: 1.5,
                      decorationStyle: TextDecorationStyle.solid,
                      height: 1.5, // Adds space below the text, lifting it slightly above the underline
                    ),
                  ),
                )
              ],
            ),
            trailing: IconButton(
              icon: Icon(Icons.location_on, color: Colors.red),
              onPressed: () async {
                String mapUrl = item.map;
                try {
                  await launchUrl(Uri.parse(mapUrl), mode: LaunchMode.externalApplication);
                } catch (e) {
                  print("Could not launch the URL: $e");
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not open the map.')),
                  );
                }
              },
            ),
          ),
        );
      },
    );
  }
}
