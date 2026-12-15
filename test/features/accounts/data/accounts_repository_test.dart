import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/accounts/data/accounts_repository.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';

void main() {
  group('AccountsRepository', () {
    test('loads invoices, receipts, and ledger with resident auth', () async {
      final client = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer resident-token');
        switch (request.url.path) {
          case '/api/me/invoices':
            expect(request.url.queryParameters, {
              'status': 'Paid',
              'from': '2026-01-01',
              'search': 'INV-1',
            });
            return http.Response(
              jsonEncode({
                'invoices': [_invoiceJson()],
              }),
              200,
            );
          case '/api/me/receipts':
            expect(request.url.queryParameters, {
              'from': '2026-01-01',
              'to': '2026-01-31',
            });
            return http.Response(
              jsonEncode({
                'receipts': [_receiptJson()],
                'creditNotes': [_creditNoteJson()],
              }),
              200,
            );
          case '/api/me/ledger':
            expect(request.url.queryParameters, {
              'type': 'CREDIT',
              'search': 'INV-1',
            });
            return http.Response(jsonEncode(_ledgerJson()), 200);
          default:
            fail('Unexpected request ${request.url}');
        }
      });
      addTearDown(client.close);
      final repository = AccountsRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final invoices = await repository.loadInvoices(
        status: 'Paid',
        from: '2026-01-01',
        search: 'INV-1',
      );
      final receipts = await repository.loadReceipts(
        from: '2026-01-01',
        to: '2026-01-31',
      );
      final ledger = await repository.loadLedger(
        type: 'CREDIT',
        search: 'INV-1',
      );

      expect(invoices.single.invoiceNo, 'INV-1');
      expect(invoices.single.unitId, 'unit-1');
      expect(invoices.single.lines.single.gstAmountMinor, 900);
      expect(invoices.single.outstandingMinor, 0);
      expect(receipts.receipts.single.appliedTo.single.invoiceNo, 'INV-1');
      expect(receipts.creditNotes.single.chartAccountName, 'Maintenance');
      expect(ledger.rows.single.closingBalanceMinor, -200);
      expect(ledger.summary.totalCredit, 0);
    });

    test('rejects non-resident sessions before making requests', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('{}', 200);
      });
      addTearDown(client.close);
      final repository = AccountsRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadInvoices(),
        throwsA(
          isA<AccountsException>().having(
            (error) => error.message,
            'message',
            'Accounts are available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });

    test('loads the resident invoice document with full print details',
        () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/me/invoices/invoice-id-1/document');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return http.Response(jsonEncode(_invoiceDocumentJson()), 200);
      });
      addTearDown(client.close);
      final repository = AccountsRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final document = await repository.loadInvoiceDocument('invoice-id-1');

      expect(document.documentNo, 'INV-1');
      expect(document.biller.gstin, 'GSTIN-1');
      expect(document.billedTo.email, 'owner@example.com');
      expect(document.lines.single.glNo, '4001');
      expect(document.lines.single.gstRatePct, 0);
      expect(document.lines.single.totalMinor, 100000);
      expect(document.voided, true);
    });
  });
}

Map<String, Object?> _invoiceDocumentJson() => {
      'kind': 'INVOICE',
      'documentNo': 'INV-1',
      'financialYear': '2025-26',
      'documentDate': '2026-01-02',
      'dueDate': '2026-01-15',
      'biller': {
        'name': 'JiNANAM Property',
        'address': 'Thane, Maharashtra',
        'gstin': 'GSTIN-1',
        'pan': 'PAN-1',
        'societyRegistrationNumber': 'REG-1',
        'logoUrl': null,
        'signatureUrl': null,
        'signatoryName': 'R. Sharma',
        'signatoryTitle': 'Chairman',
      },
      'billedTo': {
        'name': 'Owner Name',
        'unitLabel': 'A-101',
        'address': null,
        'email': 'owner@example.com',
        'phone': '9000000000',
      },
      'lines': [
        {
          'srNo': 1,
          'glNo': '4001',
          'glHead': 'Maintenance',
          'description': 'Monthly maintenance',
          'amountMinor': 100000,
          'gstHeadName': null,
          'gstRatePct': 0,
          'gstAmountMinor': 0,
          'totalMinor': 100000,
        }
      ],
      'subtotalMinor': 100000,
      'gstTotalMinor': 0,
      'grandTotalMinor': 100000,
      'paidMinor': 0,
      'balanceMinor': 100000,
      'footer': null,
      'voided': true,
    };

Map<String, Object?> _invoiceJson() => {
      'id': 'invoice-id-1',
      'party': 'MEMBER',
      'unitId': 'unit-1',
      'unitLabel': 'A-101',
      'invoiceNo': 'INV-1',
      'financialYear': '2025-26',
      'invoiceDate': '2026-01-02',
      'dueDate': '2026-01-15',
      'source': 'MAINTENANCE',
      'totalMinor': 5900,
      'gstTotalMinor': 900,
      'voided': false,
      'voidReason': null,
      'outstandingMinor': 0,
      'paymentStatus': 'Paid',
      'lines': [
        {
          'chartAccountId': 'account-1',
          'accountName': 'Maintenance',
          'comment': 'January maintenance',
          'amountMinor': 5000,
          'gstHeadId': 'gst-18',
          'gstHeadName': 'GST 18%',
          'gstAmountMinor': 900,
        }
      ],
    };

Map<String, Object?> _receiptJson() => {
      'id': 'receipt-id-1',
      'party': 'MEMBER',
      'unitId': 'unit-1',
      'unitLabel': 'A-101',
      'receiptNo': 'REC-1',
      'financialYear': '2025-26',
      'postedDate': '2026-01-10',
      'amountMinor': 5900,
      'instrumentType': 'BANK_TRANSFER',
      'instrumentNo': 'UTR-1',
      'identified': true,
      'voided': false,
      'appliedTo': [
        {'invoiceNo': 'INV-1', 'amountMinor': 5900}
      ],
      'forHeads': ['Maintenance'],
    };

Map<String, Object?> _creditNoteJson() => {
      'id': 'credit-note-id-1',
      'party': 'MEMBER',
      'unitId': 'unit-1',
      'unitLabel': 'A-101',
      'creditNoteNo': 'CN-1',
      'postedDate': '2026-01-11',
      'amountMinor': 1000,
      'chartAccountId': 'account-1',
      'chartAccountName': 'Maintenance',
      'comment': 'Adjustment',
      'voided': false,
      'sourceInvoiceId': 'invoice-id-1',
    };

Map<String, Object?> _ledgerJson() => {
      'ledger': [
        {
          'date': '2026-01-02',
          'type': 'INVOICE',
          'id': 'invoice-id-1',
          'refNo': 'INV-1',
          'accountName': 'Maintenance',
          'debitMinor': 5900,
          'creditMinor': 0,
          'closingBalanceMinor': -200,
          'outstandingMinor': 5900,
          'voided': false,
          'voidReason': null,
        }
      ],
      'summary': {
        'totalDebit': 5900,
        'totalCredit': 0,
        'closingBalance': -200,
      },
    };

AuthSession _session({String role = 'RESIDENT'}) => AuthSession(
      accessToken: 'resident-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'profile-1',
        role: role,
        label: 'Resident',
        sublabel: 'Flat A-101',
        unitId: 'unit-1',
      ),
      requiresPasswordChange: false,
    );

class _SessionStore implements AuthSessionStore {
  _SessionStore(this.session);

  final AuthSession session;

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
