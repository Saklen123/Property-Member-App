import '../../data/society_admin_api.dart';

class SocietyBankAccountBalance {
  const SocietyBankAccountBalance({
    required this.accountId,
    required this.glNo,
    required this.name,
    required this.kind,
    required this.openingBalanceMinor,
    required this.openingBalanceDate,
    required this.periodInMinor,
    required this.periodOutMinor,
    required this.closingBalanceMinor,
    required this.closingBalanceDate,
    required this.bankBalanceMinor,
    required this.unreconciledMinor,
  });

  final String accountId;
  final String glNo;
  final String name;
  final String kind;
  final int openingBalanceMinor;
  final String? openingBalanceDate;
  final int periodInMinor;
  final int periodOutMinor;
  final int closingBalanceMinor;
  final String closingBalanceDate;
  final int bankBalanceMinor;
  final int unreconciledMinor;

  factory SocietyBankAccountBalance.fromJson(Object? value) {
    final json = _requireObject(value, 'bank account balance');
    return SocietyBankAccountBalance(
      accountId: _requiredString(json, 'accountId', 'bank account balance'),
      glNo: _requiredString(json, 'glNo', 'bank account balance'),
      name: _requiredString(json, 'name', 'bank account balance'),
      kind: _requiredString(json, 'kind', 'bank account balance'),
      openingBalanceMinor:
          _requiredInt(json, 'openingBalanceMinor', 'bank account balance'),
      openingBalanceDate:
          _optionalString(json, 'openingBalanceDate', 'bank account balance'),
      periodInMinor:
          _requiredInt(json, 'periodInMinor', 'bank account balance'),
      periodOutMinor:
          _requiredInt(json, 'periodOutMinor', 'bank account balance'),
      closingBalanceMinor:
          _requiredInt(json, 'closingBalanceMinor', 'bank account balance'),
      closingBalanceDate:
          _requiredString(json, 'closingBalanceDate', 'bank account balance'),
      bankBalanceMinor:
          _requiredInt(json, 'bankBalanceMinor', 'bank account balance'),
      unreconciledMinor:
          _requiredInt(json, 'unreconciledMinor', 'bank account balance'),
    );
  }
}

class SocietyBankTransaction {
  const SocietyBankTransaction({
    required this.lineId,
    required this.journalNo,
    required this.postedDate,
    required this.comment,
    required this.subLedger,
    required this.debitMinor,
    required this.creditMinor,
    required this.runningBalanceMinor,
    required this.reconciled,
    required this.clearedDate,
  });

  final String lineId;
  final String journalNo;
  final String postedDate;
  final String? comment;
  final String? subLedger;
  final int debitMinor;
  final int creditMinor;
  final int runningBalanceMinor;
  final bool reconciled;
  final String? clearedDate;

  factory SocietyBankTransaction.fromJson(Object? value) {
    final json = _requireObject(value, 'bank transaction');
    return SocietyBankTransaction(
      lineId: _requiredString(json, 'lineId', 'bank transaction'),
      journalNo: _requiredString(json, 'journalNo', 'bank transaction'),
      postedDate: _requiredString(json, 'postedDate', 'bank transaction'),
      comment: _optionalString(json, 'comment', 'bank transaction'),
      subLedger: _optionalString(json, 'subLedger', 'bank transaction'),
      debitMinor: _requiredInt(json, 'debitMinor', 'bank transaction'),
      creditMinor: _requiredInt(json, 'creditMinor', 'bank transaction'),
      runningBalanceMinor:
          _requiredInt(json, 'runningBalanceMinor', 'bank transaction'),
      reconciled: _requiredBool(json, 'reconciled', 'bank transaction'),
      clearedDate: _optionalString(json, 'clearedDate', 'bank transaction'),
    );
  }
}

class SocietyAdminBankCashRepository {
  SocietyAdminBankCashRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<List<SocietyBankAccountBalance>> loadBalances({
    required String from,
    required String to,
  }) =>
      _loadList(
        'bank-cash/balances?from=${Uri.encodeQueryComponent(from)}'
        '&to=${Uri.encodeQueryComponent(to)}',
        SocietyBankAccountBalance.fromJson,
      );

  Future<List<SocietyBankTransaction>> loadTransactions({
    required String accountId,
    required String from,
    required String to,
  }) =>
      _loadList(
        'bank-cash/accounts/${Uri.encodeComponent(accountId)}/transactions'
        '?from=${Uri.encodeQueryComponent(from)}'
        '&to=${Uri.encodeQueryComponent(to)}',
        SocietyBankTransaction.fromJson,
      );

  Future<List<T>> _loadList<T>(
    String path,
    T Function(Object?) parseItem,
  ) async {
    final decoded = await _api.get(path);
    if (decoded is! List) {
      throw const SocietyAdminApiException(
        'The server returned invalid bank and cash data.',
      );
    }
    final result = <T>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        result.add(parseItem(decoded[index]));
      } on FormatException catch (error) {
        throw SocietyAdminApiException(
          'Invalid bank and cash response at item ${index + 1}: '
          '${error.message}',
        );
      }
    }
    return List.unmodifiable(result);
  }
}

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
  if (value is num) return value.toInt();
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
