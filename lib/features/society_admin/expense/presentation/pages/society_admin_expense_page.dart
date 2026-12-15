import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_expense_repository.dart';

class SocietyAdminExpensePage extends StatefulWidget {
  const SocietyAdminExpensePage({super.key});

  @override
  State<SocietyAdminExpensePage> createState() =>
      _SocietyAdminExpensePageState();
}

class _SocietyAdminExpensePageState extends State<SocietyAdminExpensePage> {
  final _repository = SocietyAdminExpenseRepository();
  late Future<SocietyAdminExpenseData> _data;

  @override
  void initState() {
    super.initState();
    _data = _repository.loadOverview();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  void _reload() {
    setState(() => _data = _repository.loadOverview());
  }

  Future<void> _refresh() async {
    final future = _repository.loadOverview();
    setState(() => _data = future);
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
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: const Text(
            'Expense',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          bottom: const TabBar(
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: AppColors.accentLight,
            tabs: [
              Tab(text: 'Bills'),
              Tab(text: 'Payments'),
              Tab(text: 'Vendors'),
              Tab(text: 'Procurement'),
            ],
          ),
        ),
        body: FutureBuilder<SocietyAdminExpenseData>(
          future: _data,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _ExpenseErrorView(
                message: _errorMessage(snapshot.error!),
                onRetry: _reload,
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final data = snapshot.data!;
            return TabBarView(
              children: [
                _ExpenseBillsTab(
                  invoices: data.invoices,
                  onRefresh: _refresh,
                ),
                _ExpensePaymentsTab(
                  payments: data.payments,
                  onRefresh: _refresh,
                ),
                _ExpenseVendorsTab(
                  vendors: data.vendors,
                  invoices: data.invoices,
                  payments: data.payments,
                  onRefresh: _refresh,
                ),
                _ExpenseProcurementTab(
                  data: data,
                  onRefresh: _refresh,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ExpenseBillsTab extends StatelessWidget {
  const _ExpenseBillsTab({
    required this.invoices,
    required this.onRefresh,
  });

  final List<SocietyExpenseInvoice> invoices;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final outstanding = invoices
        .where((invoice) => invoice.status != 'VOIDED')
        .fold<int>(0, (total, invoice) => total + invoice.outstandingMinor);
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ExpenseSummaryCard(
            label: 'Outstanding bills',
            amountMinor: outstanding,
            countLabel:
                '${invoices.length} ${invoices.length == 1 ? 'bill' : 'bills'}',
          ),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'Expense bills'),
          const SizedBox(height: 8),
          if (invoices.isEmpty)
            const _ExpenseEmptyView(message: 'No expense bills found.')
          else
            ...invoices.map(
              (invoice) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ExpenseInvoiceCard(invoice: invoice),
              ),
            ),
        ],
      ),
    );
  }
}

class _ExpenseInvoiceCard extends StatelessWidget {
  const _ExpenseInvoiceCard({required this.invoice});

  final SocietyExpenseInvoice invoice;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Text(
          invoice.invoiceNo,
          style: const TextStyle(
            color: AppColors.black,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${invoice.vendorName} · ${invoice.invoiceDate} · ${invoice.status}',
            style: const TextStyle(color: AppColors.grey, fontSize: 12),
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _formatMoney(invoice.grossMinor),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Due ${_formatMoney(invoice.outstandingMinor)}',
              style: const TextStyle(color: AppColors.grey, fontSize: 10),
            ),
          ],
        ),
        children: [
          _DetailLine(
            label: 'Vendor invoice',
            value: invoice.vendorInvoiceNo ?? 'Not provided',
          ),
          _DetailLine(label: 'Due date', value: invoice.dueDate ?? 'Not set'),
          _DetailLine(label: 'Net', value: _formatMoney(invoice.netMinor)),
          _DetailLine(label: 'GST', value: _formatMoney(invoice.gstMinor)),
          _DetailLine(label: 'Paid', value: _formatMoney(invoice.paidMinor)),
          const Divider(height: 22),
          if (invoice.lines.isEmpty)
            const Text(
              'No bill line details available.',
              style: TextStyle(color: AppColors.grey, fontSize: 12),
            )
          else
            ...invoice.lines.map(
              (line) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            line.accountName,
                            style: const TextStyle(
                              color: AppColors.black,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                          if (line.description?.isNotEmpty == true)
                            Text(
                              line.description!,
                              style: const TextStyle(
                                color: AppColors.grey,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      _formatMoney(line.amountMinor + line.gstAmountMinor),
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ExpensePaymentsTab extends StatelessWidget {
  const _ExpensePaymentsTab({
    required this.payments,
    required this.onRefresh,
  });

  final List<SocietyExpensePayment> payments;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final totalPaid = payments
        .where((payment) => !payment.voided)
        .fold<int>(0, (total, payment) => total + payment.amountMinor);
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ExpenseSummaryCard(
            label: 'Payments recorded',
            amountMinor: totalPaid,
            countLabel:
                '${payments.length} ${payments.length == 1 ? 'payment' : 'payments'}',
          ),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'Expense payments'),
          const SizedBox(height: 8),
          if (payments.isEmpty)
            const _ExpenseEmptyView(message: 'No expense payments found.')
          else
            ...payments.map(
              (payment) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ExpensePaymentCard(payment: payment),
              ),
            ),
        ],
      ),
    );
  }
}

class _ExpensePaymentCard extends StatelessWidget {
  const _ExpensePaymentCard({required this.payment});

  final SocietyExpensePayment payment;

  @override
  Widget build(BuildContext context) {
    final mode = [
      payment.instrumentType.replaceAll('_', ' '),
      if (payment.instrumentNo?.isNotEmpty == true) payment.instrumentNo!,
    ].join(' · ');
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    payment.paymentNo,
                    style: const TextStyle(
                      color: AppColors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  _formatMoney(payment.amountMinor),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              '${payment.vendorName} · ${payment.paidDate}',
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
            const SizedBox(height: 5),
            Text(
              '$mode · Allocated ${_formatMoney(payment.allocatedMinor)}',
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
            if (payment.voided) ...[
              const SizedBox(height: 7),
              const _ExpenseStatusBadge(status: 'VOIDED'),
            ],
          ],
        ),
      ),
    );
  }
}

class _ExpenseVendorsTab extends StatelessWidget {
  const _ExpenseVendorsTab({
    required this.vendors,
    required this.invoices,
    required this.payments,
    required this.onRefresh,
  });

  final List<SocietyExpenseVendor> vendors;
  final List<SocietyExpenseInvoice> invoices;
  final List<SocietyExpensePayment> payments;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionHeading(title: 'Expense vendors'),
          const SizedBox(height: 8),
          if (vendors.isEmpty)
            const _ExpenseEmptyView(message: 'No active expense vendors found.')
          else
            ...vendors.map((vendor) {
              final outstanding = invoices
                  .where(
                    (invoice) =>
                        invoice.vendorId == vendor.id &&
                        invoice.status != 'VOIDED',
                  )
                  .fold<int>(
                    0,
                    (total, invoice) => total + invoice.outstandingMinor,
                  );
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  color: AppColors.surface,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.lightGrey),
                  ),
                  child: ListTile(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SocietyAdminExpenseVendorPage(
                          vendor: vendor,
                          invoices: invoices
                              .where((item) => item.vendorId == vendor.id)
                              .toList(growable: false),
                          payments: payments
                              .where((item) => item.vendorId == vendor.id)
                              .toList(growable: false),
                        ),
                      ),
                    ),
                    title: Text(
                      vendor.name,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      [
                        vendor.code,
                        vendor.contactPerson,
                        vendor.phone,
                      ]
                          .whereType<String>()
                          .where((text) => text.isNotEmpty)
                          .join(' · '),
                      style:
                          const TextStyle(color: AppColors.grey, fontSize: 12),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _formatMoney(outstanding),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text(
                          'Outstanding',
                          style: TextStyle(color: AppColors.grey, fontSize: 10),
                        ),
                      ],
                    ),
                    isThreeLine: true,
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class SocietyAdminExpenseVendorPage extends StatelessWidget {
  const SocietyAdminExpenseVendorPage({
    required this.vendor,
    required this.invoices,
    required this.payments,
    super.key,
  });

  final SocietyExpenseVendor vendor;
  final List<SocietyExpenseInvoice> invoices;
  final List<SocietyExpensePayment> payments;

  @override
  Widget build(BuildContext context) {
    final outstanding = invoices
        .where((invoice) => invoice.status != 'VOIDED')
        .fold<int>(0, (total, invoice) => total + invoice.outstandingMinor);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(vendor.name),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ExpenseSummaryCard(
            label: 'Outstanding to ${vendor.name}',
            amountMinor: outstanding,
            countLabel: vendor.code,
          ),
          const SizedBox(height: 14),
          if (vendor.contactPerson?.isNotEmpty == true)
            _DetailLine(label: 'Contact', value: vendor.contactPerson!),
          if (vendor.phone?.isNotEmpty == true)
            _DetailLine(label: 'Phone', value: vendor.phone!),
          if (vendor.email?.isNotEmpty == true)
            _DetailLine(label: 'Email', value: vendor.email!),
          if (vendor.gstin?.isNotEmpty == true)
            _DetailLine(label: 'GSTIN', value: vendor.gstin!),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'Bills'),
          const SizedBox(height: 8),
          if (invoices.isEmpty)
            const _ExpenseEmptyView(message: 'No bills for this vendor.')
          else
            ...invoices.map(
              (invoice) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ExpenseInvoiceCard(invoice: invoice),
              ),
            ),
          const SizedBox(height: 12),
          const _SectionHeading(title: 'Payments'),
          const SizedBox(height: 8),
          if (payments.isEmpty)
            const _ExpenseEmptyView(message: 'No payments for this vendor.')
          else
            ...payments.map(
              (payment) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ExpensePaymentCard(payment: payment),
              ),
            ),
        ],
      ),
    );
  }
}

class _ExpenseProcurementTab extends StatelessWidget {
  const _ExpenseProcurementTab({
    required this.data,
    required this.onRefresh,
  });

  final SocietyAdminExpenseData data;
  final Future<void> Function() onRefresh;

  String _vendorName(String? id) {
    if (id == null) return 'Vendor not assigned';
    for (final vendor in data.vendors) {
      if (vendor.id == id) return vendor.name;
    }
    return 'Vendor';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionHeading(title: 'Purchase requests'),
          const SizedBox(height: 8),
          if (data.purchaseRequests.isEmpty)
            const _ExpenseEmptyView(message: 'No purchase requests found.')
          else
            ...data.purchaseRequests.map(
              (request) => _ProcurementCard(
                title: '${request.prNo} · ${request.title}',
                subtitle:
                    '${_vendorName(request.vendorId)} · ${request.approvalsGiven}/${request.approvalsRequired} approvals',
                amountMinor: request.estimatedAmountMinor,
                status: request.status,
              ),
            ),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'Purchase orders'),
          const SizedBox(height: 8),
          if (data.purchaseOrders.isEmpty)
            const _ExpenseEmptyView(message: 'No purchase orders found.')
          else
            ...data.purchaseOrders.map(
              (order) => _ProcurementCard(
                title: order.poNo,
                subtitle:
                    '${_vendorName(order.vendorId)} · ${order.orderDate} · ${order.approvalsGiven}/${order.approvalsRequired} approvals',
                amountMinor: order.netMinor,
                status: order.status,
              ),
            ),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'Goods received'),
          const SizedBox(height: 8),
          if (data.goodsReceipts.isEmpty)
            const _ExpenseEmptyView(message: 'No goods receipts found.')
          else
            ...data.goodsReceipts.map(
              (receipt) => _ProcurementCard(
                title: receipt.grNo,
                subtitle:
                    '${_vendorName(receipt.vendorId)} · ${receipt.receivedDate} · PO ${receipt.purchaseOrderId}',
                amountMinor: receipt.netMinor,
                status: receipt.status,
              ),
            ),
        ],
      ),
    );
  }
}

class _ProcurementCard extends StatelessWidget {
  const _ProcurementCard({
    required this.title,
    required this.subtitle,
    required this.amountMinor,
    required this.status,
  });

  final String title;
  final String subtitle;
  final int amountMinor;
  final String status;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: ListTile(
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.black,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(subtitle, style: const TextStyle(color: AppColors.grey)),
              const SizedBox(height: 6),
              _ExpenseStatusBadge(status: status),
            ],
          ),
        ),
        trailing: Text(
          _formatMoney(amountMinor),
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        isThreeLine: true,
      ),
    );
  }
}

class _ExpenseSummaryCard extends StatelessWidget {
  const _ExpenseSummaryCard({
    required this.label,
    required this.amountMinor,
    required this.countLabel,
  });

  final String label;
  final int amountMinor;
  final String countLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.receipt_long_rounded,
            color: AppColors.accentLight,
            size: 30,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatMoney(amountMinor),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  countLabel,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseStatusBadge extends StatelessWidget {
  const _ExpenseStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.replaceAll('_', ' '),
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.black,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppColors.black,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseEmptyView extends StatelessWidget {
  const _ExpenseEmptyView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.grey),
        ),
      ),
    );
  }
}

class _ExpenseErrorView extends StatelessWidget {
  const _ExpenseErrorView({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.grey,
              size: 40,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatMoney(int amountMinor) =>
    '₹${(amountMinor / 100).toStringAsFixed(2)}';

String _errorMessage(Object error) {
  if (error is SocietyAdminApiException) return error.message;
  return 'Could not load expense information. Please try again.';
}
