import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import 'login_screen.dart';
import 'service_bookings_screen.dart';

class ProviderDashboardScreen extends StatefulWidget {
  const ProviderDashboardScreen({super.key});

  @override
  State<ProviderDashboardScreen> createState() =>
      _ProviderDashboardScreenState();
}

class _ProviderDashboardScreenState extends State<ProviderDashboardScreen> {
  List<dynamic> myServices = [];
  bool isLoading = true;
  bool isProvider = false;

  final String baseUrl = "http://192.168.1.130:5000/api";

  final TextEditingController titleController = TextEditingController();
  final TextEditingController descController = TextEditingController();
  final TextEditingController priceController = TextEditingController();

  String selectedCategory = "Home Repair";
  final List<String> categories = [
    "Home Repair",
    "Electrical",
    "Plumbing",
    "Salon",
    "Cleaning",
    "Other"
  ];

  @override
  void initState() {
    super.initState();
    checkUserRole();
  }

  Future<void> checkUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final role = prefs.getString('role');

    print("🔹 Token found: $token");
    print("🔹 Role found: $role");

    if (token == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Please login again.")));
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    if (role == "provider") {
      setState(() => isProvider = true);
      fetchMyServices();
    } else {
      setState(() => isProvider = false);
    }
  }

  Future<void> fetchMyServices() async {
    setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) return;

      final response = await http.get(
        Uri.parse("$baseUrl/services/my-services"),
        headers: {"Authorization": "Bearer $token"},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          myServices = data is List ? data : [];
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to fetch your services")),
        );
      }
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error fetching services: $e")),
      );
    }
  }

  Future<void> addOrEditService({String? serviceId}) async {
    titleController.clear();
    descController.clear();
    priceController.clear();
    selectedCategory = "Home Repair";

    if (serviceId != null) {
      final service = myServices.firstWhere((s) => s["_id"] == serviceId);
      titleController.text = service["title"] ?? "";
      descController.text = service["description"] ?? "";
      priceController.text = service["price"].toString();
      selectedCategory = service["category"] ?? "Other";
    }

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(serviceId == null ? "Add Service" : "Edit Service"),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: "Title"),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: "Description"),
                maxLines: 3,
              ),
              const SizedBox(height: 8),

              DropdownButtonFormField<String>(
                value: selectedCategory,
                items: categories
                    .map((cat) =>
                        DropdownMenuItem(value: cat, child: Text(cat)))
                    .toList(),
                onChanged: (value) =>
                    setState(() => selectedCategory = value ?? "Other"),
                decoration: const InputDecoration(
                  labelText: "Select Category",
                ),
              ),
              const SizedBox(height: 8),

              TextField(
                controller: priceController,
                decoration: const InputDecoration(labelText: "Price (₹)"),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              final token = prefs.getString('token');

              final body = jsonEncode({
                "title": titleController.text.trim(),
                "description": descController.text.trim(),
                "price": double.tryParse(priceController.text.trim()) ?? 0,
                "category": selectedCategory,
              });

              final url = serviceId == null
                  ? "$baseUrl/services"
                  : "$baseUrl/services/$serviceId";

              final response = await (serviceId == null
                  ? http.post(
                      Uri.parse(url),
                      headers: {
                        "Content-Type": "application/json",
                        "Authorization": "Bearer $token",
                      },
                      body: body,
                    )
                  : http.put(
                      Uri.parse(url),
                      headers: {
                        "Content-Type": "application/json",
                        "Authorization": "Bearer $token",
                      },
                      body: body,
                    ));

              if (response.statusCode == 200 || response.statusCode == 201) {
                Navigator.pop(context);
                fetchMyServices();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      serviceId == null
                          ? "Service added successfully!"
                          : "Service updated successfully!",
                    ),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Operation failed")),
                );
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Future<void> deleteService(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final response = await http.delete(
      Uri.parse("$baseUrl/services/$id"),
      headers: {"Authorization": "Bearer $token"},
    );

    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Service deleted successfully")),
      );
      fetchMyServices();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to delete service")),
      );
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Logged out successfully")),
    );

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!isProvider) {
      return const Scaffold(
        body: Center(
          child: Text(
            "Access Denied — Providers Only",
            style: TextStyle(fontSize: 18, color: Colors.red),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Services"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: "Logout",
            onPressed: logout,
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: "Add Service",
            onPressed: () => addOrEditService(),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : myServices.isEmpty
              ? const Center(
                  child: Text(
                    "You haven’t created any services yet.",
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: fetchMyServices,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: myServices.length,
                    itemBuilder: (context, index) {
                      final service = myServices[index];
                      return Card(
                        elevation: 3,
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ServiceBookingsScreen(
                                  serviceId: service["_id"],
                                  serviceTitle: service["title"],
                                ),
                              ),
                            );
                          },
                          leading: const Icon(
                            Icons.miscellaneous_services,
                            color: Colors.blueAccent,
                          ),
                          title: Text(
                            service["title"] ?? "Untitled Service",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  "Category: ${service["category"] ?? "N/A"}"),
                              Text("Price: ₹${service["price"] ?? "N/A"}"),
                              const SizedBox(height: 4),
                              const Text(
                                "Tap to view bookings →",
                                style:
                                    TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                addOrEditService(serviceId: service["_id"]);
                              } else if (value == 'delete') {
                                deleteService(service["_id"]);
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit'),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
