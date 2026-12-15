import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/asset_inventory/data/society_admin_asset_inventory_repository.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';

void main() {
  test('loads assets, inventory balances, and read-only history', () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.headers['Authorization'], 'Bearer society-admin-token');
      paths.add(request.url.path);
      if (request.url.path.endsWith('/asset-inventory/assets')) {
        return http.Response(jsonEncode([_asset]), 200);
      }
      if (request.url.path.endsWith('/asset-inventory/stock')) {
        return http.Response(jsonEncode([_stockItem]), 200);
      }
      if (request.url.path.endsWith('/assets/asset-1/services')) {
        return http.Response(jsonEncode([_service]), 200);
      }
      if (request.url.path.endsWith('/stock/item-1/movements')) {
        return http.Response(jsonEncode([_movement]), 200);
      }
      return http.Response('', 404);
    });
    addTearDown(client.close);
    final repository = SocietyAdminAssetInventoryRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    final data = await repository.loadData();
    final services = await repository.loadServices('asset-1');
    final movements = await repository.loadMovements('item-1');

    expect(paths.toSet(), {
      '/api/asset-inventory/assets',
      '/api/asset-inventory/stock',
      '/api/asset-inventory/assets/asset-1/services',
      '/api/asset-inventory/stock/item-1/movements',
    });
    expect(data.assets.single.name, 'Lift');
    expect(data.assets.single.purchaseCostMinor, 12500000);
    expect(data.stockItems.single.balance, 8);
    expect(data.stockItems.single.needsReorder, true);
    expect(services.single.notes, 'Quarterly inspection');
    expect(movements.single.quantity, -2);
  });
}

const _asset = {
  'id': 'asset-1',
  'code': 'A001',
  'name': 'Lift',
  'category': 'Equipment',
  'location': 'Block A',
  'serialNo': 'SERIAL-1',
  'make': 'LiftCo',
  'model': 'L-2',
  'purchaseDate': '2025-01-01',
  'purchaseCostMinor': '12500000',
  'vendorId': null,
  'warrantyExpiresAt': '2027-01-01',
  'condition': 'IN_USE',
  'notes': null,
  'lastServicedOn': '2026-09-01',
  'nextDueOn': '2026-12-01',
  'serviceOverdue': true,
  'warrantyExpired': false,
};

const _stockItem = {
  'id': 'item-1',
  'code': 'I001',
  'name': 'LED bulb',
  'category': 'Electrical',
  'unit': 'pcs',
  'reorderLevel': 10,
  'storeLocation': 'Basement store',
  'notes': null,
  'balance': 8,
  'needsReorder': true,
};

const _service = {
  'id': 'service-1',
  'assetId': 'asset-1',
  'servicedOn': '2026-09-01',
  'vendorId': null,
  'costMinor': '250000',
  'nextDueOn': '2026-12-01',
  'notes': 'Quarterly inspection',
};

const _movement = {
  'id': 'movement-1',
  'stockItemId': 'item-1',
  'kind': 'ISSUE',
  'movedOn': '2026-12-01',
  'quantity': -2,
  'party': 'Block A',
  'vendorId': null,
  'notes': null,
};

class _SessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'society-admin-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'admin-profile',
          role: 'SOCIETY_ADMIN',
          label: 'Society Admin',
          sublabel: 'Society',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
