import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/expense/data/society_admin_expense_repository.dart';

void main() {
  group('SocietyAdminExpenseRepository', () {
    test('loads expense records only through read-only endpoints', () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final payload = switch (request.url.path) {
          '/api/expense/vendors' => [
              {
                'id': 'vendor-1',
                'code': 'V001',
                'name': 'Maintenance Vendor',
                'contactPerson': 'Test Contact',
                'phone': '1234567890',
                'email': 'vendor@example.com',
                'gstin': null,
                'active': true,
              },
            ],
          '/api/expense/invoices' => [
              {
                'id': 'invoice-1',
                'invoiceNo': 'EINV-0001',
                'vendorId': 'vendor-1',
                'vendorName': 'Maintenance Vendor',
                'vendorInvoiceNo': 'V-101',
                'invoiceDate': '2026-04-15',
                'dueDate': '2026-05-15',
                'status': 'POSTED',
                'netMinor': 100000,
                'gstMinor': 18000,
                'grossMinor': 118000,
                'paidMinor': 50000,
                'outstandingMinor': 68000,
                'createdByName': 'Society Admin',
                'lines': [
                  {
                    'id': 'line-1',
                    'chartAccountId': 'account-1',
                    'accountName': 'Repairs',
                    'description': 'Pump service',
                    'amountMinor': 100000,
                    'gstHeadId': null,
                    'gstAmountMinor': 18000,
                    'hsnSacCode': null,
                    'isCapital': false,
                  },
                ],
              },
            ],
          '/api/expense/payments' => [
              {
                'id': 'payment-1',
                'paymentNo': 'EPAY-0001',
                'vendorId': 'vendor-1',
                'vendorName': 'Maintenance Vendor',
                'paidDate': '2026-04-20',
                'amountMinor': 50000,
                'allocatedMinor': 50000,
                'unallocatedMinor': 0,
                'instrumentType': 'BANK_TRANSFER',
                'instrumentNo': null,
                'voided': false,
                'createdByName': 'Society Admin',
              },
            ],
          '/api/expense/purchase-requests' => [
              {
                'id': 'request-1',
                'prNo': 'PR-0001',
                'title': 'Replace pump',
                'vendorId': 'vendor-1',
                'description': 'Water pump replacement',
                'estimatedAmountMinor': 150000,
                'status': 'PENDING',
                'approvalsRequired': 1,
                'approvalsGiven': 0,
                'createdByName': 'Society Admin',
              },
            ],
          '/api/expense/purchase-orders' => [
              {
                'id': 'order-1',
                'poNo': 'PO-0001',
                'purchaseRequestId': 'request-1',
                'vendorId': 'vendor-1',
                'description': 'Pump replacement order',
                'orderDate': '2026-04-10',
                'status': 'APPROVED',
                'approvalsRequired': 1,
                'approvalsGiven': 1,
                'netMinor': 150000,
                'createdByName': 'Society Admin',
              },
            ],
          '/api/expense/goods-receipts' => [
              {
                'id': 'receipt-1',
                'grNo': 'GR-0001',
                'purchaseOrderId': 'order-1',
                'vendorId': 'vendor-1',
                'receivedDate': '2026-04-18',
                'status': 'CLOSED',
                'netMinor': 150000,
                'notes': null,
                'createdByName': 'Society Admin',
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
      final repository = SocietyAdminExpenseRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_societyAdminSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      final data = await repository.loadOverview();

      expect(data.vendors.single.name, 'Maintenance Vendor');
      expect(data.invoices.single.lines.single.accountName, 'Repairs');
      expect(data.payments.single.allocatedMinor, 50000);
      expect(data.purchaseRequests.single.status, 'PENDING');
      expect(data.purchaseOrders.single.poNo, 'PO-0001');
      expect(data.goodsReceipts.single.grNo, 'GR-0001');
      expect(requests, hasLength(6));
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
      final repository = SocietyAdminExpenseRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_residentSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      await expectLater(
        repository.loadOverview(),
        throwsA(isA<SocietyAdminApiException>()),
      );
      expect(requestCount, 0);
    });

    test('loads inactive vendors for the Vendor Master view', () async {
      late http.Request request;
      final client = MockClient((value) async {
        request = value;
        return http.Response(
          jsonEncode([
            {
              'id': 'vendor-1',
              'code': 'V001',
              'name': 'Maintenance Vendor',
              'contactPerson': null,
              'phone': null,
              'email': null,
              'gstin': null,
              'active': false,
            },
          ]),
          200,
        );
      });
      addTearDown(client.close);
      final repository = SocietyAdminExpenseRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_societyAdminSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      final vendors = await repository.loadVendors(includeInactive: true);

      expect(request.url.path, '/api/expense/vendors');
      expect(request.url.queryParameters['includeInactive'], 'true');
      expect(vendors.single.active, isFalse);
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
