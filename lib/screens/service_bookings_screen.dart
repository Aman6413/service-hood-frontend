import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'booking_detail_screen.dart';

class ServiceBookingsScreen extends StatefulWidget {
  final String serviceId;
  final String serviceTitle;

  const ServiceBookingsScreen({
    super.key,
    required this.serviceId,
    required this.serviceTitle,
  });

  @override
  State<ServiceBookingsScreen> createState() => _ServiceBookingsScreenState();
}

class _ServiceBookingsScreenState extends State<ServiceBookingsScreen> {
  List<dynamic> bookings = [];
  bool isLoading = true;

  final String baseUrl = "http://192.168.1.130:5000/api";

  Future<void> fetchBookings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Please login again")));
        return;
      }

      final response = await http.get(
        Uri.parse("$baseUrl/services/${widget.serviceId}/bookings"),
        headers: {"Authorization": "Bearer $token"},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          bookings = data;
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to fetch bookings (${response.statusCode})"),
          ),
        );
      }
    } catch (e) {
      print("Error fetching bookings: $e");
      setState(() => isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  void initState() {
    super.initState();
    fetchBookings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Bookings - ${widget.serviceTitle}"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : bookings.isEmpty
          ? const Center(
              child: Text(
                "No bookings for this service yet.",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: bookings.length,
              itemBuilder: (context, index) {
                final booking = bookings[index];
                final customer = booking["customer"] ?? {};

                return Card(
                  elevation: 3,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    onTap: () async {
                      final refresh = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              BookingDetailScreen(booking: bookings[index]),
                        ),
                      );

                      if (refresh == true) fetchBookings();
                    },

                    leading: const Icon(Icons.person, color: Colors.blueAccent),
                    title: Text(
                      customer["name"] ?? "Unknown Customer",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Customer Name: ${booking['customerName'] ?? 'N/A'}",
                        ),
                        Text("Phone: ${booking['phone'] ?? 'N/A'}"),
                        Text("Address: ${booking['address'] ?? 'N/A'}"),

                        if ((booking['note'] ?? '').toString().isNotEmpty)
                          Text("Note: ${booking['note']}"),

                        Text(
                          "Date: ${booking["date"]?.toString().split('T')[0] ?? "N/A"}",
                        ),
                        Text("Status: ${booking["status"] ?? "pending"}"),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
