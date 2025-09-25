import 'dart:io';

import 'package:citi/screen/custom_drawer.dart';
import 'package:citi/screen/pdf_viewer.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:path_provider/path_provider.dart'; // for getting app directory
import 'package:permission_handler/permission_handler.dart'; // for handling storage permission
import 'package:open_file/open_file.dart'; // for opening the PDF file
import 'package:dio/dio.dart'; // for downloading the PDF

class LeadClosureReport extends StatefulWidget {
  const LeadClosureReport({super.key});

  @override
  State<LeadClosureReport> createState() => _LeadClosureReportState();
}

class _LeadClosureReportState extends State<LeadClosureReport> {
  bool isLoading = true;
  // NEW: track loading state for each invoice button by index
  Set<int> loadingInvoices = {};
  String userName = '';
  List<dynamic> months = [];
  List<dynamic> years = [];
  List<dynamic> inv_list = [];
  double before_discount = 0;
  double discount = 0;
  double amt = 0;
  double cash = 0;
  double online_self = 0;
  double online_current = 0;
  double exp = 0;
  bool isDownloadingInvoice = false;
  int selectedMonth = DateTime.now().month;
  int selectedYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    loadUserNameAndData();
  }

  Future<void> loadUserNameAndData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      userName = prefs.getString('userName') ?? '';
    });

    await fetchLead(month: selectedMonth, year: selectedYear);
  }

  Future<void> fetchLead({int? month, int? year}) async {
    setState(() => isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';

    final body = {'user_id': userId};
    if (month != null && year != null) {
      body['month'] = month.toString();
      body['year'] = year.toString();
    }
    print('Fetching lead for userId: $userId, month: $month, year: $year');
    final response = await http.post(
      Uri.parse("https://krishnatechslg.co.in/citystyle/native_app/lead_report.php?subject=lead&action=report"),
      body: body,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() {
        inv_list = data['inv_list'] ?? [];
        months = data['ms_month'] ?? [];
        years = data['ms_year'] ?? [];
        before_discount = (data['before_discount'] ?? 0).toDouble();
        discount = (data['discount'] ?? 0).toDouble();
        amt = (data['amt'] ?? 0).toDouble();
        cash = (data['cash'] ?? 0).toDouble();
        online_self = (data['online_self'] ?? 0).toDouble();
        online_current = (data['online_current'] ?? 0).toDouble();
        exp = (data['exp'] ?? 0).toDouble();
        isLoading = false;
      });
      print('Response: ${response.body}');

    } else {
      setState(() => isLoading = false);
    }
  }



  void showInvoiceError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> downloadAndOpenPDF(BuildContext context, String url) async {
    try {
      // Request permissions on Android only
      if (Platform.isAndroid) {
        var status = await Permission.storage.request();
        if (!status.isGranted) {
          var manageStorage = await Permission.manageExternalStorage.request();
          if (!manageStorage.isGranted) {
            showInvoiceError(context, "Storage permission denied");
            return;
          }
        }
      }

      // Get temporary directory and file path
      final dir = await getTemporaryDirectory();
      String fileName = url.split('/').last;
      String filePath = "${dir.path}/$fileName";

      // Download the file
      final dio = Dio();
      await dio.download(url, filePath);

      // Open the file
      final openResult = await OpenFile.open(filePath);
      if (openResult.type != ResultType.done) {
        showInvoiceError(context, "Failed to open file: ${openResult.message}");
      }
    } catch (e) {
      showInvoiceError(context, "Failed to download/open PDF: $e");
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
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: isLoading
            ? Center(child: CircularProgressIndicator())
            : Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: selectedMonth,
                    items: months
                        .map<DropdownMenuItem<int>>((month) => DropdownMenuItem<int>(
                      value: month['id'],
                      child: Text(month['value']),
                    ))
                        .toList(),
                    decoration: InputDecoration(labelText: 'Month'),
                    onChanged: (value) {
                      setState(() => selectedMonth = value!);
                      fetchLead(month: selectedMonth, year: selectedYear);
                    },
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: selectedYear,
                    items: years
                        .map<DropdownMenuItem<int>>((year) => DropdownMenuItem<int>(
                      value: year['year'],
                      child: Text(year['year'].toString()),
                    ))
                        .toList(),
                    decoration: InputDecoration(labelText: 'Year'),
                    onChanged: (value) {
                      setState(() => selectedYear = value!);
                      fetchLead(month: selectedMonth, year: selectedYear);
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Expanded(
              child: inv_list.isEmpty
                  ? Center(child: Text("No records found"))
                  : ListView.separated(
                itemCount: inv_list.length,
                separatorBuilder: (context, index) => Divider(thickness: 1),
                itemBuilder: (context, index) {
                  final item = inv_list[index];
                  return Card(
                    elevation: 2,
                    margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    color: Colors.grey[50],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Row with serial number and client name
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.blue.shade700,
                                child: Text(
                                  '${index + 1}',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item['name'] ?? '',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: Colors.teal.shade800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),

                          // Wrap layout for key-value display
                          Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            children: [
                              buildKeyValueCompact("Inv Date", item['voucher_date']),
                              buildKeyValueCompact("Inv Number", item['bill_no']),
                              buildKeyValueCompact("Before Discount", "₹${item['before_discount']}"),
                              buildKeyValueCompact("Discount", "₹${item['discount']}"),

                              // Highlighted Payable


                              buildKeyValueCompact("Cash", "₹${item['cash']}"),
                              buildKeyValueCompact("Online Self", "₹${item['online_self']}"),
                              buildKeyValueCompact("Online Current", "₹${item['online_current']}"),
                              buildKeyValueCompact("Exp Amount", "₹${item['exp']}"),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  // Highlighted Payable Amount
                                  Text(
                                    "Payable: ₹${item['amt']}",
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green[800], // You can choose your own highlight color
                                    ),
                                  ),

                                  // Invoice Button aligned right
                                  GestureDetector(
                                    onTap: () async {
                                      setState(() {
                                        isDownloadingInvoice = true;
                                        isLoading = true;
                                      });
                                      print('Full item: $item');


                                      final prefs = await SharedPreferences.getInstance();
                                      final userId = prefs.getString('userId') ?? '';

                                      final appointmentId = item['appoinment'] ?? '';
                                      final rand1 = item['rand1'] ?? '';
                                      final rand2 = item['rand2'] ?? '';
                                      final rand3 = item['rand3'] ?? '';
                                      final inv = item['inv'] ?? '';
                                      print('Sending data:');
                                      print({
                                        'user_id': userId,
                                        'appoinment': appointmentId,
                                        'rand1': rand1,
                                        'rand2': rand2,
                                        'rand3': rand3,
                                        'inv': inv,
                                      });
                                      final response = await http.post(
                                        Uri.parse('https://krishnatechslg.co.in/citystyle/native_app/generate_inv.php?subject=lead&action=report'),
                                        body: {
                                          'user_id': userId,
                                          'appoinment': appointmentId,
                                          'rand1': rand1,
                                          'rand2': rand2,
                                          'rand3': rand3,
                                          'inv': inv,
                                        },
                                      );

                                      if (response.statusCode == 200) {
                                        final result = jsonDecode(response.body);
                                        if (result['success'] == 1) {
                                          final pdfUrl = result['inv'];




                                          if (pdfUrl == null || pdfUrl.isEmpty) {
                                            showInvoiceError(context, "Invalid PDF URL");
                                            return;
                                          }

                                          await downloadAndOpenPDF(context, pdfUrl);


                                      setState(() {
                                      isDownloadingInvoice = false;
                                      isLoading=false;
                                      });



                                          // Open PDF in browser or in app (choose one)

                                          // Option 1: Launch in browser
                                         /*
                                           if (await canLaunchUrl(Uri.parse(pdfUrl))) {
                                             await launchUrl(Uri.parse(pdfUrl), mode: LaunchMode.externalApplication);
                                           }
*/
                                          // Option 2: Push to PDF Viewer Page (preferred)

                                          /*
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => PDFViewerPage(url: pdfUrl),
                                            ),
                                          );
*/


                                        } else {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('Failed: ${result['message']}')),
                                          );
                                        }
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Error occurred while generating invoice.')),
                                        );
                                      }
                                    },

                                    child: Container(
                                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Color(0xFF6741d9),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        "Invoice",
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),


            SizedBox(height: 10),
            Card(
              elevation: 4,
              color: Colors.grey[100],
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    Text("Summary", style: TextStyle(fontWeight: FontWeight.bold)),
                    Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Before Discount: ₹$before_discount"),
                        Text("Discount: ₹$discount"),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Payable: ₹$amt"),
                        Text("Cash: ₹$cash"),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Online Self: ₹$online_self"),
                        Text("Online Current: ₹$online_current"),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Total Expense: ₹$exp"),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget buildKeyValue(String key, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: Text("$key:", style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(flex: 5, child: Text(value ?? "")),
        ],
      ),
    );
  }
  Widget buildKeyValueCompact(String key, String? value) {
    return SizedBox(
      width: 150,
      child: Text(
        "$key: ${value ?? ''}",
        style: TextStyle(
          fontSize: 12.5,
          height: 1.3,
          color: Colors.black87,
        ),
      ),
    );
  }

}
