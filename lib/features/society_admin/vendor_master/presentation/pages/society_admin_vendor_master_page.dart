import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../../expense/data/society_admin_expense_repository.dart';

class SocietyAdminVendorMasterPage extends StatefulWidget {
  const SocietyAdminVendorMasterPage({
    super.key,
    this.repository,
  });

  final SocietyAdminExpenseRepository? repository;

  @override
  State<SocietyAdminVendorMasterPage> createState() =>
      _SocietyAdminVendorMasterPageState();
}

class _SocietyAdminVendorMasterPageState
    extends State<SocietyAdminVendorMasterPage> {
  late final SocietyAdminExpenseRepository _repository;
  late Future<List<SocietyExpenseVendor>> _vendors;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminExpenseRepository();
    _vendors = _repository.loadVendors(includeInactive: true);
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _refresh() async {
    final future = _repository.loadVendors(includeInactive: true);
    setState(() => _vendors = future);
    try {
      await future;
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: const Text('Vendor Master'),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: FutureBuilder<List<SocietyExpenseVendor>>(
          future: _vendors,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _VendorLoadState(
                message: snapshot.error is SocietyAdminApiException
                    ? (snapshot.error! as SocietyAdminApiException).message
                    : 'Could not load vendors.',
                onRetry: _refresh,
              );
            }
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            final vendors = snapshot.data!;
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: AppColors.white,
                    elevation: 0,
                    child: ListTile(
                      leading: const Icon(
                        Icons.storefront_outlined,
                        color: AppColors.primary,
                      ),
                      title: const Text(
                        'Registered vendors',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text('Society-wide,  '),
                      trailing: Text(
                        '${vendors.length}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (vendors.isEmpty)
                    const Card(
                      color: AppColors.white,
                      elevation: 0,
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No vendors are available.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    for (final vendor in vendors)
                      Card(
                        color: AppColors.white,
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(
                            vendor.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            [
                              vendor.code,
                              if (vendor.contactPerson?.isNotEmpty == true)
                                vendor.contactPerson!,
                              if (vendor.phone?.isNotEmpty == true)
                                vendor.phone!,
                              if (vendor.email?.isNotEmpty == true)
                                vendor.email!,
                              if (vendor.gstin?.isNotEmpty == true)
                                'GSTIN ${vendor.gstin}',
                              vendor.active ? 'Active' : 'Inactive',
                            ].join(' · '),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _showVendorDetails(context, vendor),
                        ),
                      ),
                ],
              ),
            );
          },
        ),
      );

  Future<void> _showVendorDetails(
    BuildContext context,
    SocietyExpenseVendor vendor,
  ) =>
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(vendor.name),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _VendorDetail(label: 'Vendor code', value: vendor.code),
                  _VendorDetail(
                    label: 'Contact person',
                    value: vendor.contactPerson,
                  ),
                  _VendorDetail(label: 'Phone', value: vendor.phone),
                  _VendorDetail(label: 'Email', value: vendor.email),
                  _VendorDetail(label: 'GSTIN', value: vendor.gstin),
                  _VendorDetail(
                    label: 'Status',
                    value: vendor.active ? 'Active' : 'Inactive',
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
}

class _VendorDetail extends StatelessWidget {
  const _VendorDetail({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(label, style: const TextStyle(color: AppColors.grey)),
        subtitle: Text(value?.isNotEmpty == true ? value! : 'Not provided'),
      );
}

class _VendorLoadState extends StatelessWidget {
  const _VendorLoadState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, color: AppColors.error),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
}
