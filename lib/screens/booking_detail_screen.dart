import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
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
  final String baseUrl = "http://192.168.1.130:5000/api";

  Future<void> updateStatus(String newStatus) async {
    setState(() => isUpdating = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      if (token == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Please login again")));
        return;
      }

      final bookingId = widget.booking["_id"];

      final response = await http.put(
        Uri.parse("$baseUrl/bookings/$bookingId/status"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"status": newStatus}),
      );

      if (response.statusCode == 200) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Booking $newStatus successfully")),
        );
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Failed: ${response.body}")));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }

    setState(() => isUpdating = false);
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;

    // Fix: Customer mapping always safe
    final customer = (booking["customer"] is Map) ? booking["customer"] : {};

    // Fix: Service may come as STRING, not object → avoid crash
    final service = (booking["service"] is Map) ? booking["service"] : {};

    return Scaffold(
      appBar: AppBar(
        title: const Text("Booking Details"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Customer Name: ${booking["customerName"] ?? "N/A"}",
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              "Phone: ${booking["phone"] ?? "N/A"}",
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              "Address: ${booking["address"] ?? "N/A"}",
              style: const TextStyle(fontSize: 16),
            ),

            if ((booking["note"] ?? '').toString().isNotEmpty)
              Text(
                "Note: ${booking["note"]}",
                style: const TextStyle(fontSize: 16),
              ),

            const SizedBox(height: 8),

            Text(
              "Service: ${service["title"] ?? "N/A"}",
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              "Date: ${booking["date"]?.toString().split('T')[0] ?? "N/A"}",
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              "Status: ${booking["status"] ?? "pending"}",
              style: const TextStyle(fontSize: 18, color: Colors.orange),
            ),

            const SizedBox(height: 30),

            if (booking["status"] == "pending")
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isUpdating
                          ? null
                          : () => updateStatus("accepted"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.all(14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: isUpdating
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              "Accept Booking",
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isUpdating
                          ? null
                          : () => updateStatus("rejected"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.all(14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: isUpdating
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              "Reject Booking",
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),

            if (booking["status"] != "pending")
              Center(
                child: Text(
                  "This booking is already ${booking["status"]}",
                  style: const TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
