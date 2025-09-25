import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'invoice_page.dart';

class ManualEntryPage extends StatefulWidget {
  const ManualEntryPage({Key? key}) : super(key: key);

  @override
  State<ManualEntryPage> createState() => _ManualEntryPageState();
}

class _ManualEntryPageState extends State<ManualEntryPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _mobCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController();

  bool isLoading = false;

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString("userId") ?? "";

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
      );

      final response = await http.post(
        Uri.parse("https://krishnatechslg.co.in/citystyle/native_app/manual_entry.php?subject=ack&action=save"),
        body: {
          "user_id": userId,
          "lat": position.latitude.toString(),
          "lon": position.longitude.toString(),
          "name": _nameCtrl.text.trim(),
          "mob": _mobCtrl.text.trim(),
          "address": _addressCtrl.text.trim(),
        },
      );

      final result = jsonDecode(response.body);
      if (result["success"] == 1 && result["ms_inv"].isNotEmpty) {
        final data = result["ms_inv"][0];
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => InvoicePage(
              id: data["id"],
              appointment: data["appoinment"],
              userId: userId,
              client: data["client"],
              name: data["name"],
              mob: data["mob"],
              address: data["address"],
              appDate: data["app_date"],
              appTime: data["app_time"],
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to save entry")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Manual Entry", style: TextStyle(color: Colors.white),),
        backgroundColor: const Color(0xFF80174f),
        iconTheme: const IconThemeData(color: Colors.white), // ✅ makes back arrow white
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: "Name"),
                validator: (val) =>
                val == null || val.trim().isEmpty ? "Name is required" : null,
              ),
              TextFormField(
                controller: _mobCtrl,
                decoration: const InputDecoration(labelText: "Mobile"),
                keyboardType: TextInputType.phone,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return "Mobile is required";
                  } else if (!RegExp(r'^[0-9]{10}$').hasMatch(val)) {
                    return "Enter valid 10-digit mobile number";
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _addressCtrl,
                decoration: const InputDecoration(labelText: "Address"),
                validator: (val) =>
                val == null || val.trim().isEmpty ? "Address is required" : null,
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF80174f),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    "Save Entry",
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
