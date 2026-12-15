import '../../data/society_admin_api.dart';

class SocietyIncomeDue {
  const SocietyIncomeDue({
    required this.unitId,
    required this.unitLabel,
    required this.unitNumber,
    required this.unitCategory,
    required this.blockName,
    required this.billToName,
    required this.email,
    required this.mobile,
    required this.dueMinor,
    required this.followUpStatus,
    required this.nextFollowUpDate,
  });

  final String unitId;
  final String unitLabel;
  final String unitNumber;
  final String? unitCategory;
  final String? blockName;
  final String? billToName;
  final String? email;
  final String? mobile;
  final int dueMinor;
  final String followUpStatus;
  final String? nextFollowUpDate;

  factory SocietyIncomeDue.fromJson(Object? value) {
    final json = _requireObject(value, 'income due');
    return SocietyIncomeDue(
      unitId: _requiredString(json, 'unitId', 'income due'),
      unitLabel: _requiredString(json, 'unitLabel', 'income due'),
      unitNumber: _requiredString(json, 'unitNumber', 'income due'),
      unitCategory: _optionalString(json, 'unitCategory', 'income due'),
      blockName: _optionalString(json, 'blockName', 'income due'),
      billToName: _optionalString(json, 'billToName', 'income due'),
      email: _optionalString(json, 'email', 'income due'),
      mobile: _optionalString(json, 'mobile', 'income due'),
      dueMinor: _requiredInt(json, 'dueMinor', 'income due'),
      followUpStatus: _requiredString(json, 'followUpStatus', 'income due'),
      nextFollowUpDate: _optionalString(json, 'nextFollowUpDate', 'income due'),
    );
  }
}

class SocietyIncomeReceipt {
  const SocietyIncomeReceipt({
    required this.id,
    required this.party,
    required this.unitLabel,
    required this.nonMemberVendorName,
    required this.receiptNo,
    required this.postedDate,
    required this.amountMinor,
    required this.instrumentType,
    required this.instrumentNo,
    required this.identified,
    required this.voided,
    required this.appliedTo,
    required this.forHeads,
  });

  final String id;
  final String party;
  final String? unitLabel;
  final String? nonMemberVendorName;
  final String receiptNo;
  final String postedDate;
  final int amountMinor;
  final String instrumentType;
  final String? instrumentNo;
  final bool identified;
  final bool voided;
  final List<SocietyIncomeAppliedInvoice> appliedTo;
  final List<String> forHeads;

  factory SocietyIncomeReceipt.fromJson(Object? value) {
    final json = _requireObject(value, 'income receipt');
    final rawAppliedTo = json['appliedTo'];
    final rawForHeads = json['forHeads'];
    if (rawAppliedTo is! List || rawForHeads is! List) {
      throw const FormatException(
        'Income receipt is missing allocation details.',
      );
    }
    return SocietyIncomeReceipt(
      id: _requiredString(json, 'id', 'income receipt'),
      party: _requiredString(json, 'party', 'income receipt'),
      unitLabel: _optionalString(json, 'unitLabel', 'income receipt'),
      nonMemberVendorName:
          _optionalString(json, 'nonMemberVendorName', 'income receipt'),
      receiptNo: _requiredString(json, 'receiptNo', 'income receipt'),
      postedDate: _requiredString(json, 'postedDate', 'income receipt'),
      amountMinor: _requiredInt(json, 'amountMinor', 'income receipt'),
      instrumentType: _requiredString(json, 'instrumentType', 'income receipt'),
      instrumentNo: _optionalString(json, 'instrumentNo', 'income receipt'),
      identified: _requiredBool(json, 'identified', 'income receipt'),
      voided: _requiredBool(json, 'voided', 'income receipt'),
      appliedTo: rawAppliedTo
          .map(SocietyIncomeAppliedInvoice.fromJson)
          .toList(growable: false),
      forHeads: rawForHeads
          .map((value) {
            if (value is String) return value;
            throw const FormatException(
              'Invalid income receipt head; expected a string.',
            );
          })
          .cast<String>()
          .toList(growable: false),
    );
  }
}

class SocietyIncomeAppliedInvoice {
  const SocietyIncomeAppliedInvoice({
    required this.invoiceNo,
    required this.amountMinor,
  });

  final String invoiceNo;
  final int amountMinor;

  factory SocietyIncomeAppliedInvoice.fromJson(Object? value) {
    final json = _requireObject(value, 'receipt allocation');
    return SocietyIncomeAppliedInvoice(
      invoiceNo: _requiredString(json, 'invoiceNo', 'receipt allocation'),
      amountMinor: _requiredInt(json, 'amountMinor', 'receipt allocation'),
    );
  }
}

class SocietyIncomeLedgerRow {
  const SocietyIncomeLedgerRow({
    required this.date,
    required this.type,
    required this.reference,
    required this.accountName,
    required this.debitMinor,
    required this.creditMinor,
    required this.closingBalanceMinor,
    required this.outstandingMinor,
    required this.voided,
    required this.voidReason,
  });

  final String date;
  final String type;
  final String reference;
  final String accountName;
  final int debitMinor;
  final int creditMinor;
  final int closingBalanceMinor;
  final int outstandingMinor;
  final bool voided;
  final String? voidReason;

  factory SocietyIncomeLedgerRow.fromJson(Object? value) {
    final json = _requireObject(value, 'income statement row');
    return SocietyIncomeLedgerRow(
      date: _requiredString(json, 'date', 'income statement row'),
      type: _requiredString(json, 'type', 'income statement row'),
      reference: _requiredString(json, 'refNo', 'income statement row'),
      accountName: _requiredString(json, 'accountName', 'income statement row'),
      debitMinor: _requiredInt(json, 'debitMinor', 'income statement row'),
      creditMinor: _requiredInt(json, 'creditMinor', 'income statement row'),
      closingBalanceMinor:
          _requiredInt(json, 'closingBalanceMinor', 'income statement row'),
      outstandingMinor:
          _requiredInt(json, 'outstandingMinor', 'income statement row'),
      voided: _requiredBool(json, 'voided', 'income statement row'),
      voidReason: _optionalString(json, 'voidReason', 'income statement row'),
    );
  }
}

class SocietyIncomeStatement {
  const SocietyIncomeStatement({
    required this.currentDueMinor,
    required this.currentAdvanceMinor,
    required this.netBalanceMinor,
    required this.refundableDepositMinor,
    required this.ledger,
  });

  final int currentDueMinor;
  final int currentAdvanceMinor;
  final int netBalanceMinor;
  final int refundableDepositMinor;
  final List<SocietyIncomeLedgerRow> ledger;

  factory SocietyIncomeStatement.fromJson(Object? value) {
    final json = _requireObject(value, 'income statement');
    final rawLedger = json['ledger'];
    if (rawLedger is! List) {
      throw const FormatException('Income statement is missing its ledger.');
    }
    return SocietyIncomeStatement(
      currentDueMinor:
          _requiredInt(json, 'currentDueMinor', 'income statement'),
      currentAdvanceMinor:
          _requiredInt(json, 'currentAdvanceMinor', 'income statement'),
      netBalanceMinor:
          _requiredInt(json, 'netBalanceMinor', 'income statement'),
      refundableDepositMinor:
          _requiredInt(json, 'refundableDepositMinor', 'income statement'),
      ledger: rawLedger
          .map(SocietyIncomeLedgerRow.fromJson)
          .toList(growable: false),
    );
  }
}

class SocietyAdminIncomeRepository {
  SocietyAdminIncomeRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<List<SocietyIncomeDue>> loadMemberDues() =>
      _loadList('income-tracker/follow-up/dues', SocietyIncomeDue.fromJson);

  Future<List<SocietyIncomeReceipt>> loadReceipts() {
    final now = DateTime.now();
    final financialYearStart = now.month >= 4 ? now.year : now.year - 1;
    final from = '$financialYearStart-04-01';
    final to = '${financialYearStart + 1}-03-31';
    return _loadList(
      'income-tracker/receipts?from=$from&to=$to',
      SocietyIncomeReceipt.fromJson,
    );
  }

  Future<SocietyIncomeStatement> loadUnitStatement(String unitId) =>
      _loadStatement('income-tracker/units/$unitId/statement');

  Future<SocietyIncomeStatement> _loadStatement(String path) async {
    try {
      return SocietyIncomeStatement.fromJson(await _api.get(path));
    } on FormatException catch (error) {
      throw SocietyAdminApiException(
        'Invalid $path response: ${error.message}',
      );
    }
  }

  Future<List<T>> _loadList<T>(
    String path,
    T Function(Object?) parseItem,
  ) async {
    final decoded = await _api.get(path);
    if (decoded is! List) {
      throw SocietyAdminApiException('The server returned invalid $path data.');
    }
    final result = <T>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        result.add(parseItem(decoded[index]));
      } on FormatException catch (error) {
        throw SocietyAdminApiException(
          'Invalid $path response at item ${index + 1}: ${error.message}',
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
      'Invalid "$key" in $context; expected a string or null.');
}

int _requiredInt(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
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
