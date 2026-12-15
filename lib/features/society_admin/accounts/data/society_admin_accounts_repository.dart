import '../../data/society_admin_api.dart';

class SocietyChartAccount {
  const SocietyChartAccount({
    required this.id,
    required this.accountType,
    required this.glNo,
    required this.name,
    required this.isSystem,
    required this.deactivated,
    required this.openingBalanceMinor,
  });

  final String id;
  final String accountType;
  final String glNo;
  final String name;
  final bool isSystem;
  final bool deactivated;
  final int openingBalanceMinor;

  factory SocietyChartAccount.fromJson(Object? value) {
    final json = _requireObject(value, 'chart account');
    return SocietyChartAccount(
      id: _requiredString(json, 'id', 'chart account'),
      accountType: _requiredString(json, 'accountType', 'chart account'),
      glNo: _requiredString(json, 'glNo', 'chart account'),
      name: _requiredString(json, 'name', 'chart account'),
      isSystem: _requiredBool(json, 'isSystem', 'chart account'),
      deactivated: _requiredBool(json, 'deactivated', 'chart account'),
      openingBalanceMinor:
          _requiredInt(json, 'openingBalanceMinor', 'chart account'),
    );
  }
}

class SocietyAccountsRecord {
  const SocietyAccountsRecord({
    required this.id,
    required this.name,
    required this.entryDate,
    required this.accountGlNo,
    required this.accountName,
    required this.netMinor,
    required this.gstMinor,
    required this.grossMinor,
    required this.gstHeadName,
    required this.bankAccountName,
    required this.invoiceNumber,
    required this.description,
    required this.voided,
    required this.sourceLabel,
  });

  final String id;
  final String name;
  final String entryDate;
  final String accountGlNo;
  final String accountName;
  final int netMinor;
  final int gstMinor;
  final int grossMinor;
  final String? gstHeadName;
  final String? bankAccountName;
  final String? invoiceNumber;
  final String? description;
  final bool voided;
  final String sourceLabel;

  factory SocietyAccountsRecord.fromJson(Object? value) {
    final json = _requireObject(value, 'accounts record');
    return SocietyAccountsRecord(
      id: _requiredString(json, 'id', 'accounts record'),
      name: _requiredString(json, 'name', 'accounts record'),
      entryDate: _requiredString(json, 'entryDate', 'accounts record'),
      accountGlNo: _requiredString(json, 'accountGlNo', 'accounts record'),
      accountName: _requiredString(json, 'accountName', 'accounts record'),
      netMinor: _requiredInt(json, 'netMinor', 'accounts record'),
      gstMinor: _requiredInt(json, 'gstMinor', 'accounts record'),
      grossMinor: _requiredInt(json, 'grossMinor', 'accounts record'),
      gstHeadName: _optionalString(json, 'gstHeadName', 'accounts record'),
      bankAccountName:
          _optionalString(json, 'bankAccountName', 'accounts record'),
      invoiceNumber: _optionalString(json, 'invoiceNumber', 'accounts record'),
      description: _optionalString(json, 'description', 'accounts record'),
      voided: _requiredBool(json, 'voided', 'accounts record'),
      sourceLabel: _requiredString(json, 'sourceLabel', 'accounts record'),
    );
  }
}

class SocietyTrialBalanceRow {
  const SocietyTrialBalanceRow({
    required this.accountId,
    required this.glNo,
    required this.accountName,
    required this.accountType,
    required this.openingDebitMinor,
    required this.openingCreditMinor,
    required this.periodDebitMinor,
    required this.periodCreditMinor,
    required this.closingDebitMinor,
    required this.closingCreditMinor,
  });

  final String accountId;
  final String glNo;
  final String accountName;
  final String accountType;
  final int openingDebitMinor;
  final int openingCreditMinor;
  final int periodDebitMinor;
  final int periodCreditMinor;
  final int closingDebitMinor;
  final int closingCreditMinor;

  factory SocietyTrialBalanceRow.fromJson(Object? value) {
    final json = _requireObject(value, 'trial balance row');
    return SocietyTrialBalanceRow(
      accountId: _requiredString(json, 'accountId', 'trial balance row'),
      glNo: _requiredString(json, 'glNo', 'trial balance row'),
      accountName: _requiredString(json, 'accountName', 'trial balance row'),
      accountType: _requiredString(json, 'accountType', 'trial balance row'),
      openingDebitMinor:
          _requiredInt(json, 'openingDebitMinor', 'trial balance row'),
      openingCreditMinor:
          _requiredInt(json, 'openingCreditMinor', 'trial balance row'),
      periodDebitMinor:
          _requiredInt(json, 'periodDebitMinor', 'trial balance row'),
      periodCreditMinor:
          _requiredInt(json, 'periodCreditMinor', 'trial balance row'),
      closingDebitMinor:
          _requiredInt(json, 'closingDebitMinor', 'trial balance row'),
      closingCreditMinor:
          _requiredInt(json, 'closingCreditMinor', 'trial balance row'),
    );
  }
}

class SocietyFinancialStatementLine {
  const SocietyFinancialStatementLine({
    required this.accountId,
    required this.glNo,
    required this.accountName,
    required this.amountMinor,
  });

  final String accountId;
  final String glNo;
  final String accountName;
  final int amountMinor;

  factory SocietyFinancialStatementLine.fromJson(Object? value) {
    final json = _requireObject(value, 'financial statement line');
    return SocietyFinancialStatementLine(
      accountId: _requiredString(json, 'accountId', 'financial statement line'),
      glNo: _requiredString(json, 'glNo', 'financial statement line'),
      accountName:
          _requiredString(json, 'accountName', 'financial statement line'),
      amountMinor:
          _requiredInt(json, 'amountMinor', 'financial statement line'),
    );
  }
}

class SocietyFinancialStatements {
  const SocietyFinancialStatements({
    required this.assets,
    required this.liabilities,
    required this.totalAssetsMinor,
    required this.totalLiabilitiesMinor,
    required this.income,
    required this.expense,
    required this.totalIncomeMinor,
    required this.totalExpenseMinor,
    required this.surplusMinor,
  });

  final List<SocietyFinancialStatementLine> assets;
  final List<SocietyFinancialStatementLine> liabilities;
  final int totalAssetsMinor;
  final int totalLiabilitiesMinor;
  final List<SocietyFinancialStatementLine> income;
  final List<SocietyFinancialStatementLine> expense;
  final int totalIncomeMinor;
  final int totalExpenseMinor;
  final int surplusMinor;

  factory SocietyFinancialStatements.fromJson(Object? value) {
    final json = _requireObject(value, 'financial statements');
    final balanceSheet = _requireObject(
      json['balanceSheet'],
      'balance sheet',
    );
    final incomeExpense = _requireObject(
      json['incomeExpense'],
      'income and expense statement',
    );
    return SocietyFinancialStatements(
      assets: _requiredList(
        balanceSheet,
        'assets',
        'balance sheet',
        SocietyFinancialStatementLine.fromJson,
      ),
      liabilities: _requiredList(
        balanceSheet,
        'liabilities',
        'balance sheet',
        SocietyFinancialStatementLine.fromJson,
      ),
      totalAssetsMinor:
          _requiredInt(balanceSheet, 'totalAssetsMinor', 'balance sheet'),
      totalLiabilitiesMinor: _requiredInt(
        balanceSheet,
        'totalLiabilitiesMinor',
        'balance sheet',
      ),
      income: _requiredList(
        incomeExpense,
        'income',
        'income and expense statement',
        SocietyFinancialStatementLine.fromJson,
      ),
      expense: _requiredList(
        incomeExpense,
        'expense',
        'income and expense statement',
        SocietyFinancialStatementLine.fromJson,
      ),
      totalIncomeMinor: _requiredInt(
        incomeExpense,
        'totalIncomeMinor',
        'income and expense statement',
      ),
      totalExpenseMinor: _requiredInt(
        incomeExpense,
        'totalExpenseMinor',
        'income and expense statement',
      ),
      surplusMinor: _requiredInt(
        incomeExpense,
        'surplusMinor',
        'income and expense statement',
      ),
    );
  }
}

class SocietyJournalEntryLine {
  const SocietyJournalEntryLine({
    required this.accountGlNo,
    required this.accountName,
    required this.subLedger,
    required this.debitMinor,
    required this.creditMinor,
  });

  final String accountGlNo;
  final String accountName;
  final String? subLedger;
  final int debitMinor;
  final int creditMinor;

  factory SocietyJournalEntryLine.fromJson(Object? value) {
    final json = _requireObject(value, 'journal entry line');
    return SocietyJournalEntryLine(
      accountGlNo: _requiredString(json, 'accountGlNo', 'journal entry line'),
      accountName: _requiredString(json, 'accountName', 'journal entry line'),
      subLedger: _optionalString(json, 'subLedger', 'journal entry line'),
      debitMinor: _requiredInt(json, 'debitMinor', 'journal entry line'),
      creditMinor: _requiredInt(json, 'creditMinor', 'journal entry line'),
    );
  }
}

class SocietyJournalEntry {
  const SocietyJournalEntry({
    required this.id,
    required this.journalNo,
    required this.entryDate,
    required this.comment,
    required this.source,
    required this.postedByName,
    required this.voided,
    required this.lines,
  });

  final String id;
  final String journalNo;
  final String entryDate;
  final String? comment;
  final String source;
  final String? postedByName;
  final bool voided;
  final List<SocietyJournalEntryLine> lines;

  factory SocietyJournalEntry.fromJson(Object? value) {
    final json = _requireObject(value, 'journal entry');
    return SocietyJournalEntry(
      id: _requiredString(json, 'id', 'journal entry'),
      journalNo: _requiredString(json, 'journalNo', 'journal entry'),
      entryDate: _requiredString(json, 'entryDate', 'journal entry'),
      comment: _optionalString(json, 'comment', 'journal entry'),
      source: _requiredString(json, 'source', 'journal entry'),
      postedByName: _optionalString(json, 'postedByName', 'journal entry'),
      voided: _requiredBool(json, 'voided', 'journal entry'),
      lines: _requiredList(
        json,
        'lines',
        'journal entry',
        SocietyJournalEntryLine.fromJson,
      ),
    );
  }
}

class SocietyLedgerQueryRow {
  const SocietyLedgerQueryRow({
    required this.journalNo,
    required this.glNo,
    required this.accountName,
    required this.subLedger,
    required this.postedDate,
    required this.postedByName,
    required this.comment,
    required this.debitMinor,
    required this.creditMinor,
  });

  final String journalNo;
  final String glNo;
  final String accountName;
  final String? subLedger;
  final String postedDate;
  final String postedByName;
  final String? comment;
  final int debitMinor;
  final int creditMinor;

  factory SocietyLedgerQueryRow.fromJson(Object? value) {
    final json = _requireObject(value, 'ledger query row');
    return SocietyLedgerQueryRow(
      journalNo: _requiredString(json, 'journalNo', 'ledger query row'),
      glNo: _requiredString(json, 'glNo', 'ledger query row'),
      accountName: _requiredString(json, 'accountName', 'ledger query row'),
      subLedger: _optionalString(json, 'subLedger', 'ledger query row'),
      postedDate: _requiredString(json, 'postedDate', 'ledger query row'),
      postedByName: _requiredString(json, 'postedByName', 'ledger query row'),
      comment: _optionalString(json, 'comment', 'ledger query row'),
      debitMinor: _requiredInt(json, 'debitMinor', 'ledger query row'),
      creditMinor: _requiredInt(json, 'creditMinor', 'ledger query row'),
    );
  }
}

class SocietyAccountsOverview {
  const SocietyAccountsOverview({
    required this.chartAccounts,
    required this.incomeRecords,
    required this.expenseRecords,
    required this.trialBalance,
    required this.financialStatements,
    required this.journalEntries,
    required this.ledgerRows,
  });

  final List<SocietyChartAccount> chartAccounts;
  final List<SocietyAccountsRecord> incomeRecords;
  final List<SocietyAccountsRecord> expenseRecords;
  final List<SocietyTrialBalanceRow> trialBalance;
  final SocietyFinancialStatements financialStatements;
  final List<SocietyJournalEntry> journalEntries;
  final List<SocietyLedgerQueryRow> ledgerRows;
}

class SocietyAdminAccountsRepository {
  SocietyAdminAccountsRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<SocietyAccountsOverview> loadOverview({
    required String from,
    required String to,
  }) async {
    late final List<SocietyChartAccount> chartAccounts;
    late final List<SocietyAccountsRecord> incomeRecords;
    late final List<SocietyAccountsRecord> expenseRecords;
    late final List<SocietyTrialBalanceRow> trialBalance;
    late final SocietyFinancialStatements financialStatements;
    late final List<SocietyJournalEntry> journalEntries;
    late final List<SocietyLedgerQueryRow> ledgerRows;

    await Future.wait<void>([
      _loadList('general-ledger/accounts', SocietyChartAccount.fromJson)
          .then<void>((value) => chartAccounts = value),
      _loadList(
        'accounts/income?from=${_queryDate(from)}&to=${_queryDate(to)}',
        SocietyAccountsRecord.fromJson,
      ).then<void>((value) => incomeRecords = value),
      _loadList(
        'accounts/expense?from=${_queryDate(from)}&to=${_queryDate(to)}',
        SocietyAccountsRecord.fromJson,
      ).then<void>((value) => expenseRecords = value),
      _loadList(
        'general-ledger/trial-balance?from=${_queryDate(from)}'
        '&to=${_queryDate(to)}',
        SocietyTrialBalanceRow.fromJson,
      ).then<void>((value) => trialBalance = value),
      _loadObject(
        'general-ledger/financial-statements?from=${_queryDate(from)}'
        '&to=${_queryDate(to)}',
        SocietyFinancialStatements.fromJson,
      ).then<void>((value) => financialStatements = value),
      _loadList(
        'general-ledger/journal-entries?from=${_queryDate(from)}'
        '&to=${_queryDate(to)}',
        SocietyJournalEntry.fromJson,
      ).then<void>((value) => journalEntries = value),
      _loadList(
        'general-ledger/query?from=${_queryDate(from)}&to=${_queryDate(to)}',
        SocietyLedgerQueryRow.fromJson,
      ).then<void>((value) => ledgerRows = value),
    ]);

    return SocietyAccountsOverview(
      chartAccounts: chartAccounts,
      incomeRecords: incomeRecords,
      expenseRecords: expenseRecords,
      trialBalance: trialBalance,
      financialStatements: financialStatements,
      journalEntries: journalEntries,
      ledgerRows: ledgerRows,
    );
  }

  Future<List<T>> _loadList<T>(
    String path,
    T Function(Object?) parseItem,
  ) async {
    final decoded = await _api.get(path);
    if (decoded is! List) {
      throw const SocietyAdminApiException(
        'The server returned invalid Accounts data.',
      );
    }
    final result = <T>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        result.add(parseItem(decoded[index]));
      } on FormatException catch (error) {
        throw SocietyAdminApiException(
          'Invalid Accounts response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return List.unmodifiable(result);
  }

  Future<T> _loadObject<T>(
    String path,
    T Function(Object?) parse,
  ) async {
    try {
      return parse(await _api.get(path));
    } on FormatException catch (error) {
      throw SocietyAdminApiException(
        'Invalid Accounts response: ${error.message}',
      );
    }
  }
}

String _queryDate(String value) => Uri.encodeQueryComponent(value);

Map<String, dynamic> _requireObject(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

String _requiredString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Invalid "$key" in $context; expected a string.');
}

String? _optionalString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException(
    'Invalid "$key" in $context; expected a string or null.',
  );
}

int _requiredInt(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is int) return value;
  if (value is num && value.isFinite && value == value.truncateToDouble()) {
    return value.toInt();
  }
  if (value is String) {
    final parsed = int.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw FormatException('Invalid "$key" in $context; expected an integer.');
}

bool _requiredBool(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Invalid "$key" in $context; expected a boolean.');
}

List<T> _requiredList<T>(
  Map<String, dynamic> json,
  String key,
  String context,
  T Function(Object?) parseItem,
) {
  final value = json[key];
  if (value is! List) {
    throw FormatException('Invalid "$key" in $context; expected a list.');
  }
  try {
    return value.map(parseItem).toList(growable: false);
  } on FormatException catch (error) {
    throw FormatException('Invalid "$key" in $context: ${error.message}');
  }
}
