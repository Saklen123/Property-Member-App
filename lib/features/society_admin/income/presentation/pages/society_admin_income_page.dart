import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_income_repository.dart';

class SocietyAdminIncomePage extends StatefulWidget {
  const SocietyAdminIncomePage({super.key});

  @override
  State<SocietyAdminIncomePage> createState() => _SocietyAdminIncomePageState();
}

class _SocietyAdminIncomePageState extends State<SocietyAdminIncomePage> {
  final _repository = SocietyAdminIncomeRepository();
  final _searchController = TextEditingController();
  late Future<List<SocietyIncomeDue>> _dues;
  late Future<List<SocietyIncomeReceipt>> _receipts;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _dues = _repository.loadMemberDues();
    _receipts = _repository.loadReceipts();
  }

  @override
  void dispose() {
    _repository.close();
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _dues = _repository.loadMemberDues();
      _receipts = _repository.loadReceipts();
    });
  }

  Future<void> _refresh() async {
    final duesFuture = _repository.loadMemberDues();
    final receiptsFuture = _repository.loadReceipts();
    setState(() {
      _dues = duesFuture;
      _receipts = receiptsFuture;
    });
    try {
      await Future.wait([duesFuture, receiptsFuture]);
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  void _reloadReceipts() {
    setState(() => _receipts = _repository.loadReceipts());
  }

  Future<void> _openStatement(SocietyIncomeDue due) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SocietyAdminIncomeStatementPage(
          title: due.unitLabel,
          subtitle: due.billToName,
          loadStatement: () => _repository.loadUnitStatement(due.unitId),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text(
          'Income Tracker',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<List<SocietyIncomeDue>>(
        future: _dues,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _IncomeErrorView(
              message: _errorMessage(snapshot.error!),
              onRetry: _reload,
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final dues = snapshot.data!;
          final query = _search.trim().toLowerCase();
          final visibleDues = dues.where((due) {
            if (query.isEmpty) return true;
            return [
              due.unitLabel,
              due.unitNumber,
              due.blockName,
              due.unitCategory,
              due.billToName,
              due.email,
              due.mobile,
            ].whereType<String>().any(
                  (value) => value.toLowerCase().contains(query),
                );
          }).toList(growable: false);
          final totalDueMinor = dues.fold<int>(
            0,
            (total, due) => total + due.dueMinor,
          );

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _IncomeSummaryCard(
                  unitCount: dues.length,
                  totalDueMinor: totalDueMinor,
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _search = value),
                  decoration: InputDecoration(
                    hintText: 'Search unit or resident',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _search = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.lightGrey),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.lightGrey),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Member accounts',
                  style: TextStyle(
                    color: AppColors.black,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                if (visibleDues.isEmpty)
                  _IncomeEmptyView(
                    message: dues.isEmpty
                        ? 'No member income accounts were found.'
                        : 'No accounts match your search.',
                  )
                else
                  ...visibleDues.map(
                    (due) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _IncomeDueCard(
                        due: due,
                        onTap: () => _openStatement(due),
                      ),
                    ),
                  ),
                const SizedBox(height: 22),
                const Text(
                  'Receipts this financial year',
                  style: TextStyle(
                    color: AppColors.black,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                _buildReceipts(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildReceipts() {
    return FutureBuilder<List<SocietyIncomeReceipt>>(
      future: _receipts,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _IncomeErrorView(
            message: _errorMessage(snapshot.error!),
            onRetry: _reloadReceipts,
          );
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final receipts = snapshot.data!;
        if (receipts.isEmpty) {
          return const _IncomeEmptyView(
            message: 'No receipts were found for this financial year.',
          );
        }
        final totalCollected = receipts.fold<int>(
          0,
          (total, receipt) =>
              total + (receipt.voided ? 0 : receipt.amountMinor),
        );
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Collected',
                      style: TextStyle(color: AppColors.grey),
                    ),
                  ),
                  Text(
                    _formatMoney(totalCollected),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            ...receipts.map(
              (receipt) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ReceiptCard(receipt: receipt),
              ),
            ),
          ],
        );
      },
    );
  }
}

class SocietyAdminIncomeStatementPage extends StatefulWidget {
  const SocietyAdminIncomeStatementPage({
    required this.title,
    required this.loadStatement,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Future<SocietyIncomeStatement> Function() loadStatement;

  @override
  State<SocietyAdminIncomeStatementPage> createState() =>
      _SocietyAdminIncomeStatementPageState();
}

class _SocietyAdminIncomeStatementPageState
    extends State<SocietyAdminIncomeStatementPage> {
  late Future<SocietyIncomeStatement> _statement;

  @override
  void initState() {
    super.initState();
    _statement = widget.loadStatement();
  }

  void _reload() {
    setState(() => _statement = widget.loadStatement());
  }

  Future<void> _refresh() async {
    final future = widget.loadStatement();
    setState(() => _statement = future);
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<SocietyIncomeStatement>(
        future: _statement,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _IncomeErrorView(
              message: _errorMessage(snapshot.error!),
              onRetry: _reload,
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final statement = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (widget.subtitle?.isNotEmpty == true) ...[
                  Text(
                    widget.subtitle!,
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _StatementSummaryCard(statement: statement),
                const SizedBox(height: 20),
                const Text(
                  'Account activity',
                  style: TextStyle(
                    color: AppColors.black,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                if (statement.ledger.isEmpty)
                  const _IncomeEmptyView(
                    message: 'No invoices, payments, or credit notes found.',
                  )
                else
                  ...statement.ledger.reversed.map(
                    (row) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _StatementLedgerCard(row: row),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _IncomeSummaryCard extends StatelessWidget {
  const _IncomeSummaryCard({
    required this.unitCount,
    required this.totalDueMinor,
  });

  final int unitCount;
  final int totalDueMinor;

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
            Icons.account_balance_wallet_outlined,
            color: AppColors.accentLight,
            size: 30,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Outstanding member dues',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatMoney(totalDueMinor),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$unitCount member ${unitCount == 1 ? 'account' : 'accounts'}',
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

class _IncomeDueCard extends StatelessWidget {
  const _IncomeDueCard({required this.due, required this.onTap});

  final SocietyIncomeDue due;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final details = [
      due.billToName,
      due.unitCategory,
      due.blockName,
    ].whereType<String>().where((value) => value.isNotEmpty).join(' · ');

    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        title: Text(
          due.unitLabel,
          style: const TextStyle(
            color: AppColors.black,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (details.isNotEmpty)
                Text(details, style: const TextStyle(color: AppColors.grey)),
              const SizedBox(height: 4),
              Text(
                [
                  due.mobile,
                  due.email,
                ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' · '),
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 7),
              _FollowUpStatus(status: due.followUpStatus),
              if (due.nextFollowUpDate?.isNotEmpty == true) ...[
                const SizedBox(height: 4),
                Text(
                  'Next follow-up: ${due.nextFollowUpDate}',
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _formatMoney(due.dueMinor),
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Due',
              style: TextStyle(color: AppColors.grey, fontSize: 11),
            ),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }
}

class _FollowUpStatus extends StatelessWidget {
  const _FollowUpStatus({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final label = status
        .toLowerCase()
        .split('_')
        .map((word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Follow-up: $label',
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _StatementSummaryCard extends StatelessWidget {
  const _StatementSummaryCard({required this.statement});

  final SocietyIncomeStatement statement;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _StatementAmountLine(
              label: 'Current due',
              amountMinor: statement.currentDueMinor,
            ),
            _StatementAmountLine(
              label: 'Advance',
              amountMinor: statement.currentAdvanceMinor,
            ),
            _StatementAmountLine(
              label: 'Net balance',
              amountMinor: statement.netBalanceMinor,
              emphasize: true,
            ),
            _StatementAmountLine(
              label: 'Refundable deposit',
              amountMinor: statement.refundableDepositMinor,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatementAmountLine extends StatelessWidget {
  const _StatementAmountLine({
    required this.label,
    required this.amountMinor,
    this.emphasize = false,
  });

  final String label;
  final int amountMinor;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: emphasize ? AppColors.primary : AppColors.black,
      fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
      fontSize: emphasize ? 14 : 13,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(_formatMoney(amountMinor), style: style),
        ],
      ),
    );
  }
}

class _StatementLedgerCard extends StatelessWidget {
  const _StatementLedgerCard({required this.row});

  final SocietyIncomeLedgerRow row;

  @override
  Widget build(BuildContext context) {
    final isInvoice = row.type == 'INVOICE';
    final amountMinor = isInvoice ? row.debitMinor : row.creditMinor;
    final amountLabel = isInvoice ? 'Debit' : 'Credit';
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
                    row.type.replaceAll('_', ' '),
                    style: const TextStyle(
                      color: AppColors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  _formatMoney(amountMinor),
                  style: TextStyle(
                    color: isInvoice ? AppColors.primary : AppColors.grey,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              '${row.reference} · ${row.date}',
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
            const SizedBox(height: 5),
            Text(
              '${row.accountName} · $amountLabel: ${_formatMoney(amountMinor)}',
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
            Text(
              'Closing balance: ${_formatMoney(row.closingBalanceMinor)}'
              '${row.outstandingMinor > 0 ? ' · Outstanding: ${_formatMoney(row.outstandingMinor)}' : ''}',
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
            if (row.voided) ...[
              const SizedBox(height: 7),
              Text(
                row.voidReason?.isNotEmpty == true
                    ? 'Voided · ${row.voidReason}'
                    : 'Voided',
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReceiptCard extends StatelessWidget {
  const _ReceiptCard({required this.receipt});

  final SocietyIncomeReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final partyName = receipt.unitLabel ??
        receipt.nonMemberVendorName ??
        'Unidentified collection';
    final allocatedInvoices =
        receipt.appliedTo.map((item) => item.invoiceNo).join(', ');
    final allocationParts = [
      if (receipt.forHeads.isNotEmpty) receipt.forHeads.join(', '),
      if (allocatedInvoices.isNotEmpty) 'Invoice $allocatedInvoices',
      if (receipt.forHeads.isEmpty && allocatedInvoices.isEmpty) 'On account',
    ];
    final instrumentParts = [
      receipt.instrumentType.replaceAll('_', ' '),
      if (receipt.instrumentNo?.isNotEmpty == true) receipt.instrumentNo!,
    ];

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
                    receipt.receiptNo,
                    style: const TextStyle(
                      color: AppColors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  _formatMoney(receipt.amountMinor),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              '$partyName · ${receipt.postedDate}',
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
            const SizedBox(height: 5),
            Text(
              '${allocationParts.join(' · ')} · ${instrumentParts.join(' · ')}',
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
            if (receipt.voided) ...[
              const SizedBox(height: 7),
              const Text(
                'Voided',
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _IncomeEmptyView extends StatelessWidget {
  const _IncomeEmptyView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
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

class _IncomeErrorView extends StatelessWidget {
  const _IncomeErrorView({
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
  return 'Could not load income information. Please try again.';
}
