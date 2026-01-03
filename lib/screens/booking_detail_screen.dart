import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:service_hood_frontend/utils/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class BookingDetailScreen extends StatefulWidget {
  final Map<String, dynamic> booking;

  const BookingDetailScreen({super.key, required this.booking});

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  bool isUpdating = false;
  late String baseUrl = "";

  @override
  void initState() {
    super.initState();
    loadBaseUrl();
  }

  Future<void> loadBaseUrl() async {
    baseUrl = await ApiConfig.getBaseUrl();
    setState(() {});
  }

  Future<void> updateStatus(String newStatus) async {
    if (baseUrl.isEmpty) return;

    setState(() => isUpdating = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");
      final id = widget.booking["_id"];

      final response = await http.put(
        Uri.parse("$baseUrl/bookings/$id/status"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"status": newStatus}),
      );

      if (response.statusCode == 200) {
        Navigator.pop(context, true);
      }
    } catch (e) {}

    setState(() => isUpdating = false);
  }

  Color statusColor(String s) {
    if (s == "accepted") return Colors.greenAccent.withOpacity(0.9);
    if (s == "rejected") return Colors.redAccent.withOpacity(0.9);
    return Colors.orangeAccent.withOpacity(0.9);
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;

    return Scaffold(
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        title: const Text("Booking Details"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),

      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset("assets/bg_login.jpg", fit: BoxFit.cover),
          ),

          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.45)),
          ),

          SingleChildScrollView(
            padding: const EdgeInsets.only(top: 120, bottom: 40),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 18),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24),
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    b["customerName"],
                    style: const TextStyle(
                      fontSize: 26,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  _info("Phone", b["phone"]),
                  _info("Address", b["address"]),

                  if ((b["note"] ?? "").toString().isNotEmpty)
                    _info("Note", b["note"]),

                  _info("Date", b["date"]?.toString().split('T')[0]),

                  const SizedBox(height: 10),

                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: statusColor(b["status"]),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      b["status"].toUpperCase(),
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  if (b["status"] == "pending")
                    Column(
                      children: [
                        _button("Accept", Colors.greenAccent, () {
                          updateStatus("accepted");
                        }),
                        const SizedBox(height: 10),
                        _button("Reject", Colors.redAccent, () {
                          updateStatus("rejected");
                        }),
                      ],
                    )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _info(String title, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        "$title: $value",
        style: const TextStyle(color: Colors.white70, fontSize: 16),
      ),
    );
  }

  Widget _button(String text, Color color, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: isUpdating ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: isUpdating
            ? const CircularProgressIndicator(color: Colors.black)
            : Text(
                text,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
              ),
      ),
    );
  }
}
