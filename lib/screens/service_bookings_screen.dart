import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:service_hood_frontend/utils/api_config.dart';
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

  late String baseUrl = "";

  @override
  void initState() {
    super.initState();
    loadBaseUrl();
  }

  Future<void> loadBaseUrl() async {
    baseUrl = await ApiConfig.getBaseUrl();
    fetchBookings();
    setState(() {});
  }

  Future<void> fetchBookings() async {
    if (baseUrl.isEmpty) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse("$baseUrl/services/${widget.serviceId}/bookings"),
        headers: {"Authorization": "Bearer $token"},
      );

      if (response.statusCode == 200) {
        setState(() {
          bookings = jsonDecode(response.body);
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Color statusColor(String s) {
    if (s == "accepted") return Colors.greenAccent.withOpacity(0.9);
    if (s == "rejected") return Colors.redAccent.withOpacity(0.9);
    return Colors.orangeAccent.withOpacity(0.9);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        title: Text("Bookings - ${widget.serviceTitle}"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),

      body: Stack(
        children: [
          // Background
          Positioned.fill(
            child: Image.asset("assets/bg_login.jpg", fit: BoxFit.cover),
          ),

          // Overlay
          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.45)),
          ),

          isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : bookings.isEmpty
                  ? const Center(
                      child: Text(
                        "No bookings found for this service.",
                        style: TextStyle(color: Colors.white70, fontSize: 18),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(top: 120, bottom: 20),
                      itemCount: bookings.length,
                      itemBuilder: (context, index) {
                        final booking = bookings[index];

                        return GestureDetector(
                          onTap: () async {
                            final refresh = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    BookingDetailScreen(booking: booking),
                              ),
                            );
                            if (refresh == true) fetchBookings();
                          },

                          child: Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 10),
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: Colors.white24),
                            ),

                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  booking["customerName"] ?? "Unknown",
                                  style: const TextStyle(
                                    fontSize: 22,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),

                                Text(
                                  "📞 Phone: ${booking['phone']}",
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 14),
                                ),
                                Text(
                                  "📍 Address: ${booking['address']}",
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 14),
                                ),

                                if ((booking["note"] ?? "").toString().isNotEmpty)
                                  Text(
                                    "📝 Note: ${booking["note"]}",
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 14),
                                  ),

                                const SizedBox(height: 8),
                                Text(
                                  "📅 ${booking["date"]?.toString().split('T')[0]}",
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 14),
                                ),

                                const SizedBox(height: 10),

                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: statusColor(booking["status"]),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    booking["status"].toUpperCase(),
                                    style: const TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                )
                              ],
                            ),
                          ),
                        );
                      },
                    )
        ],
      ),
    );
  }
}
