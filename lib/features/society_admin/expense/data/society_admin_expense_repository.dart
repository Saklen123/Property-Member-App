import '../../data/society_admin_api.dart';

class SocietyExpenseVendor {
  const SocietyExpenseVendor({
    required this.id,
    required this.code,
    required this.name,
    required this.contactPerson,
    required this.phone,
    required this.email,
    required this.gstin,
    required this.active,
  });

  final String id;
  final String code;
  final String name;
  final String? contactPerson;
  final String? phone;
  final String? email;
  final String? gstin;
  final bool active;

  factory SocietyExpenseVendor.fromJson(Object? value) {
    final json = _requireObject(value, 'expense vendor');
    return SocietyExpenseVendor(
      id: _requiredString(json, 'id', 'expense vendor'),
      code: _requiredString(json, 'code', 'expense vendor'),
      name: _requiredString(json, 'name', 'expense vendor'),
      contactPerson: _optionalString(json, 'contactPerson', 'expense vendor'),
      phone: _optionalString(json, 'phone', 'expense vendor'),
      email: _optionalString(json, 'email', 'expense vendor'),
      gstin: _optionalString(json, 'gstin', 'expense vendor'),
      active: _requiredBool(json, 'active', 'expense vendor'),
    );
  }
}

class SocietyExpenseInvoiceLine {
  const SocietyExpenseInvoiceLine({
    required this.accountName,
    required this.description,
    required this.amountMinor,
    required this.gstAmountMinor,
    required this.hsnSacCode,
    required this.isCapital,
  });

  final String accountName;
  final String? description;
  final int amountMinor;
  final int gstAmountMinor;
  final String? hsnSacCode;
  final bool isCapital;

  factory SocietyExpenseInvoiceLine.fromJson(Object? value) {
    final json = _requireObject(value, 'expense invoice line');
    return SocietyExpenseInvoiceLine(
      accountName: _requiredString(json, 'accountName', 'expense invoice line'),
      description: _optionalString(json, 'description', 'expense invoice line'),
      amountMinor: _requiredInt(json, 'amountMinor', 'expense invoice line'),
      gstAmountMinor:
          _requiredInt(json, 'gstAmountMinor', 'expense invoice line'),
      hsnSacCode: _optionalString(json, 'hsnSacCode', 'expense invoice line'),
      isCapital: _requiredBool(json, 'isCapital', 'expense invoice line'),
    );
  }
}

class SocietyExpenseInvoice {
  const SocietyExpenseInvoice({
    required this.id,
    required this.invoiceNo,
    required this.vendorId,
    required this.vendorName,
    required this.vendorInvoiceNo,
    required this.invoiceDate,
    required this.dueDate,
    required this.status,
    required this.netMinor,
    required this.gstMinor,
    required this.grossMinor,
    required this.paidMinor,
    required this.outstandingMinor,
    required this.createdByName,
    required this.lines,
  });

  final String id;
  final String invoiceNo;
  final String vendorId;
  final String vendorName;
  final String? vendorInvoiceNo;
  final String invoiceDate;
  final String? dueDate;
  final String status;
  final int netMinor;
  final int gstMinor;
  final int grossMinor;
  final int paidMinor;
  final int outstandingMinor;
  final String? createdByName;
  final List<SocietyExpenseInvoiceLine> lines;

  factory SocietyExpenseInvoice.fromJson(Object? value) {
    final json = _requireObject(value, 'expense invoice');
    final rawLines = json['lines'];
    if (rawLines is! List) {
      throw const FormatException('Expense invoice is missing its lines.');
    }
    return SocietyExpenseInvoice(
      id: _requiredString(json, 'id', 'expense invoice'),
      invoiceNo: _requiredString(json, 'invoiceNo', 'expense invoice'),
      vendorId: _requiredString(json, 'vendorId', 'expense invoice'),
      vendorName: _requiredString(json, 'vendorName', 'expense invoice'),
      vendorInvoiceNo:
          _optionalString(json, 'vendorInvoiceNo', 'expense invoice'),
      invoiceDate: _requiredString(json, 'invoiceDate', 'expense invoice'),
      dueDate: _optionalString(json, 'dueDate', 'expense invoice'),
      status: _requiredString(json, 'status', 'expense invoice'),
      netMinor: _requiredInt(json, 'netMinor', 'expense invoice'),
      gstMinor: _requiredInt(json, 'gstMinor', 'expense invoice'),
      grossMinor: _requiredInt(json, 'grossMinor', 'expense invoice'),
      paidMinor: _requiredInt(json, 'paidMinor', 'expense invoice'),
      outstandingMinor:
          _requiredInt(json, 'outstandingMinor', 'expense invoice'),
      createdByName: _optionalString(json, 'createdByName', 'expense invoice'),
      lines: rawLines
          .map(SocietyExpenseInvoiceLine.fromJson)
          .toList(growable: false),
    );
  }
}

class SocietyExpensePayment {
  const SocietyExpensePayment({
    required this.id,
    required this.paymentNo,
    required this.vendorId,
    required this.vendorName,
    required this.paidDate,
    required this.amountMinor,
    required this.allocatedMinor,
    required this.unallocatedMinor,
    required this.instrumentType,
    required this.instrumentNo,
    required this.voided,
    required this.createdByName,
  });

  final String id;
  final String paymentNo;
  final String vendorId;
  final String vendorName;
  final String paidDate;
  final int amountMinor;
  final int allocatedMinor;
  final int unallocatedMinor;
  final String instrumentType;
  final String? instrumentNo;
  final bool voided;
  final String? createdByName;

  factory SocietyExpensePayment.fromJson(Object? value) {
    final json = _requireObject(value, 'expense payment');
    return SocietyExpensePayment(
      id: _requiredString(json, 'id', 'expense payment'),
      paymentNo: _requiredString(json, 'paymentNo', 'expense payment'),
      vendorId: _requiredString(json, 'vendorId', 'expense payment'),
      vendorName: _requiredString(json, 'vendorName', 'expense payment'),
      paidDate: _requiredString(json, 'paidDate', 'expense payment'),
      amountMinor: _requiredInt(json, 'amountMinor', 'expense payment'),
      allocatedMinor: _requiredInt(json, 'allocatedMinor', 'expense payment'),
      unallocatedMinor:
          _requiredInt(json, 'unallocatedMinor', 'expense payment'),
      instrumentType:
          _requiredString(json, 'instrumentType', 'expense payment'),
      instrumentNo: _optionalString(json, 'instrumentNo', 'expense payment'),
      voided: _requiredBool(json, 'voided', 'expense payment'),
      createdByName: _optionalString(json, 'createdByName', 'expense payment'),
    );
  }
}

class SocietyPurchaseRequest {
  const SocietyPurchaseRequest({
    required this.id,
    required this.prNo,
    required this.title,
    required this.vendorId,
    required this.description,
    required this.estimatedAmountMinor,
    required this.status,
    required this.approvalsRequired,
    required this.approvalsGiven,
    required this.createdByName,
  });

  final String id;
  final String prNo;
  final String title;
  final String? vendorId;
  final String? description;
  final int estimatedAmountMinor;
  final String status;
  final int approvalsRequired;
  final int approvalsGiven;
  final String? createdByName;

  factory SocietyPurchaseRequest.fromJson(Object? value) {
    final json = _requireObject(value, 'purchase request');
    return SocietyPurchaseRequest(
      id: _requiredString(json, 'id', 'purchase request'),
      prNo: _requiredString(json, 'prNo', 'purchase request'),
      title: _requiredString(json, 'title', 'purchase request'),
      vendorId: _optionalString(json, 'vendorId', 'purchase request'),
      description: _optionalString(json, 'description', 'purchase request'),
      estimatedAmountMinor:
          _requiredInt(json, 'estimatedAmountMinor', 'purchase request'),
      status: _requiredString(json, 'status', 'purchase request'),
      approvalsRequired:
          _requiredInt(json, 'approvalsRequired', 'purchase request'),
      approvalsGiven: _requiredInt(json, 'approvalsGiven', 'purchase request'),
      createdByName: _optionalString(json, 'createdByName', 'purchase request'),
    );
  }
}

class SocietyPurchaseOrder {
  const SocietyPurchaseOrder({
    required this.id,
    required this.poNo,
    required this.purchaseRequestId,
    required this.vendorId,
    required this.description,
    required this.orderDate,
    required this.status,
    required this.approvalsRequired,
    required this.approvalsGiven,
    required this.netMinor,
    required this.createdByName,
  });

  final String id;
  final String poNo;
  final String? purchaseRequestId;
  final String vendorId;
  final String? description;
  final String orderDate;
  final String status;
  final int approvalsRequired;
  final int approvalsGiven;
  final int netMinor;
  final String? createdByName;

  factory SocietyPurchaseOrder.fromJson(Object? value) {
    final json = _requireObject(value, 'purchase order');
    return SocietyPurchaseOrder(
      id: _requiredString(json, 'id', 'purchase order'),
      poNo: _requiredString(json, 'poNo', 'purchase order'),
      purchaseRequestId:
          _optionalString(json, 'purchaseRequestId', 'purchase order'),
      vendorId: _requiredString(json, 'vendorId', 'purchase order'),
      description: _optionalString(json, 'description', 'purchase order'),
      orderDate: _requiredString(json, 'orderDate', 'purchase order'),
      status: _requiredString(json, 'status', 'purchase order'),
      approvalsRequired:
          _requiredInt(json, 'approvalsRequired', 'purchase order'),
      approvalsGiven: _requiredInt(json, 'approvalsGiven', 'purchase order'),
      netMinor: _requiredInt(json, 'netMinor', 'purchase order'),
      createdByName: _optionalString(json, 'createdByName', 'purchase order'),
    );
  }
}

class SocietyGoodsReceipt {
  const SocietyGoodsReceipt({
    required this.id,
    required this.grNo,
    required this.purchaseOrderId,
    required this.vendorId,
    required this.receivedDate,
    required this.status,
    required this.netMinor,
    required this.notes,
    required this.createdByName,
  });

  final String id;
  final String grNo;
  final String purchaseOrderId;
  final String vendorId;
  final String receivedDate;
  final String status;
  final int netMinor;
  final String? notes;
  final String? createdByName;

  factory SocietyGoodsReceipt.fromJson(Object? value) {
    final json = _requireObject(value, 'goods receipt');
    return SocietyGoodsReceipt(
      id: _requiredString(json, 'id', 'goods receipt'),
      grNo: _requiredString(json, 'grNo', 'goods receipt'),
      purchaseOrderId:
          _requiredString(json, 'purchaseOrderId', 'goods receipt'),
      vendorId: _requiredString(json, 'vendorId', 'goods receipt'),
      receivedDate: _requiredString(json, 'receivedDate', 'goods receipt'),
      status: _requiredString(json, 'status', 'goods receipt'),
      netMinor: _requiredInt(json, 'netMinor', 'goods receipt'),
      notes: _optionalString(json, 'notes', 'goods receipt'),
      createdByName: _optionalString(json, 'createdByName', 'goods receipt'),
    );
  }
}

class SocietyAdminExpenseData {
  const SocietyAdminExpenseData({
    required this.vendors,
    required this.invoices,
    required this.payments,
    required this.purchaseRequests,
    required this.purchaseOrders,
    required this.goodsReceipts,
  });

  final List<SocietyExpenseVendor> vendors;
  final List<SocietyExpenseInvoice> invoices;
  final List<SocietyExpensePayment> payments;
  final List<SocietyPurchaseRequest> purchaseRequests;
  final List<SocietyPurchaseOrder> purchaseOrders;
  final List<SocietyGoodsReceipt> goodsReceipts;
}

class SocietyAdminExpenseRepository {
  SocietyAdminExpenseRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<SocietyAdminExpenseData> loadOverview() async {
    late final List<SocietyExpenseVendor> vendors;
    late final List<SocietyExpenseInvoice> invoices;
    late final List<SocietyExpensePayment> payments;
    late final List<SocietyPurchaseRequest> purchaseRequests;
    late final List<SocietyPurchaseOrder> purchaseOrders;
    late final List<SocietyGoodsReceipt> goodsReceipts;

    await Future.wait<void>([
      loadVendors().then<void>((value) => vendors = value),
      loadInvoices().then<void>((value) => invoices = value),
      loadPayments().then<void>((value) => payments = value),
      loadPurchaseRequests().then<void>((value) => purchaseRequests = value),
      loadPurchaseOrders().then<void>((value) => purchaseOrders = value),
      loadGoodsReceipts().then<void>((value) => goodsReceipts = value),
    ]);

    return SocietyAdminExpenseData(
      vendors: vendors,
      invoices: invoices,
      payments: payments,
      purchaseRequests: purchaseRequests,
      purchaseOrders: purchaseOrders,
      goodsReceipts: goodsReceipts,
    );
  }

  Future<List<SocietyExpenseVendor>> loadVendors({
    bool includeInactive = false,
  }) =>
      _loadList(
        'expense/vendors${includeInactive ? '?includeInactive=true' : ''}',
        SocietyExpenseVendor.fromJson,
      );

  Future<List<SocietyExpenseInvoice>> loadInvoices() =>
      _loadList('expense/invoices', SocietyExpenseInvoice.fromJson);

  Future<List<SocietyExpensePayment>> loadPayments() =>
      _loadList('expense/payments', SocietyExpensePayment.fromJson);

  Future<List<SocietyPurchaseRequest>> loadPurchaseRequests() =>
      _loadList('expense/purchase-requests', SocietyPurchaseRequest.fromJson);

  Future<List<SocietyPurchaseOrder>> loadPurchaseOrders() =>
      _loadList('expense/purchase-orders', SocietyPurchaseOrder.fromJson);

  Future<List<SocietyGoodsReceipt>> loadGoodsReceipts() =>
      _loadList('expense/goods-receipts', SocietyGoodsReceipt.fromJson);

  Future<List<T>> _loadList<T>(
    String path,
    T Function(Object?) parseItem,
  ) async {
    final decoded = await _api.get(path);
    if (decoded is! List) {
      throw SocietyAdminApiException(
        'The server returned invalid $path data.',
      );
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
