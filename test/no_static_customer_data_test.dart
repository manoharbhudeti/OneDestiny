import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:one_destiny_customer_app/core/models/booking_model.dart';
import 'package:one_destiny_customer_app/core/models/chat_model.dart';
import 'package:one_destiny_customer_app/core/models/user_profile_model.dart';
import 'package:one_destiny_customer_app/core/models/vendor_detail_models.dart';
import 'package:one_destiny_customer_app/core/models/vendor_model.dart';
import 'package:one_destiny_customer_app/core/repositories/app_repository.dart';
import 'package:one_destiny_customer_app/core/services/location_service.dart';
import 'package:one_destiny_customer_app/core/state/app_state.dart';
import 'package:one_destiny_customer_app/core/widgets/location_picker_sheet.dart';
import 'package:one_destiny_customer_app/core/widgets/luxury_header.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('DB models do not inject static Unsplash image URLs when JSON omits images', () {
    final profile = UserProfileModel.fromJson({});
    final booking = BookingModel.fromJson({});
    final chat = ChatConversationModel.fromJson({});
    final vendor = VendorModel.fromJson({});
    final vendorFull = VendorFullProfile.fromJson({});

    expect(profile.avatarUrl, isEmpty);
    expect(booking.imageUrl, isEmpty);
    expect(chat.avatarUrl, isEmpty);
    expect(vendor.imageUrl, isEmpty);
    expect(vendorFull.imageUrl, isEmpty);
  });

  test('ApiAppRepository and AppState do not populate static flash cards, events, avatars, or notifications',
      () async {
    final repo = ApiAppRepository();
    expect(await repo.getFlashCards(), isEmpty);
    expect(await repo.getEvents(), isEmpty);
    expect(repo.getNotifications(), isEmpty);

    final state = AppState(repository: repo);
    addTearDown(state.dispose);

    await state.loadInitialData();
    expect(state.profile.name, isEmpty);
    expect(state.profile.email, isEmpty);
    expect(state.profile.mobile, isEmpty);
    expect(state.profile.avatarUrl, isEmpty);
    expect(state.notifications, isEmpty);
    expect(state.activeLocation, 'Select location');

    state.resetAuth();
    expect(state.profile.avatarUrl, isEmpty);
    expect(state.notifications, isEmpty);
    expect(state.activeLocation, 'Select location');
  });

  test('LocationService returns null instead of simulated Hyderabad GPS when platform location fails', () async {
    final result = await LocationService.getCurrentLocation();
    expect(result, isNull);
  });

  testWidgets('LuxuryHeader defaults have no static Hyderabad location or stock avatar', (tester) async {
    const header = LuxuryHeader();
    expect(header.location, 'Select location');
    expect(header.avatarUrl, isEmpty);
  });

  testWidgets('LocationPickerBottomSheet does not show hardcoded cities when backend returns none', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LocationPickerBottomSheet(
            currentSelection: 'Select location',
            gpsFetcher: () async => null,
            onLocationSelected: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cities (0)'), findsOneWidget);
    expect(find.text('No cities available yet. Use Current Location (GPS) above.'), findsOneWidget);
    expect(find.text('Hyderabad'), findsNothing);
    expect(find.text('Bengaluru'), findsNothing);
  });
}
