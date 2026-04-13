import 'package:flutter/material.dart';

// === MODELS ===
enum UserRole { vendor, customer, admin }

enum JobStatus { open, accepted, inProgress, completed }

class Job {
  final String id;
  final String customerName;
  final String title;
  final String description;
  final String location;
  final double amount;
  JobStatus status;
  DateTime date;

  Job({
    required this.id,
    required this.customerName,
    required this.title,
    required this.description,
    required this.location,
    required this.amount,
    this.status = JobStatus.open,
    required this.date,
  });
}

class User {
  final String name;
  final String phone;
  final String location;
  final UserRole role;

  User({
    required this.name,
    required this.phone,
    required this.location,
    required this.role,
  });
}

// === PROVIDER / LOGIC ===
class AppState extends ChangeNotifier {
  // Mock Data
  final List<User> _users = [];

  final List<Job> _jobs = [];

  List<Job> get jobs => _jobs;
  List<User> get users => _users;

  // Admin Stats
  int get totalVendors => _users.where((u) => u.role == UserRole.vendor).length;
  int get totalCustomers =>
      _users.where((u) => u.role == UserRole.customer).length;

  // Vendor Methods
  List<Job> get pendingRequests =>
      _jobs.where((j) => j.status == JobStatus.open).toList();
  List<Job> get vendorMyJobs =>
      _jobs.where((j) => j.status != JobStatus.open).toList();

  void acceptJob(String jobId) {
    final index = _jobs.indexWhere((j) => j.id == jobId);
    if (index != -1) {
      _jobs[index].status = JobStatus.inProgress;
      notifyListeners();
    }
  }

  void completeJob(String jobId) {
    final index = _jobs.indexWhere((j) => j.id == jobId);
    if (index != -1) {
      _jobs[index].status = JobStatus.completed;
      notifyListeners();
    }
  }

  // Customer Methods
  Future<Map<String, dynamic>> aiAnalyzeProblem(String input) async {
    // Simulate AI Delay
    await Future.delayed(const Duration(seconds: 2));
    return {
      "category": "Electrical",
      "description":
          "Based on input: $input\nGenerated: Issue with wiring or appliance. (Wiring ya appliance me samasya hai).",
      "priceRange": 800.0,
    };
  }

  void createJob(Job job) {
    _jobs.insert(0, job);
    notifyListeners();
  }

  void registerUser(User user) {
    _users.add(user);
    notifyListeners();
  }
}
