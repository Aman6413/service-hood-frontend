import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:service_hood_frontend/utils/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import 'service_detail_screen.dart';
import 'login_screen.dart';
import 'my_bookings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<dynamic> allServices = [];
  List<dynamic> filteredServices = [];
  bool isLoading = true;

  late String baseUrl = "";
  String selectedCategory = "All";

  final List<String> categories = [
    "All", "Home Repair", "Electrical", "Plumbing", "Salon", "Cleaning"
  ];

  @override
  void initState() {
    super.initState();
    loadBaseUrl();
  }

  Future<void> loadBaseUrl() async {
    baseUrl = await ApiConfig.getBaseUrl();
    fetchServices();
    setState(() {});
  }

  Future<void> fetchServices() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/services"));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          allServices = data;
          filteredServices = data;
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  void filterByCategory(String category) {
    setState(() {
      selectedCategory = category;
      filteredServices = category == "All"
          ? allServices
          : allServices.where((s) => s["category"] == category).toList();
    });
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        title: const Text("Available Services"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: logout,
          ),
        ],
      ),

      body: Stack(
        children: [
          // Background
          Positioned.fill(
            child: Image.asset("assets/bg_login.jpg", fit: BoxFit.cover),
          ),

          // Dim layer
          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.35)),
          ),

          Column(
            children: [
              const SizedBox(height: 90),

              /// CATEGORY CHIPS
              SizedBox(
                height: 50,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final isSelected = selectedCategory == cat;

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: ChoiceChip(
                        label: Text(
                          cat,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: Colors.blueAccent,
                        backgroundColor: Colors.white,
                        onSelected: (_) => filterByCategory(cat),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 10),

              Expanded(
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filteredServices.isEmpty
                        ? const Center(
                            child: Text(
                              "No services found",
                              style: TextStyle(color: Colors.white),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: filteredServices.length,
                            itemBuilder: (context, index) {
                              final service = filteredServices[index];

                              return Container(
                                margin: const EdgeInsets.symmetric(vertical: 12),
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.3),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.miscellaneous_services,
                                        color: Colors.white, size: 30),

                                    const SizedBox(width: 20),

                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            service["title"],
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            "Category: ${service['category']}",
                                            style: const TextStyle(
                                                color: Colors.white70),
                                          ),
                                          Text(
                                            "Price: ₹${service['price']}",
                                            style: const TextStyle(
                                                color: Colors.white),
                                          ),
                                        ],
                                      ),
                                    ),

                                    Icon(Icons.arrow_forward_ios,
                                        color: Colors.white70),
                                  ],
                                ),
                              ).applyGesture(() {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ServiceDetailScreen(service: service),
                                  ),
                                );
                              });
                            },
                          ),
              ),
            ],
          ),
        ],
      ),

      // My Bookings Floating Button
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.blueAccent,
        icon: const Icon(Icons.book_online),
        label: const Text("My Bookings"),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MyBookingsScreen()),
          );
        },
      ),
    );
  }
}

extension Gesture on Widget {
  Widget applyGesture(VoidCallback onTap) {
    return GestureDetector(onTap: onTap, child: this);
  }
}
