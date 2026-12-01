import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:jinanam_property_member/core/constants/app_colors.dart';
import 'package:jinanam_property_member/features/accounts/data/accounts_models.dart';
import 'package:jinanam_property_member/features/accounts/data/accounts_repository.dart';

class AccountsTab extends StatefulWidget {
  const AccountsTab({super.key});

  @override
  State<AccountsTab> createState() => _AccountsTabState();
}

class _AccountsTabState extends State<AccountsTab>
    with SingleTickerProviderStateMixin {
  static const _invoiceStatuses = [
    'All Payment Status',
    'Unpaid',
    'Partially Paid',
    'Paid',
    'Overdue',
  ];

  final AccountsRepository _repository = AccountsRepository();
  final TextEditingController _searchController = TextEditingController();
  late final TabController _tabController;

  int _currentTab = 0;
  String _searchQuery = '';
  String _invoiceStatus = _invoiceStatuses.first;
  String _ledgerType = 'ALL';
  DateTimeRange? _dateRange;

  bool _invoicesLoading = false;
  bool _receiptsLoading = false;
  bool _ledgerLoading = false;
  bool _invoicesLoaded = false;
  bool _receiptsLoaded = false;
  bool _ledgerLoaded = false;
  String? _invoicesError;
  String? _receiptsError;
  String? _ledgerError;
  List<ResidentAccountInvoice> _invoices = const [];
  ResidentAccountReceipts? _receipts;
  ResidentAccountLedger? _ledger;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this)
      ..addListener(_handleTabChanged);
    _loadTab(0);
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_handleTabChanged)
      ..dispose();
    _searchController.dispose();
    _repository.close();
    super.dispose();
  }

  void _handleTabChanged() {
    if (_tabController.indexIsChanging || _currentTab == _tabController.index) {
      return;
    }
    _currentTab = _tabController.index;
    setState(() {});
    _loadTab(_currentTab);
  }

  Future<void> _loadTab(int index, {bool force = false}) async {
    if ((index == 0 && _invoicesLoading) ||
        (index == 1 && _receiptsLoading) ||
        (index == 2 && _ledgerLoading)) {
      return;
    }
    if (!force) {
      if (index == 0 && (_invoicesLoading || _invoicesLoaded)) {
        return;
      }
      if (index == 1 && (_receiptsLoading || _receiptsLoaded)) {
        return;
      }
      if (index == 2 && (_ledgerLoading || _ledgerLoaded)) {
        return;
      }
    }

    switch (index) {
      case 0:
        setState(() {
          _invoicesLoading = true;
          _invoicesError = null;
        });
        try {
          final invoices = await _repository.loadInvoices();
          if (!mounted) return;
          setState(() {
            _invoices = invoices;
            _invoicesLoading = false;
            _invoicesLoaded = true;
          });
        } on AccountsException catch (error) {
          if (!mounted) return;
          setState(() {
            _invoicesError = error.message;
            _invoicesLoading = false;
          });
        }
        break;
      case 1:
        setState(() {
          _receiptsLoading = true;
          _receiptsError = null;
        });
        try {
          final receipts = await _repository.loadReceipts();
          if (!mounted) return;
          setState(() {
            _receipts = receipts;
            _receiptsLoading = false;
            _receiptsLoaded = true;
          });
        } on AccountsException catch (error) {
          if (!mounted) return;
          setState(() {
            _receiptsError = error.message;
            _receiptsLoading = false;
          });
        }
        break;
      case 2:
        setState(() {
          _ledgerLoading = true;
          _ledgerError = null;
        });
        try {
          final ledger = await _repository.loadLedger();
          if (!mounted) return;
          setState(() {
            _ledger = ledger;
            _ledgerLoading = false;
            _ledgerLoaded = true;
          });
        } on AccountsException catch (error) {
          if (!mounted) return;
          setState(() {
            _ledgerError = error.message;
            _ledgerLoading = false;
          });
        }
        break;
    }
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
  }

  Future<void> _chooseDateRange() async {
    final now = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _dateRange,
      helpText: 'Filter account records by date',
    );
    if (selected == null || !mounted) return;
    setState(() => _dateRange = selected);
  }

  bool get _hasFilters =>
      _searchQuery.trim().isNotEmpty ||
      _dateRange != null ||
      (_currentTab == 0 && _invoiceStatus != _invoiceStatuses.first) ||
      (_currentTab == 2 && _ledgerType != 'ALL');

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _dateRange = null;
      _invoiceStatus = _invoiceStatuses.first;
      _ledgerType = 'ALL';
    });
  }

  bool _matchesDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return _dateRange == null;
    final localDate = DateUtils.dateOnly(date.toLocal());
    if (_dateRange == null) return true;
    return !localDate.isBefore(DateUtils.dateOnly(_dateRange!.start)) &&
        !localDate.isAfter(DateUtils.dateOnly(_dateRange!.end));
  }

  bool _matchesSearch(Iterable<String?> values) {
    final query = _searchQuery.trim().toLowerCase();
    return query.isEmpty ||
        values.whereType<String>().any(
              (value) => value.toLowerCase().contains(query),
            );
  }

  List<ResidentAccountInvoice> get _filteredInvoices => _invoices.where((item) {
        final matchesStatus = _invoiceStatus == _invoiceStatuses.first ||
            item.paymentStatus == _invoiceStatus;
        return matchesStatus &&
            _matchesDate(item.invoiceDate) &&
            _matchesSearch([
              item.invoiceNo,
              item.totalMinor.toString(),
              ...item.lines.expand((line) => [line.accountName, line.comment]),
            ]);
      }).toList(growable: false);

  List<_ReceiptEntry> get _filteredReceipts {
    final receipts = _receipts;
    if (receipts == null) return const [];
    final entries = <_ReceiptEntry>[
      ...receipts.receipts.map(_ReceiptEntry.fromReceipt),
      ...receipts.creditNotes.map(_ReceiptEntry.fromCreditNote),
    ]
        .where(
          (entry) =>
              _matchesDate(entry.date) &&
              _matchesSearch([
                entry.reference,
                entry.mode,
                entry.unitLabel,
                entry.amountMinor.toString(),
                ...entry.labels,
              ]),
        )
        .toList()
      ..sort((first, second) => second.date.compareTo(first.date));
    return entries;
  }

  List<ResidentAccountLedgerRow> get _filteredLedger =>
      (_ledger?.rows ?? const <ResidentAccountLedgerRow>[]).where((row) {
        final matchesType = _ledgerType == 'ALL' ||
            (_ledgerType == 'DEBIT' && row.debitMinor > 0) ||
            (_ledgerType == 'CREDIT' && row.creditMinor > 0);
        return matchesType &&
            _matchesDate(row.date) &&
            _matchesSearch([
              row.refNo,
              row.accountName,
              row.type,
              row.debitMinor.toString(),
              row.creditMinor.toString(),
            ]);
      }).toList(growable: false);

  String get _dateFilterTooltip {
    final range = _dateRange;
    if (range == null) return 'Filter by date';
    return 'Date: ${_formatDate(range.start.toIso8601String())} – '
        '${_formatDate(range.end.toIso8601String())}';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Accounts'),
        actions: [
          if (_currentTab != 0)
            IconButton(
              tooltip: _currentTab == 1 ? 'Print receipts' : 'Print ledger',
              onPressed: _currentTab == 1 ? _printReceipts : _printLedger,
              icon: const Icon(Icons.print_outlined),
            ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => _loadTab(_currentTab, force: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppColors.accentLight,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Invoices'),
            Tab(text: 'Receipts'),
            Tab(text: 'Ledger'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildInvoicesTab(),
                _buildReceiptsTab(),
                _buildLedgerTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: switch (_currentTab) {
                0 => 'Search invoice, GL head, amount...',
                1 => 'Search receipt, payment mode, amount...',
                _ => 'Search reference, account, action...',
              },
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: _dateFilterTooltip,
                    onPressed: _chooseDateRange,
                    color:
                        _dateRange == null ? AppColors.grey : AppColors.primary,
                    icon: const Icon(Icons.filter_list_rounded),
                  ),
                  if (_dateRange != null)
                    IconButton(
                      tooltip: 'Clear date filter',
                      onPressed: () {
                        setState(() => _dateRange = null);
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
                  if (_searchQuery.isNotEmpty)
                    IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
                ],
              ),
              filled: true,
              fillColor: AppColors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: AppColors.lightGrey),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: AppColors.lightGrey),
              ),
            ),
          ),
          if (_currentTab == 0 || _currentTab == 2 || _hasFilters) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (_currentTab == 0)
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _invoiceStatus,
                      isExpanded: true,
                      decoration: _filterDecoration('Payment status'),
                      items: _invoiceStatuses
                          .map(
                            (status) => DropdownMenuItem(
                              value: status,
                              child: Text(status),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _invoiceStatus = value);
                      },
                    ),
                  )
                else if (_currentTab == 2)
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _ledgerType,
                      isExpanded: true,
                      decoration: _filterDecoration('Transaction type'),
                      items: const [
                        DropdownMenuItem(
                            value: 'ALL', child: Text('All transactions')),
                        DropdownMenuItem(value: 'DEBIT', child: Text('Debit')),
                        DropdownMenuItem(
                            value: 'CREDIT', child: Text('Credit')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _ledgerType = value);
                      },
                    ),
                  )
                else
                  const Spacer(),
                if (_hasFilters)
                  TextButton(
                    onPressed: _clearFilters,
                    child: const Text('Clear filters'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  InputDecoration _filterDecoration(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightGrey),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightGrey),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      );

  Widget _loadingState() => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );

  Widget _errorState(String message, VoidCallback onRetry) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                size: 44,
                color: AppColors.grey,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.grey, height: 1.4),
              ),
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

  Widget _buildInvoicesTab() {
    if (_invoicesLoading) return _loadingState();
    final error = _invoicesError;
    if (error != null) {
      return _errorState(error, () => _loadTab(0, force: true));
    }

    final invoices = _filteredInvoices;
    final outstanding = _invoices
        .where((invoice) => !invoice.voided)
        .fold<int>(0, (total, invoice) => total + invoice.outstandingMinor);
    final statuses = <String, int>{
      'Total': invoices.length,
      'Unpaid': invoices.where((i) => i.paymentStatus == 'Unpaid').length,
      'Partially Paid':
          invoices.where((i) => i.paymentStatus == 'Partially Paid').length,
      'Paid': invoices.where((i) => i.paymentStatus == 'Paid').length,
      'Overdue': invoices.where((i) => i.paymentStatus == 'Overdue').length,
    };

    return RefreshIndicator(
      onRefresh: () => _loadTab(0, force: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _outstandingCard(outstanding),
          const SizedBox(height: 12),
          SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: statuses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final status = statuses.entries.elementAt(index);
                return _InvoiceStat(label: status.key, value: status.value);
              },
            ),
          ),
          const SizedBox(height: 18),
          _sectionHeading('Invoices', invoices.length),
          const SizedBox(height: 8),
          if (invoices.isEmpty)
            const _AccountsEmptyState(
              message: 'No invoices match your filters.',
              icon: Icons.receipt_long_outlined,
            )
          else
            ...invoices.map(_invoiceCard),
        ],
      ),
    );
  }

  Widget _outstandingCard(int amountMinor) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: AppColors.headerGradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.2),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Outstanding Balance',
              style: TextStyle(
                fontSize: 12.5,
                color: Colors.white.withValues(alpha: 0.85),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _money(amountMinor),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      );

  Widget _sectionHeading(String label, int count) => Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.black,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            '$count records',
            style: const TextStyle(color: AppColors.grey, fontSize: 12),
          ),
        ],
      );

  Widget _invoiceCard(ResidentAccountInvoice invoice) {
    final statusColor = _statusColor(invoice.paymentStatus);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: AppColors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: InkWell(
        onTap: () => _showInvoiceDetails(invoice),
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      invoice.invoiceNo,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _StatusBadge(
                    label: invoice.paymentStatus,
                    color: statusColor,
                  ),
                  IconButton(
                    tooltip: 'Print invoice',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _printInvoice(invoice),
                    icon: const Icon(Icons.print_outlined, size: 19),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Bill date ${_formatDate(invoice.invoiceDate)}'
                '${invoice.dueDate == null ? '' : ' · Due ${_formatDate(invoice.dueDate!)}'}',
                style: const TextStyle(color: AppColors.grey, fontSize: 11.5),
              ),
              const SizedBox(height: 8),
              Text(
                invoice.lines.map((line) => line.accountName).join(', '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.black, fontSize: 12),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _AmountColumn(
                      label: 'Grand total',
                      value: _money(invoice.totalMinor),
                    ),
                  ),
                  Expanded(
                    child: _AmountColumn(
                      label: 'Paid',
                      value: _money(invoice.paidMinor),
                    ),
                  ),
                  Expanded(
                    child: _AmountColumn(
                      label: 'Balance due',
                      value: _money(invoice.outstandingMinor),
                      alignEnd: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showInvoiceDetails(ResidentAccountInvoice invoice) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: 0.88,
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Invoice ${invoice.invoiceNo}',
                          style: const TextStyle(
                            color: AppColors.black,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Print invoice',
                        onPressed: () => _printInvoice(invoice),
                        icon: const Icon(Icons.print_outlined),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    children: [
                      _detailRow('Status', invoice.paymentStatus),
                      _detailRow('Unit', invoice.unitLabel ?? '—'),
                      _detailRow('Bill date', _formatDate(invoice.invoiceDate)),
                      _detailRow(
                        'Due date',
                        invoice.dueDate == null
                            ? '—'
                            : _formatDate(invoice.dueDate!),
                      ),
                      _detailRow('Financial year', invoice.financialYear),
                      _detailRow('Source', _humanize(invoice.source)),
                      const SizedBox(height: 10),
                      const Text(
                        'Invoice items',
                        style: TextStyle(
                          color: AppColors.black,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...invoice.lines.map(
                        (line) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.lightGrey),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                line.accountName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.black,
                                ),
                              ),
                              if (line.comment?.isNotEmpty == true) ...[
                                const SizedBox(height: 4),
                                Text(
                                  line.comment!,
                                  style: const TextStyle(
                                    color: AppColors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              _detailRow('Amount', _money(line.amountMinor)),
                              _detailRow(
                                line.gstHeadName ?? 'GST',
                                _money(line.gstAmountMinor),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _detailRow('Subtotal', _money(invoice.subtotalMinor)),
                      _detailRow('GST', _money(invoice.gstTotalMinor)),
                      _detailRow('Grand total', _money(invoice.totalMinor)),
                      _detailRow('Paid', _money(invoice.paidMinor)),
                      _detailRow(
                        'Balance due',
                        _money(invoice.outstandingMinor),
                      ),
                      if (invoice.voidReason?.isNotEmpty == true)
                        _detailRow('Void reason', invoice.voidReason!),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReceiptsTab() {
    if (_receiptsLoading) return _loadingState();
    final error = _receiptsError;
    if (error != null) {
      return _errorState(error, () => _loadTab(1, force: true));
    }
    final entries = _filteredReceipts;
    return RefreshIndicator(
      onRefresh: () => _loadTab(1, force: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _sectionHeading('Receipts and credit notes', entries.length),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            const _AccountsEmptyState(
              message: 'No receipts or credit notes match your filters.',
              icon: Icons.receipt_long_outlined,
            )
          else
            ...entries.map(_receiptCard),
        ],
      ),
    );
  }

  Widget _receiptCard(_ReceiptEntry entry) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        color: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: const BorderSide(color: AppColors.lightGrey),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.reference,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (entry.voided)
                    const _StatusBadge(
                      label: 'Voided',
                      color: AppColors.grey,
                    ),
                  IconButton(
                    tooltip: 'Print receipt',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _printReceiptEntry(entry),
                    icon: const Icon(Icons.print_outlined, size: 19),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '${_formatDate(entry.date)} · ${entry.mode}'
                '${entry.instrumentNo?.isNotEmpty == true ? ' (${entry.instrumentNo})' : ''}',
                style: const TextStyle(color: AppColors.grey, fontSize: 11.5),
              ),
              if (entry.labels.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'For: ${entry.labels.join(', ')}',
                  style: const TextStyle(color: AppColors.grey, fontSize: 12),
                ),
              ],
              if (entry.comment?.isNotEmpty == true) ...[
                const SizedBox(height: 6),
                Text(
                  entry.comment!,
                  style: const TextStyle(color: AppColors.grey, fontSize: 12),
                ),
              ],
              if (entry.allocations.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Applied to: ${entry.allocations.map((item) => '${item.invoiceNo} (${_money(item.amountMinor)})').join(', ')}',
                  style: const TextStyle(color: AppColors.grey, fontSize: 12),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                _money(entry.amountMinor),
                style: const TextStyle(
                  color: AppColors.black,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _buildLedgerTab() {
    if (_ledgerLoading) return _loadingState();
    final error = _ledgerError;
    if (error != null) {
      return _errorState(error, () => _loadTab(2, force: true));
    }

    final rows = _filteredLedger;
    final totalDebit =
        rows.fold<int>(0, (total, row) => total + row.debitMinor);
    final totalCredit =
        rows.fold<int>(0, (total, row) => total + row.creditMinor);
    final closingBalance = rows.isEmpty ? 0 : rows.last.closingBalanceMinor;

    return RefreshIndicator(
      onRefresh: () => _loadTab(2, force: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: _LedgerSummary(
                  label: 'Total Debit',
                  amount: totalDebit,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _LedgerSummary(
                  label: 'Total Credit',
                  amount: totalCredit,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _LedgerSummary(
                  label: 'Closing',
                  amount: closingBalance,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _sectionHeading('Ledger transactions', rows.length),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            const _AccountsEmptyState(
              message: 'No ledger entries match your filters.',
              icon: Icons.menu_book_outlined,
            )
          else
            ...rows.map(_ledgerCard),
        ],
      ),
    );
  }

  Widget _ledgerCard(ResidentAccountLedgerRow row) {
    final typeColor = switch (row.type) {
      'INVOICE' => AppColors.iconBlue,
      'PAYMENT' => AppColors.success,
      'CREDIT_NOTE' => AppColors.iconAmber,
      _ => AppColors.grey,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: AppColors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    row.refNo,
                    style: const TextStyle(
                      color: AppColors.black,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _StatusBadge(label: _humanize(row.type), color: typeColor),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              '${_formatDate(row.date)} · ${row.accountName}',
              style: const TextStyle(color: AppColors.grey, fontSize: 11.5),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: _AmountColumn(
                    label: 'Debit',
                    value: row.debitMinor == 0 ? '—' : _money(row.debitMinor),
                  ),
                ),
                Expanded(
                  child: _AmountColumn(
                    label: 'Credit',
                    value: row.creditMinor == 0 ? '—' : _money(row.creditMinor),
                  ),
                ),
                Expanded(
                  child: _AmountColumn(
                    label: 'Balance',
                    value: _money(row.closingBalanceMinor),
                    alignEnd: true,
                  ),
                ),
              ],
            ),
            if (row.voided) ...[
              const SizedBox(height: 7),
              Text(
                row.voidReason?.isNotEmpty == true
                    ? 'Voided: ${row.voidReason}'
                    : 'Voided',
                style: const TextStyle(color: AppColors.error, fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _printInvoice(ResidentAccountInvoice invoice) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => [
          pw.Text(
            'Tax Invoice',
            style: const pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Invoice: ${invoice.invoiceNo}'),
          pw.Text('Bill date: ${_formatDate(invoice.invoiceDate)}'),
          pw.Text(
              'Due date: ${invoice.dueDate == null ? '—' : _formatDate(invoice.dueDate!)}'),
          pw.Text('Unit: ${invoice.unitLabel ?? '—'}'),
          pw.Text('Status: ${invoice.paymentStatus}'),
          pw.SizedBox(height: 18),
          pw.TableHelper.fromTextArray(
            headers: const ['GL Head / Description', 'Amount', 'GST', 'Total'],
            data: invoice.lines
                .map(
                  (line) => [
                    '${line.accountName}${line.comment == null ? '' : '\n${line.comment}'}',
                    _pdfMoney(line.amountMinor),
                    _pdfMoney(line.gstAmountMinor),
                    _pdfMoney(line.amountMinor + line.gstAmountMinor),
                  ],
                )
                .toList(growable: false),
            headerStyle: const pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration:
                const pw.BoxDecoration(color: PdfColor.fromInt(0xFF0A1E45)),
            cellPadding: const pw.EdgeInsets.all(6),
            border: pw.TableBorder.all(
              color: PdfColor.fromHex('#E2E8F0'),
              width: 0.5,
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Text('Subtotal: ${_pdfMoney(invoice.subtotalMinor)}'),
          pw.Text('GST: ${_pdfMoney(invoice.gstTotalMinor)}'),
          pw.Text('Grand Total: ${_pdfMoney(invoice.totalMinor)}'),
          pw.Text('Paid: ${_pdfMoney(invoice.paidMinor)}'),
          pw.Text('Balance Due: ${_pdfMoney(invoice.outstandingMinor)}'),
        ],
      ),
    );
    await _printDocument(
      document,
      'invoice-${_safeFileName(invoice.invoiceNo)}.pdf',
    );
  }

  Future<void> _printReceiptEntry(_ReceiptEntry entry) async {
    final document = pw.Document();
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              entry.isCreditNote ? 'Credit Note' : 'Payment Receipt',
              style: const pw.TextStyle(
                fontSize: 21,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Text('Reference: ${entry.reference}'),
            pw.Text('Date: ${_formatDate(entry.date)}'),
            pw.Text('Unit: ${entry.unitLabel ?? '—'}'),
            pw.Text('Mode: ${entry.mode}'),
            if (entry.instrumentNo?.isNotEmpty == true)
              pw.Text('Instrument: ${entry.instrumentNo}'),
            pw.Text(
                'For: ${entry.labels.isEmpty ? '—' : entry.labels.join(', ')}'),
            if (entry.comment?.isNotEmpty == true)
              pw.Text('Comment: ${entry.comment}'),
            if (entry.allocations.isNotEmpty) ...[
              pw.SizedBox(height: 14),
              pw.Text(
                'Applied to',
                style: const pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              ...entry.allocations.map(
                (allocation) => pw.Text(
                  '${allocation.invoiceNo}: ${_pdfMoney(allocation.amountMinor)}',
                ),
              ),
            ],
            pw.SizedBox(height: 20),
            pw.Text(
              'Amount: ${_pdfMoney(entry.amountMinor)}',
              style: const pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            if (entry.voided) pw.Text('VOIDED'),
          ],
        ),
      ),
    );
    await _printDocument(
      document,
      '${entry.isCreditNote ? 'credit-note' : 'receipt'}-${_safeFileName(entry.reference)}.pdf',
    );
  }

  Future<void> _printReceipts() async {
    final entries = _filteredReceipts;
    if (entries.isEmpty) {
      _showMessage('There are no receipts or credit notes to print.');
      return;
    }
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => [
          pw.Text(
            'Receipts and Credit Notes',
            style: const pw.TextStyle(
              fontSize: 19,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Reference',
              'Date',
              'Unit',
              'For',
              'Mode',
              'Amount'
            ],
            data: entries
                .map(
                  (entry) => [
                    entry.reference,
                    _formatDate(entry.date),
                    entry.unitLabel ?? '—',
                    entry.labels.join(', '),
                    entry.mode,
                    _pdfMoney(entry.amountMinor),
                  ],
                )
                .toList(growable: false),
            headerStyle: const pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration:
                const pw.BoxDecoration(color: PdfColor.fromInt(0xFF0A1E45)),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellPadding: const pw.EdgeInsets.all(5),
            border: pw.TableBorder.all(
              color: PdfColor.fromHex('#E2E8F0'),
              width: 0.5,
            ),
          ),
        ],
      ),
    );
    await _printDocument(document, 'resident-receipts.pdf');
  }

  Future<void> _printLedger() async {
    final rows = _filteredLedger;
    if (rows.isEmpty) {
      _showMessage('There are no ledger entries to print.');
      return;
    }
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => [
          pw.Text(
            'Account Ledger',
            style: const pw.TextStyle(
              fontSize: 19,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Date',
              'Reference',
              'Account',
              'Action',
              'Debit',
              'Credit',
              'Closing Balance',
            ],
            data: rows
                .map(
                  (row) => [
                    _formatDate(row.date),
                    row.refNo,
                    row.accountName,
                    _humanize(row.type),
                    row.debitMinor == 0 ? '—' : _pdfMoney(row.debitMinor),
                    row.creditMinor == 0 ? '—' : _pdfMoney(row.creditMinor),
                    _pdfMoney(row.closingBalanceMinor),
                  ],
                )
                .toList(growable: false),
            headerStyle: const pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration:
                const pw.BoxDecoration(color: PdfColor.fromInt(0xFF0A1E45)),
            cellStyle: const pw.TextStyle(fontSize: 7),
            cellPadding: const pw.EdgeInsets.all(5),
            border: pw.TableBorder.all(
              color: PdfColor.fromHex('#E2E8F0'),
              width: 0.5,
            ),
          ),
        ],
      ),
    );
    await _printDocument(document, 'resident-ledger.pdf');
  }

  Future<void> _printDocument(pw.Document document, String name) async {
    try {
      await Printing.layoutPdf(
        onLayout: (_) async => document.save(),
        name: name,
      );
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not open print preview: ${error.message}');
      }
    }
  }

  Widget _detailRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 112,
              child: Text(
                label,
                style: const TextStyle(color: AppColors.grey, fontSize: 12),
              ),
            ),
            Expanded(
              child: Text(
                value,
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

  Color _statusColor(String status) => switch (status) {
        'Paid' => AppColors.success,
        'Partially Paid' => AppColors.iconAmber,
        'Overdue' => AppColors.error,
        'VOIDED' => AppColors.grey,
        _ => AppColors.iconRed,
      };
}

class _ReceiptEntry {
  const _ReceiptEntry({
    required this.reference,
    required this.date,
    required this.unitLabel,
    required this.amountMinor,
    required this.mode,
    required this.instrumentNo,
    required this.labels,
    required this.comment,
    required this.allocations,
    required this.voided,
    required this.isCreditNote,
  });

  final String reference;
  final String date;
  final String? unitLabel;
  final int amountMinor;
  final String mode;
  final String? instrumentNo;
  final List<String> labels;
  final String? comment;
  final List<ResidentAccountReceiptAllocation> allocations;
  final bool voided;
  final bool isCreditNote;

  factory _ReceiptEntry.fromReceipt(ResidentAccountReceipt receipt) =>
      _ReceiptEntry(
        reference: receipt.receiptNo,
        date: receipt.postedDate,
        unitLabel: receipt.unitLabel,
        amountMinor: receipt.amountMinor,
        mode: receipt.instrumentType,
        instrumentNo: receipt.instrumentNo,
        labels: receipt.forHeads,
        comment: null,
        allocations: receipt.appliedTo,
        voided: receipt.voided,
        isCreditNote: false,
      );

  factory _ReceiptEntry.fromCreditNote(ResidentAccountCreditNote note) =>
      _ReceiptEntry(
        reference: note.creditNoteNo,
        date: note.postedDate,
        unitLabel: note.unitLabel,
        amountMinor: note.amountMinor,
        mode: 'Credit Note',
        instrumentNo: null,
        labels: [note.chartAccountName ?? 'General'],
        comment: note.comment,
        allocations: const [],
        voided: note.voided,
        isCreditNote: true,
      );
}

class _InvoiceStat extends StatelessWidget {
  const _InvoiceStat({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$value',
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.grey, fontSize: 10.5),
          ),
        ],
      ),
    );
  }
}

class _LedgerSummary extends StatelessWidget {
  const _LedgerSummary({required this.label, required this.amount});

  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.grey, fontSize: 10),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _money(amount),
              style: const TextStyle(
                color: AppColors.black,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountColumn extends StatelessWidget {
  const _AmountColumn({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.grey, fontSize: 10.5),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.black,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _AccountsEmptyState extends StatelessWidget {
  const _AccountsEmptyState({required this.message, required this.icon});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 18),
      child: Column(
        children: [
          Icon(icon, size: 44, color: AppColors.grey),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.grey, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

String _money(int minorUnits) => '₹${(minorUnits / 100).toStringAsFixed(2)}';

String _pdfMoney(int minorUnits) =>
    'INR ${(minorUnits / 100).toStringAsFixed(2)}';

String _safeFileName(String value) =>
    value.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '-');

String _formatDate(String value) {
  final date = DateTime.tryParse(value);
  if (date == null) return value;
  final local =
      RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) ? date : date.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year}';
}

String _humanize(String value) => value
    .toLowerCase()
    .split('_')
    .map((word) =>
        word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}')
    .join(' ');
