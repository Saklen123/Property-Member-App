import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';

class SocietyAdminReportsPage extends StatelessWidget {
  const SocietyAdminReportsPage({
    super.key,
    required this.onOpenModule,
  });

  final ValueChanged<String> onOpenModule;

  static const _reportGroups = <_ReportGroup>[
    _ReportGroup(
      title: 'Financial reports',
      reports: [
        _ReportLink(
          title: 'Accounts & ledgers',
          description:
              'Trial balance, statements, journals, and ledger queries',
          moduleId: 'accounts',
          icon: Icons.account_tree_outlined,
        ),
        _ReportLink(
          title: 'Income',
          description: 'Member dues, receipts, and statements',
          moduleId: 'income',
          icon: Icons.account_balance_wallet_outlined,
        ),
        _ReportLink(
          title: 'Expense',
          description: 'Invoices, payments, and procurement records',
          moduleId: 'expense',
          icon: Icons.receipt_long_rounded,
        ),
        _ReportLink(
          title: 'Bank & Cash',
          description: 'Account balances and transaction history',
          moduleId: 'bankCash',
          icon: Icons.account_balance_rounded,
        ),
      ],
    ),
    _ReportGroup(
      title: 'Operations & community',
      reports: [
        _ReportLink(
          title: 'Gatekeeper',
          description: 'Visitor, incident, and patrol records',
          moduleId: 'gatekeeper',
          icon: Icons.shield_outlined,
        ),
        _ReportLink(
          title: 'Asset & Inventory',
          description: 'Tracked assets, stock balances, and history',
          moduleId: 'assetInventory',
          icon: Icons.inventory_2_outlined,
        ),
        _ReportLink(
          title: 'Community Forms',
          description: 'Forms, submitted responses, and documents',
          moduleId: 'communityForms',
          icon: Icons.assignment_outlined,
        ),
        _ReportLink(
          title: 'Amenity & Event',
          description: 'Society amenities and community events',
          moduleId: 'amenityEvent',
          icon: Icons.celebration_outlined,
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: const Text('Admin Reports'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Card(
              color: AppColors.white,
              elevation: 0,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Choose a report area to view its available records. '
                  'Reports are read-only and open in their related modules.',
                  style: TextStyle(height: 1.4),
                ),
              ),
            ),
            for (final group in _reportGroups) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 20, 2, 8),
                child: Text(
                  group.title,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (final report in group.reports)
                Card(
                  color: AppColors.white,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(report.icon, color: AppColors.primary),
                    title: Text(
                      report.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(report.description),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => onOpenModule(report.moduleId),
                  ),
                ),
            ],
          ],
        ),
      );
}

class _ReportGroup {
  const _ReportGroup({required this.title, required this.reports});

  final String title;
  final List<_ReportLink> reports;
}

class _ReportLink {
  const _ReportLink({
    required this.title,
    required this.description,
    required this.moduleId,
    required this.icon,
  });

  final String title;
  final String description;
  final String moduleId;
  final IconData icon;
}
