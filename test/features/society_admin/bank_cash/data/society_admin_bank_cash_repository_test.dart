import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/bank_cash/data/society_admin_bank_cash_repository.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';

void main() {
  group('SocietyAdminBankCashRepository', () {
    test('loads account balances and transactions through GET endpoints',
        () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final payload = switch (request.url.path) {
          '/api/bank-cash/balances' => [
              {
                'accountId': 'account-1',
                'glNo': '10201',
                'name': 'Operating Bank',
                'kind': 'BANK',
                'openingBalanceMinor': 100000,
                'openingBalanceDate': '2026-04-01',
                'periodInMinor': 50000,
                'periodOutMinor': 20000,
                'closingBalanceMinor': 130000,
                'closingBalanceDate': '2026-12-01',
                'bankBalanceMinor': 120000,
                'unreconciledMinor': 10000,
              },
            ],
          '/api/bank-cash/accounts/account-1/transactions' => [
              {
                'lineId': 'line-1',
                'journalNo': 'JV-0001',
                'postedDate': '2026-11-28',
                'comment': 'Maintenance receipt',
                'subLedger': 'Unit A-101',
                'debitMinor': 50000,
                'creditMinor': 0,
                'runningBalanceMinor': 150000,
                'reconciled': true,
                'clearedDate': '2026-11-30',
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
      final repository = SocietyAdminBankCashRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_societyAdminSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      final accounts = await repository.loadBalances(
        from: '2026-04-01',
        to: '2026-12-01',
      );
      final transactions = await repository.loadTransactions(
        accountId: accounts.single.accountId,
        from: '2026-04-01',
        to: '2026-12-01',
      );

      expect(accounts.single.closingBalanceMinor, 130000);
      expect(accounts.single.bankBalanceMinor, 120000);
      expect(transactions.single.journalNo, 'JV-0001');
      expect(transactions.single.reconciled, isTrue);
      expect(requests, hasLength(2));
      expect(requests.every((request) => request.method == 'GET'), isTrue);
      expect(
        requests.every(
          (request) =>
              request.headers['authorization'] == 'Bearer access-token',
        ),
        isTrue,
      );
      for (final request in requests) {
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
      final repository = SocietyAdminBankCashRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_residentSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      await expectLater(
        repository.loadBalances(from: '2026-04-01', to: '2026-12-01'),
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
