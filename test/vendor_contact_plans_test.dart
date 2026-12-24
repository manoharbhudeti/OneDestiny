import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_destiny_customer_app/core/models/vendor_detail_models.dart';
import 'package:one_destiny_customer_app/core/models/vendor_model.dart';
import 'package:one_destiny_customer_app/core/repositories/app_repository.dart';
import 'package:one_destiny_customer_app/core/services/vendor_whatsapp.dart';
import 'package:one_destiny_customer_app/core/state/app_state.dart';
import 'package:one_destiny_customer_app/core/state/app_state_scope.dart';
import 'package:one_destiny_customer_app/features/vendor_detail/views/vendor_detail_screen.dart';

class _VendorRepository extends MockAppRepository {
  @override
  Future<List<VendorServiceItem>> getVendorServices(int vendorId) async {
    expect(vendorId, 42);
    return [
      VendorServiceItem.fromJson({
        'name': 'Photography',
        'packages': [
          {
            'name': 'Wedding day',
            'tier': 'Gold',
            'price': 25000,
            'includedItems': '["Album","Prints"]',
          },
        ],
      }),
    ];
  }

  @override
  Future<List<VendorPortfolioItem>> getVendorPortfolio(int vendorId) async {
    expect(vendorId, 42);
    return [];
  }
}

void main() {
  test('WhatsApp uses international digits and handles hidden numbers', () {
    expect(vendorWhatsAppUri('098765 43210').toString(),
        'https://wa.me/919876543210');
    expect(vendorWhatsAppUri('+44 7700 900123')?.path, '/447700900123');
    expect(vendorWhatsAppUri(null), isNull);
    expect(vendorWhatsAppUri('invalid'), isNull);
  });

  testWidgets('vendor page shows published plans and no sample albums',
      (tester) async {
    final state = AppState(repository: _VendorRepository());
    addTearDown(state.dispose);
    await tester.pumpWidget(AppStateScope(
      appState: state,
      child: MaterialApp(
        home: VendorDetailScreen(
          vendor: VendorModel.fromJson({'id': 42, 'businessName': 'Studio'}),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('Customer Reviews'), findsNothing);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    expect(find.text('Wedding day · Gold'), findsOneWidget);
    expect(find.text('₹25000'), findsOneWidget);
    expect(find.textContaining('• Prints'), findsOneWidget);
    expect(find.textContaining("hasn't published portfolio"), findsOneWidget);
  });
}
