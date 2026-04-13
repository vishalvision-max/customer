import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:customer_app/widgets/common.dart';
import 'package:customer_app/core/constants.dart';
import 'package:customer_app/features/job_posting/job_posting.dart';
import 'package:customer_app/features/notifications/notifications_setup.dart';
import 'package:customer_app/features/privacy/privacy.dart';
import 'package:customer_app/features/services/service_categories.dart';
import 'package:customer_app/core/state.dart';
import 'package:customer_app/core/strings.dart';
import 'package:customer_app/features/customer/live_tracking.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:image_picker/image_picker.dart';


class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _idx = 0;
  @override
  void initState() {
    super.initState();
    final controller = Get.find<AppController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.refreshAuthContext();
    });
  }

  void _openNotifications() {
    if (_idx != 2) {
      setState(() => _idx = 2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();

    return Obx(() {
      final t = controller.t;
      final titles = [
        t('home'),
        t('myRequests'),
        t('notifications'),
        t('profile'),
      ];

      return Scaffold(
        appBar: AppBar(
          title: Text(titles[_idx]),
          actions: [
            IconButton(
              icon: const Icon(Icons.notifications_none),
              onPressed: _openNotifications,
            ),
            PopupMenuButton<AppLanguage>(
              icon: const Icon(Icons.language),
              onSelected: controller.setLanguage,
              itemBuilder: (context) => const [
                PopupMenuItem(value: AppLanguage.en, child: Text('English')),
                PopupMenuItem(value: AppLanguage.hi, child: Text('हिंदी')),
              ],
            ),
          ],
        ),
        body: IndexedStack(
          index: _idx,
          children: const [
            CustomerHomeTab(),
            CustomerRequestsTab(),
            CustomerNotificationsTab(),
            CustomerProfileTab(),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _idx,
          type: BottomNavigationBarType.fixed,
          onTap: (i) => setState(() => _idx = i),
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home_outlined),
              label: t('home'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.assignment_outlined),
              label: t('myRequests'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.notifications_none),
              label: t('notifications'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.person),
              label: t('profile'),
            ),
          ],
        ),
      );
    });
  }
}

class CustomerHomeTab extends StatelessWidget {
  const CustomerHomeTab({super.key});

  void _openJobPosting(BuildContext context, {ServiceCategory? category}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JobPostingScreen(initialCategory: category),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();

    return Obx(() {
      final t = controller.t;
      final customer = controller.currentCustomer;

      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (customer != null) ...[
                  Text(
                    t('greeting', params: {'name': customer.name}),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    customer.location,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppThemeColors.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  t('postJobTitle'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t('postJobSubtitle'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppThemeColors.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 16),
                AppButton(
                  text: t('postJob'),
                  onPressed: () => _openJobPosting(context),
                ),
              ],
            ),
          ),
          SectionTitle(
            title: t('serviceCategories'),
            subtitle: t('serviceCategoriesSubtitle'),
          ),
          ServiceCategoryGrid(
            categories: kServiceCategories,
            t: t,
            onSelected: (category) =>
                _openJobPosting(context, category: category),
          ),
        ],
      );
    });
  }
}

enum CustomerRequestFilter { active, completed }

class CustomerRequestsTab extends StatefulWidget {
  const CustomerRequestsTab({super.key});

  @override
  State<CustomerRequestsTab> createState() => _CustomerRequestsTabState();
}

class _CustomerRequestsTabState extends State<CustomerRequestsTab> {
  CustomerRequestFilter _filter = CustomerRequestFilter.active;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  Widget _buildStatCard(BuildContext context, String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppThemeColors.divider(context).withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(color: AppThemeColors.textSecondary(context), fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildMiniInfo(BuildContext context, IconData icon, String text, {bool isPrimary = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: isPrimary ? AppColors.primary : AppThemeColors.textSecondary(context)),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isPrimary ? AppColors.primary : AppThemeColors.textSecondary(context),
              fontWeight: isPrimary ? FontWeight.w600 : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  void _showDetails(BuildContext context, Job job) {
    final controller = Get.find<AppController>();
    final t = controller.t;

    // Refresh job data before showing details to ensure we have latest status
    controller.loadJobs();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return FutureBuilder<Map<String, dynamic>?>(
              future: controller.getJobDetails(job.id),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: const Center(child: CircularProgressIndicator()),
                  );
                }

                final details = snapshot.data ?? {};
                
                // Safely extract job data with null checks
                Map<String, dynamic> jobData;
                if (details.containsKey('job') && details['job'] is Map) {
                  jobData = Map<String, dynamic>.from(details['job'] as Map);
                } else if (details is Map<String, dynamic>) {
                  jobData = details;
                } else {
                  jobData = <String, dynamic>{};
                }
                
                final statusRaw = jobData['status']?.toString() ?? jobStatusLabel(job.status, t);
                final s = statusRaw.toLowerCase();
                
                return Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: ListView(
                    controller: scrollController,
                    padding: EdgeInsets.zero,
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(
                              child: Container(
                                width: 40,
                                height: 4,
                                margin: const EdgeInsets.only(bottom: 20),
                                decoration: BoxDecoration(
                                  color: AppThemeColors.divider(context),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _StatusChip(
                                        label: statusRaw.capitalizeFirst!,
                                        color: jobStatusColor(job.status),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        jobData['title']?.toString() ?? job.title,
                                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppThemeColors.divider(context).withOpacity(0.3),
                                  ),
                                  icon: const Icon(Icons.close),
                                  onPressed: () => Navigator.pop(context),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildStatCard(context, t('amount'), '₹${(double.tryParse(jobData['budget']?.toString() ?? '') ?? job.amount).toStringAsFixed(0)}', Icons.account_balance_wallet_outlined),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildStatCard(context, t('timePreference'), jobData['time_preference']?.toString() ?? job.timePreference, Icons.calendar_today_outlined),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t('description'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Text(
                              jobData['description_original']?.toString() ?? 
                              jobData['description_en']?.toString() ??
                              jobData['description']?.toString() ?? 
                              job.description,
                              style: TextStyle(color: AppThemeColors.textSecondary(context), height: 1.5, fontSize: 15),
                            ),
                            const SizedBox(height: 24),
                            
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                  child: const Icon(Icons.location_on_outlined, color: AppColors.primary, size: 20),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(t('location'), style: TextStyle(fontWeight: FontWeight.w600, color: AppThemeColors.textSecondary(context))),
                                      const SizedBox(height: 4),
                                      Text(jobData['address']?.toString() ?? jobData['location']?.toString() ?? job.location, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            
                            if (jobData['vendor'] != null)
                              AppCard(
                                padding: const EdgeInsets.all(16),
                                margin: EdgeInsets.zero,
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: AppColors.primary.withOpacity(0.1),
                                      child: const Icon(Icons.person, color: AppColors.primary),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(t('assignedVendor'), style: TextStyle(color: AppThemeColors.textSecondary(context), fontSize: 12)),
                                          Text(
                                            jobData['vendor']['name']?.toString() ?? 'Vendor',
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                          ),
                                        ],
                                      ),
                                    ),
                                    AppButton(
                                      text: t('trackLocation'),
                                      compact: true,
                                      onPressed: () => _showTracking(context, job.id),
                                    ),
                                  ],
                                ),
                              ),
                      
                      const Divider(height: 48),
                    
                      // Images Section
                      _buildImageSection(context, jobData, job.id),
                      
                      const Divider(height: 48),
                      
                      // Quotes Section - Only show for open jobs
                      if ((s.contains('open') || job.status == JobStatus.open) && 
                          !s.contains('progress') && !s.contains('assign') && !s.contains('accept') &&
                          job.status != JobStatus.inProgress && job.status != JobStatus.completed)
                        FutureBuilder<List<dynamic>?>(
                          future: controller.getJobQuotes(job.id),
                        builder: (context, quoteSnapshot) {
                          if (quoteSnapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: Padding(
                              padding: EdgeInsets.all(20.0),
                              child: CircularProgressIndicator(),
                            ));
                          }
                          final quotes = quoteSnapshot.data ?? [];
                          if (quotes.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Center(child: Text(t('noRequests'))),
                            );
                          }
                          
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t('bids'), // Use a generic "Bids" label
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 16),
                              ...quotes.map((q) {
                                final vendor = q['provider'] ?? q['vendor'] ?? {};
                                final amount = q['amount']?.toString() ?? '0';
                                final isWinner = q['is_winner'] == true || q['is_winner'] == 1 || q['is_winner'] == "1";
                                
                                return AppCard(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: AppColors.primary.withOpacity(0.1),
                                        child: const Icon(Icons.person_outline, color: AppColors.primary),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(vendor['name']?.toString() ?? 'Vendor', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                            const SizedBox(height: 4),
                                            Text('₹$amount', style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold, fontSize: 15)),
                                            if (isWinner) 
                                              Container(
                                                margin: const EdgeInsets.only(top: 6),
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: Colors.green.withOpacity(0.1),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Text(t('assignedVendor'), style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                                              ),
                                          ],
                                        ),
                                      ),
                                      if (isWinner)
                                        AppButton(
                                          text: t('trackLocation'),
                                          compact: true,
                                          onPressed: () => _showTracking(context, job.id),
                                        )
                                      else if (job.status == JobStatus.open && !quotes.any((other) => other['is_winner'] == true || other['is_winner'] == 1))
                                        Obx(() => Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            AppButton(
                                              text: t('accept'),
                                              compact: true,
                                              isLoading: controller.isBusy('accept_quote_${q['id']}'),
                                              onPressed: () async {
                                                final ok = await controller.acceptJobRequest(job.id, q['id'].toString());
                                                if (ok && sheetContext.mounted) {
                                                  Navigator.pop(sheetContext);
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      SnackBar(content: Text(t('jobAccepted'))),
                                                    );
                                                  }
                                                }
                                              },
                                            ),
                                            const SizedBox(height: 8),
                                            AppButton(
                                              text: t('negotiate'),
                                              compact: true,
                                              outlined: true,
                                              onPressed: () => _showNegotiateDialog(context, job.id),
                                            ),
                                          ],
                                        )),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          );
                        },
                      ),
                      
                      const SizedBox(height: 30),
                      
                      if (s.contains('progress') || s.contains('assign') || s.contains('accept') || 
                          job.status == JobStatus.inProgress)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: AppButton(
                            text: t('trackLocation'),
                            onPressed: () {
                              _showTracking(context, job.id);
                            },
                          ),
                        ),
                        
                      if (s.contains('open') || s.contains('progress') || s.contains('assign') || s.contains('accept') ||
                          job.status == JobStatus.open || job.status == JobStatus.inProgress)
                        AppButton(
                          text: t('cancel'),
                          color: Colors.red,
                          outlined: true,
                          onPressed: () async {
                            final ok = await controller.cancelJobRequest(job.id);
                            if (ok && context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(t('jobRejected'))), 
                              );
                            }
                          },
                        ),
                      if (job.status == JobStatus.completed && (job.paymentStatus == null || job.paymentStatus!.toLowerCase() != 'paid'))
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: AppButton(
                            text: t('payNow'),
                            color: AppColors.success,
                            onPressed: () {
                              Navigator.pop(context);
                              _showPaymentSheet(context, job);
                            },
                          ),
                        ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
   );
  },
 );
}

  void _showRatingSheet(BuildContext context, Job job) {
    final controller = Get.find<AppController>();
    final t = controller.t;
    double rating = 5;
    final reviewController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: 20 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    t('rateVendor'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: StarRatingInput(
                      rating: rating,
                      onChanged: (value) => setSheetState(() => rating = value),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: t('review'),
                    hintText: t('describeIssueHint'),
                    maxLines: 3,
                    controller: reviewController,
                  ),
                  const SizedBox(height: 20),
                  AppButton(
                    text: t('save'),
                    onPressed: () async {
                      final ok = await controller.submitJobRating(
                        job.id,
                        rating: rating.toInt(),
                        review: reviewController.text.trim(),
                      );
                      if (ok && context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(t('ratingSubmitted'))),
                        );
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showPaymentSheet(BuildContext context, Job job) {
    final controller = Get.find<AppController>();
    final t = controller.t;
    String selectedMethod = 'online';
    bool withAddon = false;
    dynamic selectedAddon;

    // Load addons when payment sheet opens
    controller.loadAddons();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          decoration: BoxDecoration(
            color: AppThemeColors.surface(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(t('paymentOptions'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  IconButton(onPressed: () => Get.back(), icon: const Icon(Icons.close)),
                ],
              ),
              const SizedBox(height: 20),
              
              // Addon Section
              Obx(() {
                if (controller.addons.isEmpty) return const SizedBox();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('selectAddon'), style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<dynamic>(
                      value: selectedAddon,
                      items: [
                        DropdownMenuItem(value: null, child: Text(t('noAddon'))),
                        ...controller.addons.map((a) {
                          // Safe access to addon properties
                          final title = a is Map ? (a['title']?.toString() ?? 'Unknown Addon') : 'Unknown Addon';
                          final price = a is Map ? (a['price']?.toString() ?? '0') : '0';
                          return DropdownMenuItem(
                            value: a,
                            child: Text('$title - ₹$price'),
                          );
                        }),
                      ],
                      onChanged: (val) {
                        setModalState(() {
                          selectedAddon = val;
                          withAddon = val != null;
                        });
                      },
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                );
              }),

              Text(t('paymentMethod'), style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              
              _buildMethodTile(
                context,
                'online',
                t('onlinePayment'),
                Icons.payment,
                selectedMethod == 'online',
                () => setModalState(() => selectedMethod = 'online'),
              ),
              const SizedBox(height: 10),
              _buildMethodTile(
                context,
                'cash',
                t('cashOnService'),
                Icons.money,
                selectedMethod == 'cash',
                () => setModalState(() => selectedMethod = 'cash'),
              ),
              
              const SizedBox(height: 30),
              
              Obx(() => AppButton(
                text: t('proceedToPay'),
                isLoading: controller.isBusy('payment_initiate_${job.id}'),
                onPressed: () async {
                  try {
                    final response = await controller.initiateJobPayment(
                      job.id,
                      selectedMethod,
                      withAddon: withAddon,
                      addonId: selectedAddon is Map ? (selectedAddon['id']?.toString() ?? selectedAddon['uuid']?.toString()) : null,
                    );
                    
                    if (response != null && response['success'] == true) {
                      Get.back(); // Close payment sheet
                      if (selectedMethod == 'online') {
                        // Safe amount calculation
                        final jobAmount = double.tryParse(job.amount.toString()) ?? 0.0;
                        final addonPrice = selectedAddon is Map ? (double.tryParse(selectedAddon['price']?.toString() ?? '0') ?? 0.0) : 0.0;
                        final totalAmount = jobAmount + addonPrice;
                        
                        _showDummyRazorpay(context, job, totalAmount, response);
                      } else {
                        Get.snackbar(t('success'), t('cashPaymentInitiated'));
                      }
                    } else {
                      final errorMessage = response is Map ? ((response as Map)['message']?.toString() ?? t('unableToProcessPayment')) : t('unableToProcessPayment');
                      Get.snackbar(t('error'), errorMessage);
                    }
                  } catch (e) {
                    Get.snackbar(t('error'), t('unableToProcessPayment'));
                  }
                },
              )),
            ],
          ),
        ),
      ),
    );
  }

  void _showDummyRazorpay(BuildContext context, Job job, double amount, dynamic response) {
    final controller = Get.find<AppController>();
    final t = controller.t;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
              decoration: const BoxDecoration(
                color: Color(0xFF3399CC), // Razorpay Blue
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.payment, color: Colors.white),
                  const SizedBox(width: 12),
                  const Text(
                    'Razorpay',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Text(
                    '₹$amount',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Row(
                    children: [
                      CircleAvatar(radius: 4, backgroundColor: Colors.green),
                      SizedBox(width: 8),
                      Text('Test Mode', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w600, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildDummyPaymentOption(Icons.credit_card, 'Card', 'Visa, Mastercard, RuPay & More'),
                  const Divider(),
                  _buildDummyPaymentOption(Icons.account_balance, 'Netbanking', 'All Indian Banks'),
                  const Divider(),
                  _buildDummyPaymentOption(Icons.qr_code, 'UPI', 'Google Pay, PhonePe, Paytm'),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        Get.back(); // Close dummy Razorpay
                        Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
                        
                        try {
                          // Safe access to response data
                          final paymentId = response is Map && response['data'] is Map 
                              ? (response['data']['id']?.toString() ?? response['data']['uuid']?.toString() ?? 'dummy_${DateTime.now().millisecondsSinceEpoch}')
                              : 'dummy_${DateTime.now().millisecondsSinceEpoch}';
                          
                          final ok = await controller.verifyJobPayment(job.id, {
                            'payment_id': paymentId,
                            'razorpay_payment_id': 'pay_${DateTime.now().millisecondsSinceEpoch}',
                            'razorpay_order_id': 'order_${DateTime.now().millisecondsSinceEpoch}',
                            'razorpay_signature': 'dummy_signature',
                          });
                          
                          Get.back(); // Close loading
                          if (ok) {
                            Get.snackbar(t('success'), t('paymentSuccessful'));
                          } else {
                            Get.snackbar(t('error'), t('paymentFailed'));
                          }
                        } catch (e) {
                          Get.back(); // Close loading
                          Get.snackbar(t('error'), t('paymentFailed'));
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3399CC),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text('Pay ₹$amount', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Get.back(),
                    child: Text(t('cancel'), style: const TextStyle(color: Colors.grey)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDummyPaymentOption(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey[600]),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
      ),
    );
  }

  Widget _buildMethodTile(BuildContext context, String value, String title, IconData icon, bool isSelected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: isSelected ? AppColors.primary : AppThemeColors.divider(context), width: 1.5),
          borderRadius: BorderRadius.circular(12),
          color: isSelected ? AppColors.primary.withOpacity(0.05) : null,
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? AppColors.primary : AppThemeColors.textSecondary(context)),
            const SizedBox(width: 16),
            Text(title, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
            const Spacer(),
            if (isSelected) const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final controller = Get.find<AppController>();
      final t = controller.t;
      final customer = controller.currentCustomer;
      
      // Safe customer ID handling
      final customerId = customer?.id ?? '';
      
      final allJobs = _filter == CustomerRequestFilter.active
          ? controller.customerActiveJobs(customerId)
          : controller.customerCompletedJobs(customerId);

      final jobs = allJobs.where((j) {
        if (_searchQuery.isEmpty) return true;
        final title = j.title.toLowerCase();
        final desc = j.description.toLowerCase();
        return title.contains(_searchQuery) || desc.contains(_searchQuery);
      }).toList();

      final emptyTitle = _searchQuery.isNotEmpty 
          ? t('noSearchResults')
          : (_filter == CustomerRequestFilter.active ? t('noCustomerRequests') : t('noCompletedRequests'));
      final emptySubtitle = _searchQuery.isNotEmpty
          ? t('noSearchResultsSubtitle')
          : (_filter == CustomerRequestFilter.active ? t('noCustomerRequestsSubtitle') : t('noCompletedRequestsSubtitle'));

      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: SegmentedButton<CustomerRequestFilter>(
              segments: [
                ButtonSegment(
                  value: CustomerRequestFilter.active,
                  label: Text(t('activeRequests')),
                ),
                ButtonSegment(
                  value: CustomerRequestFilter.completed,
                  label: Text(t('completedRequests')),
                ),
              ],
              selected: {_filter},
              showSelectedIcon: false,
              onSelectionChanged: (selection) {
                if (selection.isEmpty) return;
                setState(() => _filter = selection.first);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: AppTextField(
              label: t('searchJobs'),
              hintText: t('searchJobsHint'),
              controller: _searchController,
              dense: true,
              icon: Icons.search,
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
            ),
          ),
          Expanded(
            child: controller.isLoadingJobs.value && jobs.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : jobs.isEmpty
                    ? EmptyState(
                        title: emptyTitle,
                        subtitle: emptySubtitle,
                        icon: Icons.assignment_outlined,
                      )
                    : RefreshIndicator(
                        onRefresh: () => controller.loadJobs(),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: jobs.length,
                          itemBuilder: (ctx, i) {
                            final job = jobs[i];
                            final title = controller.translateForUi(job.title);
                            final rating = controller.customerRatingForJob(job.id);
                            final showRate =
                                job.status == JobStatus.completed && rating == null;

                            return AppCard(
                              padding: EdgeInsets.zero,
                              margin: const EdgeInsets.only(bottom: 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: AppColors.primary.withOpacity(0.1),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: const Icon(Icons.handyman, color: AppColors.primary),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    job.categoryName ?? title,
                                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    title, // Use title as subtitle if category name is used as main title
                                                    style: TextStyle(color: AppThemeColors.textSecondary(context), fontSize: 13),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            _StatusChip(
                                              label: jobStatusLabel(job.status, t),
                                              color: jobStatusColor(job.status),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        Row(
                                          children: [
                                            Expanded(child: _buildMiniInfo(context, Icons.location_on_outlined, job.location)),
                                            Expanded(child: _buildMiniInfo(context, Icons.access_time, job.timePreference)),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Expanded(child: _buildMiniInfo(context, Icons.currency_rupee, job.amount.toStringAsFixed(0), isPrimary: true)),
                                            Expanded(
                                            child: _buildMiniInfo(context, Icons.person_outline, job.vendorName ?? (job.bidsCount > 0 ? '${job.bidsCount} ${t('bids')}' : t('awaitingAssignment'))),
                                            ),
                                          ],
                                        ),
                                        if (job.eta != null) ...[
                                          const SizedBox(height: 8),
                                          _buildMiniInfo(context, Icons.directions_car_outlined, t('eta') + ': ' + job.eta!),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Divider(height: 1, thickness: 1, color: AppThemeColors.divider(context)),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: AppButton(
                                            text: t('viewDetails'),
                                            outlined: true,
                                            compact: true,
                                            onPressed: () => _showDetails(context, job),
                                          ),
                                        ),
                                        if (showRate && job.vendorName != null) ...[
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: AppButton(
                                              text: t('rateVendor'),
                                              compact: true,
                                              onPressed: () => _showRatingSheet(context, job),
                                            ),
                                          ),
                                        ],
                                        if (job.status == JobStatus.completed && (job.paymentStatus == null || job.paymentStatus!.toLowerCase() != 'paid')) ...[
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: AppButton(
                                              text: t('payNow'),
                                              compact: true,
                                              color: AppColors.success,
                                              onPressed: () => _showPaymentSheet(context, job),
                                            ),
                                          ),
                                        ],
                                        if (!showRate && rating != null) ...[
                                          const SizedBox(width: 12),
                                          StarRating(rating: rating.rating),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      );
    });
  }

  Widget _buildImageSection(BuildContext context, Map<String, dynamic> details, String uuid) {
    final controller = Get.find<AppController>();
    final t = controller.t;
    
    // Deep search for the images list
    dynamic imagesRaw = details['problem_images'] ?? details['images'] ?? details['attachments'] ?? details['media'];
    if (imagesRaw == null && details.containsKey('job')) {
      final job = details['job'];
      if (job is Map) {
        imagesRaw = job['problem_images'] ?? job['images'] ?? job['attachments'] ?? job['media'];
      }
    }
    
    final List images = (imagesRaw is List) ? imagesRaw : [];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              t('problemImages'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.add_a_photo, color: AppColors.primary),
              onPressed: () => _pickAndUploadImage(context, uuid),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (images.isEmpty)
           Padding(
             padding: const EdgeInsets.symmetric(vertical: 20),
             child: Center(child: Text(t('noImagesProvided'))),
           )
        else
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              itemBuilder: (context, index) {
                final img = images[index];
                String url = '';
                
                if (img is String) {
                  url = img;
                } else if (img is Map) {
                  final rawPath = img['path']?.toString();
                  final rawUrl = img['file_path_url']?.toString() ?? 
                                img['url']?.toString() ?? 
                                img['image_url']?.toString() ?? 
                                img['image']?.toString();
                  
                  if (rawUrl != null && rawUrl.startsWith('http')) {
                    url = rawUrl;
                  } else if (rawPath != null && rawPath != "0" && rawPath.isNotEmpty) {
                    url = rawPath.startsWith('http') 
                          ? rawPath 
                          : 'https://fixmate.visionvivante.in/storage/$rawPath';
                  }
                }
                
                if (url.isEmpty) return const SizedBox.shrink();
                return _ImageTile(url: url);
              },
            ),
        ),
      ],
    );
  }

  void _showNegotiateDialog(BuildContext context, String uuid) {
    final controller = Get.find<AppController>();
    final t = controller.t;
    final amountController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t('negotiate')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              label: t('amount'),
              controller: amountController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: t('description'),
              controller: descController,
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t('cancel')),
          ),
          Obx(() => AppButton(
            text: t('save'),
            compact: true,
            isLoading: controller.isBusy('submit_quote_$uuid'),
            onPressed: () async {
              final amt = double.tryParse(amountController.text);
              if (amt == null) {
                 ScaffoldMessenger.of(context).showSnackBar(
                   SnackBar(content: Text(t('invalidAmount'))),
                 );
                 return;
              }
              final ok = await controller.submitJobQuote(
                uuid, 
                amount: amt, 
                description: descController.text.trim(),
              );
              if (ok && context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(t('uploadSuccess'))),
                );
              }
            },
          )),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadImage(BuildContext context, String uuid) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => JobImageUploadSheet(uuid: uuid),
    );
  }

  void _showTracking(BuildContext context, String uuid) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LiveTrackingScreen(jobUuid: uuid),
      ),
    );
  }
}

class JobImageUploadSheet extends StatefulWidget {
  final String uuid;
  const JobImageUploadSheet({super.key, required this.uuid});

  @override
  State<JobImageUploadSheet> createState() => _JobImageUploadSheetState();
}

class _JobImageUploadSheetState extends State<JobImageUploadSheet> {
  final List<XFile> _pickedImages = [];
  bool _isUploading = false;

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickImage(source: source);
    if (file != null) {
      setState(() => _pickedImages.add(file));
    }
  }

  Future<void> _handleSubmit() async {
    if (_pickedImages.isEmpty) return;

    final controller = Get.find<AppController>();
    final t = controller.t;

    setState(() => _isUploading = true);
    
    final paths = _pickedImages.map((e) => e.path).toList();
    final success = await controller.addImagesToJob(widget.uuid, paths);
    
    if (mounted) {
      setState(() => _isUploading = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t('uploadSuccess'))),
        );
        // Refresh local lists so the UI reflects the new state
        controller.loadJobs();
        
        Navigator.pop(context); // Close the upload sheet
        Navigator.pop(context); // Close the details sheet to force refresh
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t('error'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();
    final t = controller.t;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t('problemImages'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  text: t('takePhoto'),
                  outlined: true,
                  onPressed: () => _pickImage(ImageSource.camera),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppButton(
                  text: t('chooseGallery'),
                  outlined: true,
                  onPressed: () => _pickImage(ImageSource.gallery),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (_pickedImages.isNotEmpty) ...[
            SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _pickedImages.length,
                itemBuilder: (context, index) {
                  return Stack(
                    children: [
                      Container(
                        width: 100,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          image: DecorationImage(
                            image: FileImage(File(_pickedImages[index].path)),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 4,
                        top: 0,
                        child: IconButton(
                          icon: const Icon(Icons.cancel, color: Colors.white),
                          onPressed: () => setState(() => _pickedImages.removeAt(index)),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
          AppButton(
            text: t('complete'),
            onPressed: _pickedImages.isEmpty || _isUploading ? null : () => _handleSubmit(),
            isLoading: _isUploading,
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _ImageTile extends StatelessWidget {
  final String url;
  const _ImageTile({required this.url});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: AppThemeColors.divider(context),
        borderRadius: BorderRadius.circular(12),
        image: DecorationImage(
          image: NetworkImage(url),
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}


class CustomerNotificationsTab extends StatelessWidget {
  const CustomerNotificationsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();

    return Obx(() {
      final t = controller.t;
      final notifications = controller.notifications;

      return notifications.isEmpty
          ? EmptyState(
              title: t('noNotifications'),
              subtitle: t('noNotificationsSubtitle'),
              icon: Icons.notifications_none,
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final item = notifications[index];
                final title = controller.translateForUi(item.title);
                final message = controller.translateForUi(item.message);
                return AppCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.primary.withOpacity(0.12),
                        child: const Icon(
                          Icons.notifications,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              message,
                              style: TextStyle(
                                color: AppThemeColors.textSecondary(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formatDate(
                                item.date,
                                locale: controller.locale.languageCode,
                              ),
                              style: TextStyle(
                                color: AppThemeColors.textSecondary(context),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
    });
  }
}

class CustomerProfileTab extends StatefulWidget {
  const CustomerProfileTab({super.key});

  @override
  State<CustomerProfileTab> createState() => _CustomerProfileTabState();
}

class _CustomerProfileTabState extends State<CustomerProfileTab> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  Customer? _cachedCustomer;
  bool _isDetectingLocation = false;

  Future<void> _detectLocation() async {
    if (!mounted) return;
    setState(() => _isDetectingLocation = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) return;

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final loc = [p.subLocality, p.locality, p.administrativeArea]
            .where((s) => s != null && s.isNotEmpty)
            .join(', ');
        _locationController.text = loc;
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _isDetectingLocation = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _syncControllers(Customer customer) {
    _nameController.text = customer.name;
    _phoneController.text = customer.phone;
    _locationController.text = customer.location;
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();

    return Obx(() {
      final t = controller.t;
      final customer = controller.currentCustomer;
      if (customer == null) return const SizedBox();

      if (_cachedCustomer?.id != customer.id || _cachedCustomer != customer) {
        _cachedCustomer = customer;
        _syncControllers(customer);
      }

      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppCard(
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.person, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 12),
                Text(
                  customer.name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  customer.location,
                  style: TextStyle(
                    color: AppThemeColors.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          SectionTitle(title: t('editProfile')),
          AppTextField(
            label: t('fullName'),
            controller: _nameController,
            icon: Icons.person,
          ),
          AppTextField(
            label: t('phoneNumber'),
            controller: _phoneController,
            icon: Icons.phone,
            keyboardType: TextInputType.phone,
          ),
          AppTextField(
            label: t('location'),
            controller: _locationController,
            icon: Icons.location_on,
            suffixIcon: _isDetectingLocation
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    icon: const Icon(Icons.my_location),
                    onPressed: _detectLocation,
                  ),
          ),
          const SizedBox(height: 8),
          AppButton(
            text: t('saveChanges'),
            isLoading: controller.isBusy('update_profile'),
            onPressed: () async {
              if (_nameController.text.trim().isEmpty ||
                  _phoneController.text.trim().isEmpty ||
                  _locationController.text.trim().isEmpty) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(t('fillAllFields'))));
                return;
              }
              await controller.updateCustomerProfile(
                name: _nameController.text.trim(),
                phone: _phoneController.text.trim(),
                location: _locationController.text.trim(),
              );
              if (mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(t('profileUpdated'))));
              }
            },
          ),
          const SizedBox(height: 12),
          Text(t('language')),
          const SizedBox(height: 8),
          LanguageToggle(
            value: controller.language,
            onChanged: controller.setLanguage,
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: Text(t('pushNotifications')),
            subtitle: Text(t('pushNotificationsSubtitle')),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const PushNotificationSetupScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(t('privacyPolicy')),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(t('termsConditions')),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const TermsConditionsScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          AppButton(
            text: t('logout'),
            color: AppColors.danger,
            isLoading: controller.isBusy('logout'),
            onPressed: () async {
              await controller.logoutCustomer();
            },
          ),
        ],
      );
    });
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
