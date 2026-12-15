import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/accounts/data/society_admin_accounts_repository.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';

void main() {
  group('SocietyAdminAccountsRepository', () {
    test('loads read-only ledger and report data for the selected period',
        () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final payload = switch (request.url.path) {
          '/api/general-ledger/accounts' => [
              {
                'id': 'account-1',
                'accountType': 'ASSET',
                'glNo': '10101',
                'name': 'Operating Account',
                'groupId': 'group-1',
                'defaultBankAccountId': null,
                'isNonMemberIncome': false,
                'isSystem': false,
                'deactivated': false,
                'openingBalanceMinor': 0,
                'openingBalanceDate': null,
              },
            ],
          '/api/accounts/income' => [
              {
                'id': 'income-1',
                'name': 'Interest',
                'entryDate': '2026-06-01',
                'accountId': 'income-account',
                'accountGlNo': '40101',
                'accountName': 'Interest Income',
                'netMinor': 10000,
                'gstMinor': 0,
                'grossMinor': 10000,
                'gstHeadName': null,
                'bankAccountName': 'Operating Account',
                'invoiceNumber': null,
                'attachmentUrl': null,
                'description': 'Bank interest',
                'voided': false,
                'createdByName': 'Admin',
                'journalEntryId': 'journal-1',
                'source': 'ACCOUNTS',
                'sourceLabel': 'Accounts entry',
              },
            ],
          '/api/accounts/expense' => <Object?>[],
          '/api/general-ledger/trial-balance' => [
              {
                'accountId': 'account-1',
                'glNo': '10101',
                'accountName': 'Operating Account',
                'accountType': 'ASSET',
                'openingDebitMinor': 100000,
                'openingCreditMinor': 0,
                'periodDebitMinor': 50000,
                'periodCreditMinor': 20000,
                'closingDebitMinor': 130000,
                'closingCreditMinor': 0,
              },
            ],
          '/api/general-ledger/financial-statements' => {
              'balanceSheet': {
                'assets': [
                  {
                    'accountId': 'account-1',
                    'glNo': '10101',
                    'accountName': 'Operating Account',
                    'amountMinor': 130000,
                  },
                ],
                'liabilities': <Object?>[],
                'totalAssetsMinor': 130000,
                'totalLiabilitiesMinor': 0,
              },
              'incomeExpense': {
                'income': <Object?>[],
                'expense': <Object?>[],
                'totalIncomeMinor': 0,
                'totalExpenseMinor': 0,
                'surplusMinor': 0,
              },
            },
          '/api/general-ledger/journal-entries' => [
              {
                'id': 'journal-1',
                'journalNo': 'JV-0001',
                'entryDate': '2026-06-01',
                'comment': 'Bank interest',
                'source': 'MANUAL',
                'postedByName': 'Admin',
                'attachmentUrls': <String>[],
                'voided': false,
                'createdAt': '2026-06-01T10:00:00.000Z',
                'updatedAt': '2026-06-01T10:00:00.000Z',
                'lines': [
                  {
                    'id': 'line-1',
                    'accountId': 'account-1',
                    'accountGlNo': '10101',
                    'accountName': 'Operating Account',
                    'subLedger': null,
                    'debitMinor': '10000',
                    'creditMinor': '0',
                  },
                ],
              },
            ],
          '/api/general-ledger/query' => [
              {
                'journalNo': 'JV-0001',
                'glNo': '10101',
                'accountName': 'Operating Account',
                'subLedger': null,
                'postedDate': '2026-06-01',
                'postedByName': 'Admin',
                'comment': 'Bank interest',
                'debitMinor': 10000,
                'creditMinor': 0,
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
      final repository = SocietyAdminAccountsRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_societyAdminSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      final overview = await repository.loadOverview(
        from: '2026-04-01',
        to: '2026-12-01',
      );

      expect(overview.chartAccounts.single.name, 'Operating Account');
      expect(overview.incomeRecords.single.grossMinor, 10000);
      expect(overview.trialBalance.single.closingDebitMinor, 130000);
      expect(overview.financialStatements.totalAssetsMinor, 130000);
      expect(overview.journalEntries.single.lines.single.debitMinor, 10000);
      expect(overview.journalEntries.single.lines.single.creditMinor, 0);
      expect(overview.ledgerRows.single.journalNo, 'JV-0001');
      expect(requests, hasLength(7));
      expect(requests.every((request) => request.method == 'GET'), isTrue);
      expect(
        requests.every(
          (request) =>
              request.headers['authorization'] == 'Bearer access-token',
        ),
        isTrue,
      );
      for (final request in requests
          .where((item) => item.url.path != '/api/general-ledger/accounts')) {
        expect(request.url.queryParameters['from'], '2026-04-01');
        expect(request.url.queryParameters['to'], '2026-12-01');
      }
    });

    test('rejects non-Society Admin sessions before making a request',
        () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      });
      addTearDown(client.close);
      final repository = SocietyAdminAccountsRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_residentSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      await expectLater(
        repository.loadOverview(
          from: '2026-04-01',
          to: '2026-12-01',
        ),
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
