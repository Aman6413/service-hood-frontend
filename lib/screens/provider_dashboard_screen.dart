import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:service_hood_frontend/utils/api_config.dart';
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
  late String baseUrl = "";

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
    "Other",
  ];

  @override
  void initState() {
    super.initState();
    initialize();
  }

  Future<void> initialize() async {
    baseUrl = await ApiConfig.getBaseUrl();
    await checkUserRole();
  }

  Future<void> checkUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final role = prefs.getString('role');

    if (token == null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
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
    if (baseUrl.isEmpty) return;

    setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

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
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> deleteService(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    await http.delete(
      Uri.parse("$baseUrl/services/$id"),
      headers: {"Authorization": "Bearer $token"},
    );

    fetchMyServices();
  }

  Future<void> openServiceDialog({String? serviceId}) async {
    if (serviceId != null) {
      final service = myServices.firstWhere((s) => s["_id"] == serviceId);
      titleController.text = service["title"];
      descController.text = service["description"];
      priceController.text = service["price"].toString();
      selectedCategory = service["category"];
    } else {
      titleController.clear();
      descController.clear();
      priceController.clear();
      selectedCategory = "Home Repair";
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 40,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white30),
                ),

                // ⭐ FIX: Wrap inside Material → removes error
                child: Material(
                  color: Colors.transparent,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          serviceId == null ? "Add Service" : "Edit Service",
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),

                        const SizedBox(height: 20),

                        _glassField(titleController, "Title"),
                        const SizedBox(height: 12),

                        _glassField(descController, "Description", maxLines: 3),
                        const SizedBox(height: 12),

                        Container(
                          decoration: _glassDropdownBox(),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton(
                              dropdownColor: Colors.black87,
                              value: selectedCategory,
                              iconEnabledColor: Colors.white,
                              items: categories
                                  .map(
                                    (c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(
                                        c,
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => selectedCategory = v!),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        _glassField(
                          priceController,
                          "Price (₹)",
                          keyboardType: TextInputType.number,
                        ),

                        const SizedBox(height: 25),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text(
                                "Cancel",
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed: () async {
                                final prefs =
                                    await SharedPreferences.getInstance();
                                final token = prefs.getString('token');

                                final body = jsonEncode({
                                  "title": titleController.text.trim(),
                                  "description": descController.text.trim(),
                                  "price":
                                      double.tryParse(
                                        priceController.text.trim(),
                                      ) ??
                                      0,
                                  "category": selectedCategory,
                                });

                                final url = serviceId == null
                                    ? "$baseUrl/services"
                                    : "$baseUrl/services/$serviceId";

                                await (serviceId == null
                                    ? http.post(
                                        Uri.parse(url),
                                        headers: {
                                          "Authorization": "Bearer $token",
                                          "Content-Type": "application/json",
                                        },
                                        body: body,
                                      )
                                    : http.put(
                                        Uri.parse(url),
                                        headers: {
                                          "Authorization": "Bearer $token",
                                          "Content-Type": "application/json",
                                        },
                                        body: body,
                                      ));

                                Navigator.pop(context);
                                fetchMyServices();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blueAccent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                "Save",
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  InputDecoration _glassInputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      filled: true,
      fillColor: Colors.white.withOpacity(0.10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _glassField(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.white.withOpacity(0.10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  BoxDecoration _glassDropdownBox() {
    return BoxDecoration(
      color: Colors.white.withOpacity(0.12),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white30),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("My Services"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => openServiceDialog(),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
          ),
        ],
      ),

      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset("assets/bg_login.jpg", fit: BoxFit.cover),
          ),

          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.45)),
          ),

          isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.only(top: 120, bottom: 30),
                  itemCount: myServices.length,
                  itemBuilder: (context, i) {
                    final service = myServices[i];

                    return GestureDetector(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceBookingsScreen(
          serviceId: service["_id"],
          serviceTitle: service["title"],
        ),
      ),
    );
  },

  child: Container(
    margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.15),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white24),
    ),
    child: ListTile(
      title: Text(
        service["title"],
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
      subtitle: Text(
        "₹${service["price"]}",
        style: const TextStyle(color: Colors.white70, fontSize: 14),
      ),

      trailing: PopupMenuButton(
        color: Colors.white,
        onSelected: (v) {
          if (v == "edit") {
            openServiceDialog(serviceId: service["_id"]);
          } else {
            deleteService(service["_id"]);
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: "edit", child: Text("Edit")),
          PopupMenuItem(value: "delete", child: Text("Delete")),
        ],
      ),
    ),
  ),
);

                  },
                ),
        ],
      ),
    );
  }
}
