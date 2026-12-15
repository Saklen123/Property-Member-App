import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_accounts_repository.dart';

class SocietyAdminAccountsPage extends StatefulWidget {
  const SocietyAdminAccountsPage({super.key});

  @override
  State<SocietyAdminAccountsPage> createState() =>
      _SocietyAdminAccountsPageState();
}

class _SocietyAdminAccountsPageState extends State<SocietyAdminAccountsPage> {
  final _repository = SocietyAdminAccountsRepository();
  late DateTime _from;
  late DateTime _to;
  late Future<SocietyAccountsOverview> _overview;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    final year = today.month >= 4 ? today.year : today.year - 1;
    _from = DateTime(year, 4, 1);
    _to = DateTime(today.year, today.month, today.day);
    _overview = _loadOverview();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  String get _fromText => _dateText(_from);
  String get _toText => _dateText(_to);

  Future<SocietyAccountsOverview> _loadOverview() =>
      _repository.loadOverview(from: _fromText, to: _toText);

  void _reload() {
    setState(() => _overview = _loadOverview());
  }

  Future<void> _refresh() async {
    final future = _loadOverview();
    setState(() => _overview = future);
    try {
      await future;
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _chooseDate({required bool chooseStart}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: chooseStart ? _from : _to,
      firstDate: chooseStart ? DateTime(2000) : _from,
      lastDate: chooseStart ? _to : DateTime.now(),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (chooseStart) {
        _from = DateTime(selected.year, selected.month, selected.day);
      } else {
        _to = DateTime(selected.year, selected.month, selected.day);
      }
      _overview = _loadOverview();
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 6,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: const Text(
            'Accounts',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          bottom: const TabBar(
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: AppColors.accentLight,
            tabs: [
              Tab(text: 'Chart'),
              Tab(text: 'Activity'),
              Tab(text: 'Trial Balance'),
              Tab(text: 'Statements'),
              Tab(text: 'Journals'),
              Tab(text: 'Ledger Query'),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: _AccountsDateFilter(
                from: _fromText,
                to: _toText,
                onChooseFrom: () => _chooseDate(chooseStart: true),
                onChooseTo: () => _chooseDate(chooseStart: false),
              ),
            ),
            Expanded(
              child: FutureBuilder<SocietyAccountsOverview>(
                future: _overview,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _AccountsErrorView(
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
                      _ChartAccountsTab(
                        accounts: data.chartAccounts,
                        onRefresh: _refresh,
                      ),
                      _AccountsActivityTab(
                        income: data.incomeRecords,
                        expense: data.expenseRecords,
                        onRefresh: _refresh,
                      ),
                      _TrialBalanceTab(
                        rows: data.trialBalance,
                        onRefresh: _refresh,
                      ),
                      _FinancialStatementsTab(
                        statements: data.financialStatements,
                        onRefresh: _refresh,
                      ),
                      _JournalEntriesTab(
                        entries: data.journalEntries,
                        onRefresh: _refresh,
                      ),
                      _LedgerQueryTab(
                        rows: data.ledgerRows,
                        onRefresh: _refresh,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountsDateFilter extends StatelessWidget {
  const _AccountsDateFilter({
    required this.from,
    required this.to,
    required this.onChooseFrom,
    required this.onChooseTo,
  });

  final String from;
  final String to;
  final VoidCallback onChooseFrom;
  final VoidCallback onChooseTo;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: _DateButton(
                label: 'From',
                date: from,
                onPressed: onChooseFrom,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _DateButton(
                label: 'To',
                date: to,
                onPressed: onChooseTo,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.date,
    required this.onPressed,
  });

  final String label;
  final String date;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(vertical: 8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.grey, fontSize: 11),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              const Icon(Icons.calendar_today_rounded, size: 14),
              const SizedBox(width: 6),
              Text(
                date,
                style: const TextStyle(
                  color: AppColors.black,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChartAccountsTab extends StatelessWidget {
  const _ChartAccountsTab({
    required this.accounts,
    required this.onRefresh,
  });

  final List<SocietyChartAccount> accounts;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    const types = ['ASSET', 'LIABILITY', 'INCOME', 'EXPENSE'];
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final type in types) ...[
            _SectionHeading(title: _prettyType(type)),
            const SizedBox(height: 8),
            ...accounts.where((account) => account.accountType == type).map(
                  (account) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _ChartAccountCard(account: account),
                  ),
                ),
          ],
          if (accounts.isEmpty)
            const _AccountsEmptyView(message: 'No chart accounts found.'),
        ],
      ),
    );
  }
}

class _ChartAccountCard extends StatelessWidget {
  const _ChartAccountCard({required this.account});

  final SocietyChartAccount account;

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
          account.name,
          style: const TextStyle(
            color: AppColors.black,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        subtitle: Text(
          '${account.glNo} · ${account.accountType}'
          '${account.isSystem ? ' · System' : ''}'
          '${account.deactivated ? ' · Inactive' : ''}',
          style: const TextStyle(color: AppColors.grey, fontSize: 11),
        ),
        trailing: account.openingBalanceMinor == 0
            ? null
            : Text(
                _formatMoney(account.openingBalanceMinor),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}

class _AccountsActivityTab extends StatelessWidget {
  const _AccountsActivityTab({
    required this.income,
    required this.expense,
    required this.onRefresh,
  });

  final List<SocietyAccountsRecord> income;
  final List<SocietyAccountsRecord> expense;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final incomeTotal = income
        .where((record) => !record.voided)
        .fold<int>(0, (total, record) => total + record.grossMinor);
    final expenseTotal = expense
        .where((record) => !record.voided)
        .fold<int>(0, (total, record) => total + record.grossMinor);
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _AccountsSummaryCard(
            title: 'Income for period',
            amountMinor: incomeTotal,
            subTitle: '${income.length} records',
          ),
          const SizedBox(height: 8),
          _AccountsSummaryCard(
            title: 'Expense for period',
            amountMinor: expenseTotal,
            subTitle: '${expense.length} records',
          ),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'Income entries'),
          const SizedBox(height: 8),
          if (income.isEmpty)
            const _AccountsEmptyView(message: 'No income entries found.')
          else
            ...income.map(
              (record) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _AccountsRecordCard(record: record),
              ),
            ),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'Expense entries'),
          const SizedBox(height: 8),
          if (expense.isEmpty)
            const _AccountsEmptyView(message: 'No expense entries found.')
          else
            ...expense.map(
              (record) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _AccountsRecordCard(record: record),
              ),
            ),
        ],
      ),
    );
  }
}

class _AccountsRecordCard extends StatelessWidget {
  const _AccountsRecordCard({required this.record});

  final SocietyAccountsRecord record;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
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
                    record.name,
                    style: const TextStyle(
                      color: AppColors.black,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  _formatMoney(record.grossMinor),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              '${record.entryDate} · ${record.accountGlNo} ${record.accountName}',
              style: const TextStyle(color: AppColors.grey, fontSize: 11),
            ),
            const SizedBox(height: 5),
            Text(
              [
                record.sourceLabel,
                record.bankAccountName,
                record.invoiceNumber,
              ]
                  .whereType<String>()
                  .where((text) => text.isNotEmpty)
                  .join(' · '),
              style: const TextStyle(color: AppColors.grey, fontSize: 11),
            ),
            if (record.description?.isNotEmpty == true) ...[
              const SizedBox(height: 5),
              Text(
                record.description!,
                style: const TextStyle(color: AppColors.grey, fontSize: 12),
              ),
            ],
            if (record.voided) ...[
              const SizedBox(height: 6),
              const _RecordStatus(status: 'VOIDED'),
            ],
          ],
        ),
      ),
    );
  }
}

class _TrialBalanceTab extends StatelessWidget {
  const _TrialBalanceTab({
    required this.rows,
    required this.onRefresh,
  });

  final List<SocietyTrialBalanceRow> rows;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final debit = rows.fold<int>(
      0,
      (total, row) => total + row.closingDebitMinor,
    );
    final credit = rows.fold<int>(
      0,
      (total, row) => total + row.closingCreditMinor,
    );
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _AccountsSummaryCard(
            title: 'Closing debit',
            amountMinor: debit,
            subTitle: 'Closing credit ${_formatMoney(credit)}',
          ),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'Trial balance'),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            const _AccountsEmptyView(message: 'No trial balance rows found.')
          else
            ...rows.map(
              (row) => Card(
                color: AppColors.surface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: AppColors.lightGrey),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${row.glNo} · ${row.accountName}',
                        style: const TextStyle(
                          color: AppColors.black,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        row.accountType,
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 11,
                        ),
                      ),
                      const Divider(height: 18),
                      _AmountPair(
                        label: 'Opening D / C',
                        debit: row.openingDebitMinor,
                        credit: row.openingCreditMinor,
                      ),
                      _AmountPair(
                        label: 'Period D / C',
                        debit: row.periodDebitMinor,
                        credit: row.periodCreditMinor,
                      ),
                      _AmountPair(
                        label: 'Closing D / C',
                        debit: row.closingDebitMinor,
                        credit: row.closingCreditMinor,
                        emphasize: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FinancialStatementsTab extends StatelessWidget {
  const _FinancialStatementsTab({
    required this.statements,
    required this.onRefresh,
  });

  final SocietyFinancialStatements statements;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _AccountsSummaryCard(
            title: 'Surplus / (deficit)',
            amountMinor: statements.surplusMinor,
            subTitle:
                'Income ${_formatMoney(statements.totalIncomeMinor)} · Expense ${_formatMoney(statements.totalExpenseMinor)}',
          ),
          const SizedBox(height: 18),
          _StatementSection(
            title: 'Assets',
            lines: statements.assets,
            totalMinor: statements.totalAssetsMinor,
          ),
          _StatementSection(
            title: 'Liabilities',
            lines: statements.liabilities,
            totalMinor: statements.totalLiabilitiesMinor,
          ),
          _StatementSection(
            title: 'Income',
            lines: statements.income,
            totalMinor: statements.totalIncomeMinor,
          ),
          _StatementSection(
            title: 'Expense',
            lines: statements.expense,
            totalMinor: statements.totalExpenseMinor,
          ),
        ],
      ),
    );
  }
}

class _StatementSection extends StatelessWidget {
  const _StatementSection({
    required this.title,
    required this.lines,
    required this.totalMinor,
  });

  final String title;
  final List<SocietyFinancialStatementLine> lines;
  final int totalMinor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.lightGrey),
        ),
        child: ExpansionTile(
          title: Text(
            title,
            style: const TextStyle(
              color: AppColors.black,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            _formatMoney(totalMinor),
            style: const TextStyle(color: AppColors.primary),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          children: lines.isEmpty
              ? [
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'No accounts in this section.',
                      style: TextStyle(color: AppColors.grey, fontSize: 12),
                    ),
                  ),
                ]
              : lines
                  .map(
                    (line) => _StatementLine(line: line),
                  )
                  .toList(growable: false),
        ),
      ),
    );
  }
}

class _StatementLine extends StatelessWidget {
  const _StatementLine({required this.line});

  final SocietyFinancialStatementLine line;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${line.glNo} · ${line.accountName}',
              style: const TextStyle(color: AppColors.black, fontSize: 12),
            ),
          ),
          Text(
            _formatMoney(line.amountMinor),
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _JournalEntriesTab extends StatelessWidget {
  const _JournalEntriesTab({
    required this.entries,
    required this.onRefresh,
  });

  final List<SocietyJournalEntry> entries;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionHeading(title: 'Journal entries'),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            const _AccountsEmptyView(message: 'No journal entries found.')
          else
            ...entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  color: AppColors.surface,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.lightGrey),
                  ),
                  child: ExpansionTile(
                    title: Text(
                      entry.journalNo,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    subtitle: Text(
                      '${entry.entryDate} · ${entry.source}'
                      '${entry.comment?.isNotEmpty == true ? ' · ${entry.comment}' : ''}',
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 11,
                      ),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    children: [
                      if (entry.voided)
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: _RecordStatus(status: 'VOIDED'),
                          ),
                        ),
                      ...entry.lines.map(
                        (line) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${line.accountGlNo} · ${line.accountName}'
                                  '${line.subLedger?.isNotEmpty == true ? ' · ${line.subLedger}' : ''}',
                                  style: const TextStyle(
                                    color: AppColors.black,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              Text(
                                line.debitMinor > 0
                                    ? 'D ${_formatMoney(line.debitMinor)}'
                                    : 'C ${_formatMoney(line.creditMinor)}',
                                style: const TextStyle(
                                  color: AppColors.grey,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LedgerQueryTab extends StatelessWidget {
  const _LedgerQueryTab({
    required this.rows,
    required this.onRefresh,
  });

  final List<SocietyLedgerQueryRow> rows;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionHeading(title: 'Ledger query'),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            const _AccountsEmptyView(message: 'No ledger entries found.')
          else
            ...rows.map(
              (row) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  color: AppColors.surface,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.lightGrey),
                  ),
                  child: ListTile(
                    title: Text(
                      '${row.glNo} · ${row.accountName}',
                      style: const TextStyle(
                        color: AppColors.black,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    subtitle: Text(
                      '${row.postedDate} · ${row.journalNo}'
                      '${row.comment?.isNotEmpty == true ? ' · ${row.comment}' : ''}'
                      '${row.subLedger?.isNotEmpty == true ? ' · ${row.subLedger}' : ''}',
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 11,
                      ),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'D ${_formatMoney(row.debitMinor)}',
                          style: const TextStyle(
                            color: AppColors.black,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          'C ${_formatMoney(row.creditMinor)}',
                          style: const TextStyle(
                            color: AppColors.grey,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                    isThreeLine: true,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AmountPair extends StatelessWidget {
  const _AmountPair({
    required this.label,
    required this.debit,
    required this.credit,
    this.emphasize = false,
  });

  final String label;
  final int debit;
  final int credit;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
      color: emphasize ? AppColors.primary : AppColors.grey,
      fontSize: 11,
      fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: textStyle)),
          Text(_formatMoney(debit), style: textStyle),
          const SizedBox(width: 12),
          Text(_formatMoney(credit), style: textStyle),
        ],
      ),
    );
  }
}

class _AccountsSummaryCard extends StatelessWidget {
  const _AccountsSummaryCard({
    required this.title,
    required this.amountMinor,
    required this.subTitle,
  });

  final String title;
  final int amountMinor;
  final String subTitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            _formatMoney(amountMinor),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subTitle,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _RecordStatus extends StatelessWidget {
  const _RecordStatus({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.redTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: const TextStyle(
          color: AppColors.error,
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
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _AccountsEmptyView extends StatelessWidget {
  const _AccountsEmptyView({required this.message});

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

class _AccountsErrorView extends StatelessWidget {
  const _AccountsErrorView({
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

String _prettyType(String value) =>
    '${value[0]}${value.substring(1).toLowerCase()} accounts';

String _dateText(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String _formatMoney(int amountMinor) =>
    '₹${(amountMinor / 100).toStringAsFixed(2)}';

String _errorMessage(Object error) {
  if (error is SocietyAdminApiException) return error.message;
  return 'Could not load Accounts information. Please try again.';
}
