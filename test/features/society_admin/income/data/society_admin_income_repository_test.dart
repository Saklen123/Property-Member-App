import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/income/data/society_admin_income_repository.dart';

void main() {
  group('SocietyAdminIncomeRepository', () {
    test('loads dues and statements using read-only endpoints', () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final payload = switch (request.url.path) {
          '/api/income-tracker/follow-up/dues' => [
              {
                'unitId': 'unit-1',
                'unitLabel': 'A Wing · A-101',
                'unitNumber': 'A-101',
                'unitCategory': 'FLAT',
                'blockName': 'A Wing',
                'billToName': 'Test Resident',
                'email': 'resident@example.com',
                'mobile': '1234567890',
                'dueMinor': 125000,
                'followUpStatus': 'PENDING',
                'nextFollowUpDate': null,
              },
            ],
          '/api/income-tracker/units/unit-1/statement' => {
              'currentDueMinor': 125000,
              'currentAdvanceMinor': 0,
              'netBalanceMinor': 125000,
              'refundableDepositMinor': 50000,
              'ledger': [
                {
                  'date': '2025-01-15',
                  'type': 'INVOICE',
                  'id': 'invoice-1',
                  'refNo': 'INV-001',
                  'accountName': 'Maintenance',
                  'debitMinor': 125000,
                  'creditMinor': 0,
                  'closingBalanceMinor': 125000,
                  'outstandingMinor': 125000,
                  'voided': false,
                  'voidReason': null,
                },
              ],
            },
          '/api/income-tracker/receipts' => [
              {
                'id': 'receipt-1',
                'party': 'MEMBER',
                'unitLabel': 'A Wing · A-101',
                'nonMemberVendorName': null,
                'receiptNo': 'RCT-001',
                'financialYear': '2025-26',
                'postedDate': '2025-04-15',
                'amountMinor': '50000',
                'instrumentType': 'BANK_TRANSFER',
                'instrumentNo': null,
                'identified': true,
                'voided': false,
                'appliedTo': [
                  {'invoiceNo': 'INV-001', 'amountMinor': 50000},
                ],
                'forHeads': ['Maintenance'],
              },
            ],
          _ => <String, Object?>{'message': 'Unexpected endpoint'},
        };
        return http.Response(
          jsonEncode(payload),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);
      final repository = SocietyAdminIncomeRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_societyAdminSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      final dues = await repository.loadMemberDues();
      final statement = await repository.loadUnitStatement(dues.single.unitId);
      final receipts = await repository.loadReceipts();

      expect(dues.single.unitLabel, 'A Wing · A-101');
      expect(dues.single.dueMinor, 125000);
      expect(statement.currentDueMinor, 125000);
      expect(statement.refundableDepositMinor, 50000);
      expect(statement.ledger.single.reference, 'INV-001');
      expect(receipts.single.receiptNo, 'RCT-001');
      expect(receipts.single.amountMinor, 50000);
      expect(receipts.single.forHeads, ['Maintenance']);
      final currentYear = DateTime.now().year;
      final financialYearStart =
          DateTime.now().month >= 4 ? currentYear : currentYear - 1;
      final receiptRequest = requests.last;
      expect(receiptRequest.url.queryParameters['from'],
          '$financialYearStart-04-01');
      expect(
        receiptRequest.url.queryParameters['to'],
        '${financialYearStart + 1}-03-31',
      );
      expect(requests, hasLength(3));
      expect(requests.every((request) => request.method == 'GET'), isTrue);
      expect(
        requests.every(
          (request) =>
              request.headers['authorization'] == 'Bearer access-token',
        ),
        isTrue,
      );
    });

    test('rejects non-Society Admin sessions before making a request',
        () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      });
      addTearDown(client.close);
      final repository = SocietyAdminIncomeRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_residentSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      await expectLater(
        repository.loadMemberDues(),
        throwsA(isA<SocietyAdminApiException>()),
      );
      expect(requestCount, 0);
    });
  });
}

AuthSession _societyAdminSession() => const AuthSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'admin:society-1',
        role: 'SOCIETY_ADMIN',
        label: 'Society Admin',
        sublabel: 'Admin',
      ),
      requiresPasswordChange: false,
    );

AuthSession _residentSession() => const AuthSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'resident:unit-1',
        role: 'RESIDENT',
        label: 'Resident',
        sublabel: 'A-101',
      ),
      requiresPasswordChange: false,
    );

class _MemorySessionStore implements AuthSessionStore {
  const _MemorySessionStore(this.session);

  final AuthSession session;

  @override
  Future<void> save(AuthSession value) async {}

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> clear() async {}
}
