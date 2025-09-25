import 'dart:io';
import 'dart:math';

import 'package:citi/screen/custom_drawer.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:citi/services/invoice_data_service.dart';
import 'package:citi/screen/welcome_screen.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:lottie/lottie.dart';
import 'package:path_provider/path_provider.dart'; // for getting app directory
import 'package:permission_handler/permission_handler.dart'; // for handling storage permission
import 'package:open_file/open_file.dart'; // for opening the PDF file
import 'package:dio/dio.dart'; // for downloading the PDF
class SelectedService {
  final String catId;
  final String catName;
  final String itemId;
  final String itemName;
  final double itemPrice;
  int quantity;

  SelectedService({
    required this.catId,
    required this.catName,
    required this.itemId,
    required this.itemName,
    required this.itemPrice,
    required this.quantity,
  });

  double get totalAmount => itemPrice * quantity;

  Map<String, dynamic> toJson() {
    return {
      'cat_id': catId,
      'cat_name': catName,
      'item_id': itemId,
      'item_name': itemName,
      'item_price': itemPrice,
      'quantity': quantity,
      'total_amount': totalAmount,
    };
  }
}

class InvoicePage extends StatefulWidget {
  final String id;
  final String appointment;
  final String userId;
  final String client;
  final String name;
  final String mob;
  final String address;
  final String appDate;
  final String appTime;

  const InvoicePage({
    Key? key,
    required this.id,
    required this.appointment,
    required this.userId,
    required this.client,
    required this.name,
    required this.mob,
    required this.address,
    required this.appDate,
    required this.appTime
  }) : super(key: key);

  @override
  State<InvoicePage> createState() => _InvoicePageState();
}

class _InvoicePageState extends State<InvoicePage> {
  String userName = '';
  bool _isLoading = true;
  List<SelectedService> selectedServices = [];
  TextEditingController discountController = TextEditingController(text: '0');
  double subTotal = 0.0;
  double discount = 0.0;
  double finalTotal = 0.0;
  double cash = 0.0;
  double onlineCurrent = 0.0;
  double onlineSelf = 0.0;
  double currentDue = 0.0;
  String id = '';
  String appointment = '';
  String userId = '';
  String client = '';
  String name = '';
  String mob = '';
  String address = '';
  String appDate = '';
  String appTime = '';



  List<Map<String, dynamic>> selectedExpenses = [];
  double totalExpense = 0.0;


  final TextEditingController cashController = TextEditingController();
  final TextEditingController onlineCurrentController = TextEditingController();
  final TextEditingController onlineSelfController = TextEditingController();


  double get totalAmount {
    final subtotal = selectedServices.fold<double>(0.0, (sum, item) => sum + item.totalAmount);
    var discount = double.tryParse(discountController.text) ?? 0.0;
    double total = (subtotal - discount).clamp(0, double.infinity);

    setState(() {
      subTotal = selectedServices.fold<double>(0.0, (sum, item) => sum + item.totalAmount);
      discount = double.tryParse(discountController.text) ?? 0.0;
      finalTotal = (subTotal - discount).clamp(0, double.infinity);
    });

    return total;
  }

  void calculateTotals() {
    double subtotal = selectedServices.fold<double>(0.0, (sum, item) => sum + item.totalAmount);
    double discount = double.tryParse(discountController.text) ?? 0.0;
    double total = (subtotal - discount).clamp(0, double.infinity);



    setState(() {
      subTotal = subtotal;
      this.discount = discount;
      finalTotal = total;
      updatePaymentValues();
    });

    // Debugging: Print to see if values are updated
    print('Subtotal: $subTotal');
    print('Discount: $discount');
    print('Final Total: $finalTotal');
  }

  void updatePaymentValues() {
    setState(() {
      cash = double.tryParse(cashController.text) ?? 0.0;
      onlineCurrent = double.tryParse(onlineCurrentController.text) ?? 0.0;
      onlineSelf = double.tryParse(onlineSelfController.text) ?? 0.0;
      double totalPaid = cash + onlineCurrent + onlineSelf;
      currentDue = (finalTotal - totalPaid).clamp(0.0, double.infinity);
    });
  }

  void updateTotalExpense() {
    totalExpense = selectedExpenses.fold(0.0, (sum, item) => sum + item['amount']);
  }
  void showError(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Error"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    discountController.dispose();
    super.dispose();
  }


  @override
  void initState() {
    super.initState();
    loadUserNameAndData();
    loadInvoiceData(widget.userId).then((_) {
      setState(() {
        _isLoading = false;
      //  id = widget.id;
        id = widget.id;
appointment = widget.appointment;
userId = widget.userId;
client = widget.client;
name = widget.name;
mob = widget.mob;
address = widget.address;
appDate = widget.appDate;
appTime = widget.appTime;
      }


      );
    });// assuming you pass userId to the page
    print('Invoice ID: ${widget.id}');
    print('Appointment: ${widget.appointment}');
    print('User ID: ${widget.userId}');
  }

  Future<void> loadUserNameAndData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      userName = prefs.getString('userName') ?? '';
    });
  }

  Future<void> loadInvoiceData(String userId) async {
    final service = InvoiceDataService();

    if (!service.isDataLoaded) {
      final response = await http.post(
        Uri.parse('https://krishnatechslg.co.in/citystyle/native_app/item.php?subject=item&action=show'),
        body: {'user_id': userId},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        service.setData(
          item: data['ms_item'] ?? [],
          exp: data['ms_exp'] ?? [],
        );
      } else {
        throw Exception('Failed to load invoice data');
      }
      print('Data not loaded');
    }
    else
      {
        print('Data already loaded');
      }
  }


  Future<void> saveInvoiceData() async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    Map<String, dynamic> dataToSend = {
      'id': id,
      'appointment': appointment,
      'user_id': userId,
      'client': client,
      'name': name,
      'mob': mob,
      'address': address,
      'app_date': appDate,
      'app_time': appTime,
      'sub_total': subTotal,
      'discount': discount,
      'final_total': finalTotal,
      'cash': cash,
      'online_current': onlineCurrent,
      'online_self': onlineSelf,
      'current_due': currentDue,
      'total_expense': totalExpense,
      'expenses': selectedExpenses,
      'services': selectedServices.map((service) => service.toJson()).toList(),
    };

    final url = Uri.parse("https://krishnatechslg.co.in/citystyle/native_app/invoice.php?subject=inv&action=save");

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(dataToSend),
      );

      Navigator.of(context).pop(); // Dismiss loading

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        print(result);

        if (result['success'] == 1) {
          // ✅ Clear selected data
          setState(() {
            selectedServices.clear();
            selectedExpenses.clear();
          });

          String? invoiceLink = result['inv']; // Extract invoice link

          // ✅ Show AwesomeDialog on success
          AwesomeDialog(
            context: context,
            dialogType: DialogType.success,
            animType: AnimType.scale,
            title: 'Success',
            desc: 'Invoice saved successfully.',
            customHeader: Lottie.asset(
              'images/Animation-1745495751270.json', // Your success animation path
              height: 100,
              repeat: false,
            ),
            btnOkText: "Home",
            btnCancelText: "Download Invoice",
            btnOkOnPress: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                    (route) => false,
              );
            },
            btnCancelOnPress: () async {
              if (invoiceLink != null) {
                await downloadAndOpenPDF(invoiceLink);
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                      (route) => false,
                );
              } else {
                showInvoiceError("Invoice link not found.");
              }
            },
            btnOkColor: Colors.green,
            btnCancelColor: Colors.blue,
          ).show();
        } else {
          showInvoiceError("Server response error: ${result['message'] ?? 'Unknown error'}");
        }
      } else {
        showInvoiceError("Server returned status code: ${response.statusCode}");
      }
    } catch (e) {
      Navigator.of(context).pop(); // Dismiss loading on exception
      showInvoiceError("Exception occurred: $e");
    }
  }

  Future<void> downloadAndOpenPDF(String url) async {
    try {
      // Request permissions
      if (Platform.isAndroid) {
        var status = await Permission.storage.request();
        if (!status.isGranted) {
          var manageStorage = await Permission.manageExternalStorage.request();
          if (!manageStorage.isGranted) {
            showInvoiceError("Storage permission denied");
            return;
          }
        }
      }

      // Download the file to app's private temp directory
      final dir = await getTemporaryDirectory();
      String fileName = url.split('/').last;
      String filePath = "${dir.path}/$fileName";

      final Dio dio = Dio();
      await dio.download(url, filePath);

      // Open the downloaded file
      final openResult = await OpenFile.open(filePath);
      if (openResult.type != ResultType.done) {
        showInvoiceError("Failed to open file: ${openResult.message}");
      }
    } catch (e) {
      showInvoiceError("Failed to download/open PDF: $e");
    }
  }


  void showInvoiceError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }



  void showAddServiceDialog(BuildContext context)  async {
    final invoiceData = InvoiceDataService();
    final items = invoiceData.msItem;

    String? selectedItemName;
    Map<String, dynamic>? selectedItem;
    TextEditingController searchController = TextEditingController();
    TextEditingController quantityController = TextEditingController(text: '1');

    final selectedService = await showDialog<SelectedService>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final suggestions = (items ?? []).where((item) {
              final query = searchController.text.toLowerCase();
              return item['item_name'].toLowerCase().contains(query) ||
                  item['cat_name'].toLowerCase().contains(query);
            }).toList();

            return AlertDialog(
              title: Text("Select Service"),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(labelText: "Search Service"),
                      onChanged: (_) => setState(() {}),
                    ),
                    if (searchController.text.isNotEmpty)
                      ...suggestions.map((item) => ListTile(
                        title: Text(item['item_name']),
                        subtitle: Text(item['cat_name']),
                        onTap: () {
                          setState(() {
                            selectedItemName = item['item_name'];
                            selectedItem = item;
                            searchController.text = selectedItemName!;
                          });
                        },
                      )),
                    if (selectedItem != null) ...[
                      SizedBox(height: 16),
                      Text("Price: ₹${selectedItem!['item_price']}"),
                      SizedBox(height: 10),
                      TextField(
                        controller: quantityController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: "Number of Services"),
                        onChanged: (_) => setState(() {}),
                      ),
                      SizedBox(height: 10),
                      Text("Amount: ₹${(double.tryParse(selectedItem!['item_price']) ?? 0) * (int.tryParse(quantityController.text) ?? 1)}"),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  child: Text("Cancel"),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                if (selectedItem != null)
            ElevatedButton(
            child: Text("OK"),
            onPressed: () {
            final newService = SelectedService(
            catId: selectedItem!['cat_id'],
            catName: selectedItem!['cat_name'],
            itemId: selectedItem!['item_id'],
            itemName: selectedItem!['item_name'],
            itemPrice: double.parse(selectedItem!['item_price']),
            quantity: int.tryParse(quantityController.text) ?? 1,
            );
            Navigator.of(context).pop(newService); // Return the service
            },
            ),

              ],
            );
          },
        );
      },
    );
    if (selectedService != null) {
      setState(() {
        selectedServices.add(selectedService);
        calculateTotals();
      });
    }
  }
  void showAddExpenseDialog(BuildContext context) {
    final invoiceData = InvoiceDataService();
    final expenseList = invoiceData.msExp; // Ensure this is already loaded

    String? selectedExpenseName;
    String? selectedExpenseId;
    TextEditingController amountController = TextEditingController();
    TextEditingController remarksController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Add Expense"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                items: (expenseList ?? []).map<DropdownMenuItem<String>>((expense) {
                  return DropdownMenuItem<String>(
                    value: expense['id'],
                    child: Text(expense['name']),
                  );
                }).toList(),
                onChanged: (value) {
                  selectedExpenseId = value;
                  final selectedExpense = (expenseList ?? []).firstWhere(
                        (e) => e['id'] == value,
                    orElse: () => {'name': ''},
                  );
                  selectedExpenseName = selectedExpense['name'];
                },
                decoration: InputDecoration(labelText: "Expense Head"),
              ),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: "Amount"),
              ),
              TextField(
                controller: remarksController,
                decoration: InputDecoration(labelText: "Remarks (optional)"),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                if (selectedExpenseId != null && amountController.text.isNotEmpty) {
                  setState(() {
                    selectedExpenses.add({
                      'expense_id': selectedExpenseId,
                      'expense_name': selectedExpenseName ?? '',
                      'amount': double.tryParse(amountController.text) ?? 0.0,
                      'remarks': remarksController.text,
                    });
                    updateTotalExpense();
                  });
                  Navigator.of(context).pop();
                }
              },
              child: Text("OK"),
            ),
          ],
        );
      },
    );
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
        body: _isLoading
            ? Center(child: CircularProgressIndicator()) // 👈 Show loader
            : Stack(
          children: [
            // Scrollable Content
            Padding(
              padding: const EdgeInsets.only(bottom: 90.0), // Reserve space for footer
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Customer Info
                      Container(
                        padding: EdgeInsets.symmetric(vertical: 10.0, horizontal: 15.0),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Color(0Xfff8e7f0),
                          borderRadius: BorderRadius.circular(6.0),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Name : ${widget.name}',
                                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0Xff730741))),
                            Text('Contact : ${widget.mob}',
                                style: TextStyle(fontSize: 16, color: Color(0Xff730741))),
                            Text('Address : ${widget.address}',
                                style: TextStyle(fontSize: 16, color: Color(0Xff730741))),

                          ],
                        ),
                      ),

                      SizedBox(height: 20),

                      // Add Service Button
                      GestureDetector(
                        onTap: () => showAddServiceDialog(context),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Color(0XFFcce2fa),
                            borderRadius: BorderRadius.circular(6.0),
                          ),
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(vertical: 12.0),
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_circle, color: Color(0XFF0478ef)),
                                SizedBox(width: 8.0),
                                Text(
                                  "Add Services",
                                  style: TextStyle(color: Color(0XFF0478ef), fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: 20),

                      // List of Selected Services
                      ListView.builder(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        itemCount: selectedServices.length,
                        itemBuilder: (context, index) {
                          final service = selectedServices[index];
                          return Card(
                            margin: EdgeInsets.symmetric(vertical: 6.0),
                            child: Padding(
                              padding: const EdgeInsets.all(10.0),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(service.itemName,
                                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                        SizedBox(height: 4),
                                        Text('(${service.catName})',
                                            style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                                        SizedBox(height: 4),
                                        Text('₹${service.itemPrice} × ${service.quantity}',
                                            style: TextStyle(fontSize: 14)),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    children: [
                                      Text(
                                        '₹${service.totalAmount.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          color: Colors.green[800],
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(Icons.delete, color: Colors.red),
                                        onPressed: () {
                                          setState(() {
                                            selectedServices.removeAt(index);
                                            calculateTotals();
                                          });
                                        },
                                      ),
                                    ],
                                  )
                                ],
                              ),
                            ),
                          );
                        },
                      ),



                      SizedBox(height: 20),



                      if(finalTotal>0)Container(
                        padding: EdgeInsets.all(12.0),
                        decoration: BoxDecoration(
                          color: Color(0XFFF6F6F6),
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Discount (Flat Amount)", style: TextStyle(fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            TextField(
                              controller: discountController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                prefixText: "₹ ",
                                border: OutlineInputBorder(),
                              ),
                              onChanged: (_) => setState(() {
                                calculateTotals();

                              }),
                            ),
                          ],
                        ),
                      ),

                      if(finalTotal>0)Container(
                        width: double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Subtotal: $subTotal',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF80174f),
                              ),
                            ),
                            Text(
                              'Discount: $discount',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF80174f),
                              ),
                            ),
                            Text(
                              'Payable : $finalTotal',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF80174f),
                              ),
                            ),
                          ],
                        ),
                      ),






if(finalTotal>0)
                      Divider(thickness: 1, color: Colors.grey),
                      if(finalTotal>0)SizedBox(height: 20),
                      if(finalTotal>0)Text("Payment Update", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF80174f))),
                      if(finalTotal>0)SizedBox(height: 12),
                      if(finalTotal>0)Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Cash"),
                                TextField(
                                  controller: cashController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(border: OutlineInputBorder()),
                                  onChanged: (_) => updatePaymentValues(),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Online Current"),
                                TextField(
                                  controller: onlineCurrentController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(border: OutlineInputBorder()),
                                  onChanged: (_) => updatePaymentValues(),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Online Self"),
                                TextField(
                                  controller: onlineSelfController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(border: OutlineInputBorder()),
                                  onChanged: (_) => updatePaymentValues(),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if(finalTotal>0)SizedBox(height: 12),
                      if(finalTotal>0)Align(
                        alignment: Alignment.centerRight,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text("Current Due: ₹$currentDue", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF80174f))),
                            Text("Total Paid: ₹${(cash + onlineCurrent + onlineSelf).toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF80174f))),
                          ],
                        ),
                      ),

                      SizedBox(height: 10),
                      GestureDetector(
                        onTap: () => showAddExpenseDialog(context),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Color(0XFFcce2fa),
                            borderRadius: BorderRadius.circular(6.0),
                          ),
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(vertical: 12.0),
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_circle, color: Color(0XFF0478ef)),
                                SizedBox(width: 8.0),
                                Text(
                                  "Add Expense",
                                  style: TextStyle(color: Color(0XFF0478ef), fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if(totalExpense>0)SizedBox(height: 8),
                      if(totalExpense>0)Text(
                        "Expenses",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF80174f)),
                      ),
                      if(totalExpense>0)SizedBox(height: 8),
                      if(totalExpense>0)...selectedExpenses.map((exp) {
                        return Card(
                          margin: EdgeInsets.symmetric(vertical: 4.0),
                          child: ListTile(
                            title: Text("${exp['expense_name']} - ₹${exp['amount']}"),
                            subtitle: exp['remarks'].isNotEmpty ? Text("Remarks: ${exp['remarks']}") : null,
                            trailing: IconButton(
                              icon: Icon(Icons.delete, color: Colors.red),
                              onPressed: () {
                                setState(() {
                                  selectedExpenses.remove(exp);
                                  updateTotalExpense();
                                });
                              },
                            ),
                          ),
                        );
                      }).toList(),
                      if(totalExpense>0)SizedBox(height: 8),
                      if(totalExpense>0)Text(
                        "Total Expense: ₹$totalExpense",
                        style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF80174f)),
                      ),



                    ],
                  ),
                ),
              ),
            ),

            // Fixed Footer
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Total Column
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Payable Amount',
                            style: TextStyle(fontSize: 12, color: Colors.grey[700])),
                        SizedBox(height: 4),
                        Text(
                            '₹${totalAmount.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF80174f),
                          ),
                        ),
                      ],
                    ),

                    // Save Button
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF80174f),
                        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
    onPressed: () {
    if (subTotal > 0 && currentDue == 0) {
    saveInvoiceData();
    } else {
    ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
    content: Text("Please Do the invoice and payment update properly"),
    backgroundColor: Colors.red,
    ),
    );
    }
    },
                      child: Text('SAVE',
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold)),
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
    );
  }
}



