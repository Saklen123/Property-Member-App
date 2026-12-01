class ResidentAccountInvoiceLine {
  const ResidentAccountInvoiceLine({
    required this.accountName,
    required this.comment,
    required this.amountMinor,
    required this.gstHeadName,
    required this.gstAmountMinor,
  });

  final String accountName;
  final String? comment;
  final int amountMinor;
  final String? gstHeadName;
  final int gstAmountMinor;

  factory ResidentAccountInvoiceLine.fromJson(Object? value) {
    final json = _requireObject(value, 'invoice line');
    return ResidentAccountInvoiceLine(
      accountName: _requireString(json, 'accountName', 'invoice line'),
      comment: _optionalString(json, 'comment', 'invoice line'),
      amountMinor: _requireInt(json, 'amountMinor', 'invoice line'),
      gstHeadName: _optionalString(json, 'gstHeadName', 'invoice line'),
      gstAmountMinor: _requireInt(json, 'gstAmountMinor', 'invoice line'),
    );
  }
}

class ResidentAccountInvoice {
  const ResidentAccountInvoice({
    required this.id,
    required this.invoiceNo,
    required this.financialYear,
    required this.party,
    required this.unitLabel,
    required this.invoiceDate,
    required this.dueDate,
    required this.source,
    required this.totalMinor,
    required this.gstTotalMinor,
    required this.outstandingMinor,
    required this.paymentStatus,
    required this.voided,
    required this.voidReason,
    required this.lines,
  });

  final String id;
  final String invoiceNo;
  final String financialYear;
  final String party;
  final String? unitLabel;
  final String invoiceDate;
  final String? dueDate;
  final String source;
  final int totalMinor;
  final int gstTotalMinor;
  final int outstandingMinor;
  final String paymentStatus;
  final bool voided;
  final String? voidReason;
  final List<ResidentAccountInvoiceLine> lines;

  int get subtotalMinor => totalMinor - gstTotalMinor;
  int get paidMinor => totalMinor - outstandingMinor;

  factory ResidentAccountInvoice.fromJson(Object? value) {
    final json = _requireObject(value, 'invoice');
    final rawLines = json['lines'];
    if (rawLines is! List) {
      throw const FormatException('Invalid "lines" in invoice.');
    }
    return ResidentAccountInvoice(
      id: _requireString(json, 'id', 'invoice'),
      invoiceNo: _requireString(json, 'invoiceNo', 'invoice'),
      financialYear: _requireString(json, 'financialYear', 'invoice'),
      party: _requireString(json, 'party', 'invoice'),
      unitLabel: _optionalString(json, 'unitLabel', 'invoice'),
      invoiceDate: _requireString(json, 'invoiceDate', 'invoice'),
      dueDate: _optionalString(json, 'dueDate', 'invoice'),
      source: _requireString(json, 'source', 'invoice'),
      totalMinor: _requireInt(json, 'totalMinor', 'invoice'),
      gstTotalMinor: _requireInt(json, 'gstTotalMinor', 'invoice'),
      outstandingMinor: _requireInt(json, 'outstandingMinor', 'invoice'),
      paymentStatus: _requireString(json, 'paymentStatus', 'invoice'),
      voided: _requireBool(json, 'voided', 'invoice'),
      voidReason: _optionalString(json, 'voidReason', 'invoice'),
      lines: rawLines
          .map(ResidentAccountInvoiceLine.fromJson)
          .toList(growable: false),
    );
  }
}

class ResidentAccountReceiptAllocation {
  const ResidentAccountReceiptAllocation({
    required this.invoiceNo,
    required this.amountMinor,
  });

  final String invoiceNo;
  final int amountMinor;

  factory ResidentAccountReceiptAllocation.fromJson(Object? value) {
    final json = _requireObject(value, 'receipt allocation');
    return ResidentAccountReceiptAllocation(
      invoiceNo: _requireString(json, 'invoiceNo', 'receipt allocation'),
      amountMinor: _requireInt(json, 'amountMinor', 'receipt allocation'),
    );
  }
}

class ResidentAccountReceipt {
  const ResidentAccountReceipt({
    required this.id,
    required this.receiptNo,
    required this.postedDate,
    required this.unitLabel,
    required this.amountMinor,
    required this.instrumentType,
    required this.instrumentNo,
    required this.identified,
    required this.voided,
    required this.appliedTo,
    required this.forHeads,
  });

  final String id;
  final String receiptNo;
  final String postedDate;
  final String? unitLabel;
  final int amountMinor;
  final String instrumentType;
  final String? instrumentNo;
  final bool identified;
  final bool voided;
  final List<ResidentAccountReceiptAllocation> appliedTo;
  final List<String> forHeads;

  factory ResidentAccountReceipt.fromJson(Object? value) {
    final json = _requireObject(value, 'receipt');
    final rawAppliedTo = json['appliedTo'];
    final rawForHeads = json['forHeads'];
    if (rawAppliedTo is! List) {
      throw const FormatException('Invalid "appliedTo" in receipt.');
    }
    if (rawForHeads is! List || rawForHeads.any((item) => item is! String)) {
      throw const FormatException('Invalid "forHeads" in receipt.');
    }
    return ResidentAccountReceipt(
      id: _requireString(json, 'id', 'receipt'),
      receiptNo: _requireString(json, 'receiptNo', 'receipt'),
      postedDate: _requireString(json, 'postedDate', 'receipt'),
      unitLabel: _optionalString(json, 'unitLabel', 'receipt'),
      amountMinor: _requireInt(json, 'amountMinor', 'receipt'),
      instrumentType: _requireString(json, 'instrumentType', 'receipt'),
      instrumentNo: _optionalString(json, 'instrumentNo', 'receipt'),
      identified: _requireBool(json, 'identified', 'receipt'),
      voided: _requireBool(json, 'voided', 'receipt'),
      appliedTo: rawAppliedTo
          .map(ResidentAccountReceiptAllocation.fromJson)
          .toList(growable: false),
      forHeads: rawForHeads.cast<String>().toList(growable: false),
    );
  }
}

class ResidentAccountCreditNote {
  const ResidentAccountCreditNote({
    required this.id,
    required this.creditNoteNo,
    required this.postedDate,
    required this.unitLabel,
    required this.amountMinor,
    required this.chartAccountName,
    required this.comment,
    required this.voided,
  });

  final String id;
  final String creditNoteNo;
  final String postedDate;
  final String? unitLabel;
  final int amountMinor;
  final String? chartAccountName;
  final String? comment;
  final bool voided;

  factory ResidentAccountCreditNote.fromJson(Object? value) {
    final json = _requireObject(value, 'credit note');
    return ResidentAccountCreditNote(
      id: _requireString(json, 'id', 'credit note'),
      creditNoteNo: _requireString(json, 'creditNoteNo', 'credit note'),
      postedDate: _requireString(json, 'postedDate', 'credit note'),
      unitLabel: _optionalString(json, 'unitLabel', 'credit note'),
      amountMinor: _requireInt(json, 'amountMinor', 'credit note'),
      chartAccountName:
          _optionalString(json, 'chartAccountName', 'credit note'),
      comment: _optionalString(json, 'comment', 'credit note'),
      voided: _requireBool(json, 'voided', 'credit note'),
    );
  }
}

class ResidentAccountReceipts {
  const ResidentAccountReceipts({
    required this.receipts,
    required this.creditNotes,
  });

  final List<ResidentAccountReceipt> receipts;
  final List<ResidentAccountCreditNote> creditNotes;

  factory ResidentAccountReceipts.fromJson(Object? value) {
    final json = _requireObject(_unwrapData(value), 'receipts response');
    final rawReceipts = json['receipts'];
    final rawCreditNotes = json['creditNotes'];
    if (rawReceipts is! List || rawCreditNotes is! List) {
      throw const FormatException(
        'Invalid receipts response; expected receipts and creditNotes lists.',
      );
    }
    return ResidentAccountReceipts(
      receipts: rawReceipts
          .map(ResidentAccountReceipt.fromJson)
          .toList(growable: false),
      creditNotes: rawCreditNotes
          .map(ResidentAccountCreditNote.fromJson)
          .toList(growable: false),
    );
  }
}

class ResidentAccountLedgerRow {
  const ResidentAccountLedgerRow({
    required this.id,
    required this.date,
    required this.type,
    required this.refNo,
    required this.accountName,
    required this.debitMinor,
    required this.creditMinor,
    required this.closingBalanceMinor,
    required this.outstandingMinor,
    required this.voided,
    required this.voidReason,
  });

  final String id;
  final String date;
  final String type;
  final String refNo;
  final String accountName;
  final int debitMinor;
  final int creditMinor;
  final int closingBalanceMinor;
  final int outstandingMinor;
  final bool voided;
  final String? voidReason;

  factory ResidentAccountLedgerRow.fromJson(Object? value) {
    final json = _requireObject(value, 'ledger row');
    return ResidentAccountLedgerRow(
      id: _requireString(json, 'id', 'ledger row'),
      date: _requireString(json, 'date', 'ledger row'),
      type: _requireString(json, 'type', 'ledger row'),
      refNo: _requireString(json, 'refNo', 'ledger row'),
      accountName: _requireString(json, 'accountName', 'ledger row'),
      debitMinor: _requireInt(json, 'debitMinor', 'ledger row'),
      creditMinor: _requireInt(json, 'creditMinor', 'ledger row'),
      closingBalanceMinor:
          _requireInt(json, 'closingBalanceMinor', 'ledger row'),
      outstandingMinor: _requireInt(json, 'outstandingMinor', 'ledger row'),
      voided: _requireBool(json, 'voided', 'ledger row'),
      voidReason: _optionalString(json, 'voidReason', 'ledger row'),
    );
  }
}

class ResidentAccountLedgerSummary {
  const ResidentAccountLedgerSummary({
    required this.totalDebit,
    required this.totalCredit,
    required this.closingBalance,
  });

  final int totalDebit;
  final int totalCredit;
  final int closingBalance;

  factory ResidentAccountLedgerSummary.fromJson(Object? value) {
    final json = _requireObject(value, 'ledger summary');
    return ResidentAccountLedgerSummary(
      totalDebit: _requireInt(json, 'totalDebit', 'ledger summary'),
      totalCredit: _requireInt(json, 'totalCredit', 'ledger summary'),
      closingBalance: _requireInt(json, 'closingBalance', 'ledger summary'),
    );
  }
}

class ResidentAccountLedger {
  const ResidentAccountLedger({
    required this.rows,
    required this.summary,
  });

  final List<ResidentAccountLedgerRow> rows;
  final ResidentAccountLedgerSummary summary;

  factory ResidentAccountLedger.fromJson(Object? value) {
    final json = _requireObject(_unwrapData(value), 'ledger response');
    final rawRows = json['ledger'];
    if (rawRows is! List) {
      throw const FormatException('Invalid "ledger" in ledger response.');
    }
    return ResidentAccountLedger(
      rows: rawRows
          .map(ResidentAccountLedgerRow.fromJson)
          .toList(growable: false),
      summary: ResidentAccountLedgerSummary.fromJson(json['summary']),
    );
  }
}

Object? _unwrapData(Object? value) {
  if (value is Map<String, dynamic> && value.containsKey('data')) {
    return value['data'];
  }
  return value;
}

Map<String, dynamic> _requireObject(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

String _requireString(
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

int _requireInt(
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

bool _requireBool(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Invalid "$key" in $context; expected a boolean.');
}
