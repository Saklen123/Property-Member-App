import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_bank_cash_repository.dart';

class SocietyAdminBankCashPage extends StatefulWidget {
  const SocietyAdminBankCashPage({super.key});

  @override
  State<SocietyAdminBankCashPage> createState() =>
      _SocietyAdminBankCashPageState();
}

class _SocietyAdminBankCashPageState extends State<SocietyAdminBankCashPage> {
  final _repository = SocietyAdminBankCashRepository();
  final Map<String, Future<List<SocietyBankTransaction>>> _transactionFutures =
      {};
  late DateTime _from;
  late DateTime _to;
  late Future<List<SocietyBankAccountBalance>> _balances;
  String? _selectedAccountId;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    final year = today.month >= 4 ? today.year : today.year - 1;
    _from = DateTime(year, 4, 1);
    _to = DateTime(today.year, today.month, today.day);
    _balances = _loadBalances();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  String get _fromText => _dateText(_from);
  String get _toText => _dateText(_to);

  Future<List<SocietyBankAccountBalance>> _loadBalances() =>
      _repository.loadBalances(from: _fromText, to: _toText);

  void _reload() {
    _transactionFutures.clear();
    setState(() => _balances = _loadBalances());
  }

  Future<void> _refresh() async {
    _transactionFutures.clear();
    final future = _loadBalances();
    setState(() => _balances = future);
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
    _transactionFutures.clear();
    setState(() {
      if (chooseStart) {
        _from = DateTime(selected.year, selected.month, selected.day);
      } else {
        _to = DateTime(selected.year, selected.month, selected.day);
      }
      _balances = _loadBalances();
    });
  }

  Future<List<SocietyBankTransaction>> _transactionsFor(String accountId) {
    final key = '$accountId|$_fromText|$_toText';
    return _transactionFutures.putIfAbsent(
      key,
      () => _repository.loadTransactions(
        accountId: accountId,
        from: _fromText,
        to: _toText,
      ),
    );
  }

  void _selectAccount(String accountId) {
    setState(() => _selectedAccountId = accountId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text(
          'Bank & Cash',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<List<SocietyBankAccountBalance>>(
        future: _balances,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _BankCashErrorView(
              message: _errorMessage(snapshot.error!),
              onRetry: _reload,
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final accounts = snapshot.data!;
          final selectedAccount = accounts.where(
            (account) => account.accountId == _selectedAccountId,
          );
          final account = selectedAccount.isNotEmpty
              ? selectedAccount.first
              : accounts.isNotEmpty
                  ? accounts.first
                  : null;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _BankCashDateFilter(
                  from: _fromText,
                  to: _toText,
                  onChooseFrom: () => _chooseDate(chooseStart: true),
                  onChooseTo: () => _chooseDate(chooseStart: false),
                ),
                const SizedBox(height: 14),
                _BankCashSummaryCard(accounts: accounts),
                const SizedBox(height: 18),
                const _BankSectionHeading(title: 'Accounts'),
                const SizedBox(height: 8),
                if (accounts.isEmpty)
                  const _BankCashEmptyView(
                    message: 'No bank or cash accounts were found.',
                  )
                else
                  ...accounts.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _BankAccountCard(
                        account: item,
                        selected: item.accountId == account?.accountId,
                        onTap: () => _selectAccount(item.accountId),
                      ),
                    ),
                  ),
                if (account != null) ...[
                  const SizedBox(height: 12),
                  _BankAccountDetailCard(account: account),
                  const SizedBox(height: 18),
                  const _BankSectionHeading(title: 'Transactions'),
                  const SizedBox(height: 8),
                  _buildTransactions(account.accountId),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTransactions(String accountId) {
    return FutureBuilder<List<SocietyBankTransaction>>(
      future: _transactionsFor(accountId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _BankCashErrorView(
            message: _errorMessage(snapshot.error!),
            onRetry: () {
              _transactionFutures.remove(
                '$accountId|$_fromText|$_toText',
              );
              setState(() {});
            },
          );
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data!.isEmpty) {
          return const _BankCashEmptyView(
            message: 'No transactions were found for this account and period.',
          );
        }
        return Column(
          children: snapshot.data!
              .map(
                (transaction) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _BankTransactionCard(transaction: transaction),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _BankCashDateFilter extends StatelessWidget {
  const _BankCashDateFilter({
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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

class _BankCashSummaryCard extends StatelessWidget {
  const _BankCashSummaryCard({required this.accounts});

  final List<SocietyBankAccountBalance> accounts;

  @override
  Widget build(BuildContext context) {
    final closing = accounts.fold<int>(
      0,
      (total, account) => total + account.closingBalanceMinor,
    );
    final inflow = accounts.fold<int>(
      0,
      (total, account) => total + account.periodInMinor,
    );
    final outflow = accounts.fold<int>(
      0,
      (total, account) => total + account.periodOutMinor,
    );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total balance',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            _formatMoney(closing),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SummaryMovement(
                  label: 'Money in',
                  amountMinor: inflow,
                  icon: Icons.south_west_rounded,
                ),
              ),
              Expanded(
                child: _SummaryMovement(
                  label: 'Money out',
                  amountMinor: outflow,
                  icon: Icons.north_east_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryMovement extends StatelessWidget {
  const _SummaryMovement({
    required this.label,
    required this.amountMinor,
    required this.icon,
  });

  final String label;
  final int amountMinor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.accentLight),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white70, fontSize: 10),
              ),
              Text(
                _formatMoney(amountMinor),
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BankAccountCard extends StatelessWidget {
  const _BankAccountCard({
    required this.account,
    required this.selected,
    required this.onTap,
  });

  final SocietyBankAccountBalance account;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.lightGrey,
          width: selected ? 1.4 : 1,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Icon(
          account.kind == 'BANK'
              ? Icons.account_balance_rounded
              : Icons.payments_outlined,
          color: AppColors.primary,
        ),
        title: Text(
          account.name,
          style: const TextStyle(
            color: AppColors.black,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          '${account.glNo} · ${account.kind}',
          style: const TextStyle(color: AppColors.grey, fontSize: 11),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _formatMoney(account.closingBalanceMinor),
              style: const TextStyle(
                color: AppColors.black,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            if (account.unreconciledMinor != 0)
              Text(
                '${_formatMoney(account.unreconciledMinor.abs())} uncleared',
                style: const TextStyle(
                  color: AppColors.iconAmber,
                  fontSize: 10,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BankAccountDetailCard extends StatelessWidget {
  const _BankAccountDetailCard({required this.account});

  final SocietyBankAccountBalance account;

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
            _AccountAmountLine(
              label: 'Opening balance',
              amountMinor: account.openingBalanceMinor,
              note: account.openingBalanceDate ?? 'Date not set',
            ),
            _AccountAmountLine(
              label: 'Money in for period',
              amountMinor: account.periodInMinor,
            ),
            _AccountAmountLine(
              label: 'Money out for period',
              amountMinor: account.periodOutMinor,
            ),
            _AccountAmountLine(
              label: 'Book balance',
              amountMinor: account.closingBalanceMinor,
              bold: true,
            ),
            _AccountAmountLine(
              label: 'Bank balance',
              amountMinor: account.bankBalanceMinor,
            ),
            _AccountAmountLine(
              label: 'Not yet cleared',
              amountMinor: account.unreconciledMinor,
              note: 'As of ${account.closingBalanceDate}',
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountAmountLine extends StatelessWidget {
  const _AccountAmountLine({
    required this.label,
    required this.amountMinor,
    this.note,
    this.bold = false,
  });

  final String label;
  final int amountMinor;
  final String? note;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
      color: bold ? AppColors.primary : AppColors.black,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      fontSize: 12,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: textStyle),
                if (note?.isNotEmpty == true)
                  Text(
                    note!,
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          ),
          Text(_formatMoney(amountMinor), style: textStyle),
        ],
      ),
    );
  }
}

class _BankTransactionCard extends StatelessWidget {
  const _BankTransactionCard({required this.transaction});

  final SocietyBankTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final isMoneyIn = transaction.debitMinor > 0;
    final amount = isMoneyIn ? transaction.debitMinor : transaction.creditMinor;
    final detail = [
      transaction.comment,
      transaction.subLedger,
    ].whereType<String>().where((text) => text.isNotEmpty).join(' · ');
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
                    transaction.journalNo,
                    style: const TextStyle(
                      color: AppColors.black,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                Text(
                  '${isMoneyIn ? '+' : '-'}${_formatMoney(amount)}',
                  style: TextStyle(
                    color: isMoneyIn ? AppColors.success : AppColors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              transaction.postedDate,
              style: const TextStyle(color: AppColors.grey, fontSize: 11),
            ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                detail,
                style: const TextStyle(color: AppColors.grey, fontSize: 12),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Balance ${_formatMoney(transaction.runningBalanceMinor)}',
                    style: const TextStyle(
                      color: AppColors.black,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _ClearedStatus(transaction: transaction),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ClearedStatus extends StatelessWidget {
  const _ClearedStatus({required this.transaction});

  final SocietyBankTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final label = transaction.reconciled
        ? 'Cleared${transaction.clearedDate == null ? '' : ' · ${transaction.clearedDate}'}'
        : 'Uncleared';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color:
            transaction.reconciled ? AppColors.greenTint : AppColors.amberTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color:
              transaction.reconciled ? AppColors.success : AppColors.iconAmber,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _BankSectionHeading extends StatelessWidget {
  const _BankSectionHeading({required this.title});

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

class _BankCashEmptyView extends StatelessWidget {
  const _BankCashEmptyView({required this.message});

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

class _BankCashErrorView extends StatelessWidget {
  const _BankCashErrorView({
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

String _dateText(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String _formatMoney(int amountMinor) =>
    '₹${(amountMinor / 100).toStringAsFixed(2)}';

String _errorMessage(Object error) {
  if (error is SocietyAdminApiException) return error.message;
  return 'Could not load bank and cash information. Please try again.';
}
