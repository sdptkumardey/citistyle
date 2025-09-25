import 'package:citi/screen/custom_drawer.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

class AttendanceReport extends StatefulWidget {
  const AttendanceReport({super.key});

  @override
  State<AttendanceReport> createState() => _AttendanceReportState();
}

class _AttendanceReportState extends State<AttendanceReport> {
  bool isLoading = true;
  String userName = '';
  List<dynamic> attendanceList = [];
  List<dynamic> months = [];
  List<dynamic> years = [];
  Map<String, dynamic> summary = {};
  int selectedMonth = DateTime.now().month;
  int selectedYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    loadUserNameAndData();
  }

  Future<void> loadUserNameAndData() async {
    final prefs = await SharedPreferences.getInstance();
    userName = prefs.getString('userName') ?? '';
    await fetchAttendanceData(); // Initial load without month/year
  }

  Future<void> fetchAttendanceData({int? month, int? year}) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';

    final body = {'user_id': userId};
    if (month != null && year != null) {
      body['month'] = month.toString();
      body['year'] = year.toString();
    }

    final response = await http.post(
      Uri.parse("https://krishnatechslg.co.in/citystyle/native_app/att_report.php?subject=att&action=report"),
      body: body,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() {
        attendanceList = data['emp_att'] ?? [];
        months = data['ms_month'] ?? [];
        years = data['ms_year'] ?? [];
        summary = data['summary'] ?? {};
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  Color lightenColor(Color color, [double amount = 0.9]) {
    assert(amount >= 0 && amount <= 1);
    return Color.lerp(color, Colors.white, amount)!;
  }

  Color getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PRESENT':
        return Colors.green;
      case 'ABSENT':
        return Colors.red;
      case 'CL':
        return Colors.blue;
      case 'WEEKLY OFF':
        return Colors.orange;
      case 'MEDICAL':
        return Colors.purple;
      case 'HOLIDAY':
        return Colors.teal;
      case 'LWP':
        return Colors.brown;
      default:
        return Colors.grey;
    }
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
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text('Attendance Report', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: selectedMonth,
                    onChanged: (value) {
                      setState(() {
                        selectedMonth = value!;
                      });
                    },
                    items: months
                        .map<DropdownMenuItem<int>>((month) => DropdownMenuItem<int>(
                      value: month['id'],
                      child: Text(month['value']),
                    ))
                        .toList(),
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: selectedYear,
                    onChanged: (value) {
                      setState(() {
                        selectedYear = value!;
                      });
                    },
                    items: years
                        .map<DropdownMenuItem<int>>((year) => DropdownMenuItem<int>(
                      value: year['year'],
                      child: Text(year['year'].toString()),
                    ))
                        .toList(),
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF80174f),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8), // Smaller padding
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                      minimumSize: Size(0, 36), // Minimum height
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap, // Shrinks clickable area
                    ),
                    label: Text(
                      "Search",
                      style: TextStyle(fontSize: 12), // Smaller text
                    ),
                    onPressed: () {
                      setState(() {
                        isLoading = true;
                      });
                      fetchAttendanceData(month: selectedMonth, year: selectedYear);
                    },
                  ),
                ),


              ],
            ),

            SizedBox(height: 10),

            SizedBox(height: 20),
            Expanded(
              child: attendanceList.isEmpty
                  ? Center(child: Text('No attendance data available.'))
                  : ListView.builder(
                itemCount: attendanceList.length,
                itemBuilder: (context, index) {
                  final item = attendanceList[index];
                  DateFormat inputFormat = DateFormat('dd/MM/yyyy HH:mm');
                  DateTime date = inputFormat.parse(item['att_date']);
                  String formattedDate = DateFormat('dd MMM yyyy').format(date);
                  String status = item['status'] ?? 'UNKNOWN';

                  return Card(
                    color: lightenColor(getStatusColor(status)),
                    child: ListTile(
                      title: Text(formattedDate),
                      trailing: Text(
                        status,
                        style: TextStyle(
                          color: getStatusColor(status),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 10),
            Text('Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: summary.entries.map((entry) {
                return Chip(
                  backgroundColor: lightenColor(getStatusColor(entry.key), 0.85),
                  label: Text(
                    '${entry.key}: ${entry.value}',
                    style: TextStyle(color: getStatusColor(entry.key)),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
