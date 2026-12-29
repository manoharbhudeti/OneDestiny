import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:one_destiny_customer_app/core/repositories/app_repository.dart';
import 'package:one_destiny_customer_app/core/services/location_service.dart';
import 'package:one_destiny_customer_app/core/state/app_state.dart';
import 'package:one_destiny_customer_app/core/state/app_state_scope.dart';
import 'package:one_destiny_customer_app/core/widgets/location_picker_sheet.dart';
import 'package:one_destiny_customer_app/features/auth/views/login_screen.dart';
import 'package:one_destiny_customer_app/features/main/views/main_navigation_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('AppState tracks first-login location prompt and coordinates once', () async {
    final state = AppState(repository: MockAppRepository());
    addTearDown(state.dispose);

    expect(state.hasSelectedLocation, isFalse);
    expect(state.consumeFirstLoginLocationPrompt(), isFalse);

    state.requestFirstLoginLocationPrompt();
    expect(state.consumeFirstLoginLocationPrompt(), isTrue);
    // Consuming a second time returns false so popup only triggers once
    expect(state.consumeFirstLoginLocationPrompt(), isFalse);

    await state.updateLocation(
      const LocationResult(
        latitude: 17.4401,
        longitude: 78.3489,
        formattedAddress: 'Current Location (17.4401°, 78.3489°)',
      ),
    );
    expect(state.hasSelectedLocation, isTrue);
    expect(state.activeLatitude, 17.4401);
    expect(state.activeLongitude, 78.3489);

    state.requestFirstLoginLocationPrompt();
    expect(state.consumeFirstLoginLocationPrompt(), isFalse);
  });

  testWidgets('LocationPickerBottomSheet auto-fetches GPS coordinates when autoDetectCurrentLocation is true',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    LocationResult? captured;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LocationPickerBottomSheet(
            currentSelection: 'Select location',
            autoDetectCurrentLocation: true,
            gpsFetcher: () async => const LocationResult(
              latitude: 12.9716,
              longitude: 77.5946,
              formattedAddress: 'Current Location (12.9716°, 77.5946°)',
            ),
            onLocationSelected: (result) {
              captured = result;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Select Event Location'), findsOneWidget);
    expect(find.text('Current Location Detected (Tap to Confirm)'), findsOneWidget);
    expect(find.text('Lat: 12.9716°, Lng: 77.5946°'), findsOneWidget);
    expect(captured, isNotNull);
    expect(captured!.latitude, 12.9716);
    expect(captured!.longitude, 77.5946);
  });

  testWidgets('LocationPickerBottomSheet handles denied permission gracefully on auto-detect',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    LocationResult? captured;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LocationPickerBottomSheet(
            currentSelection: 'Select location',
            autoDetectCurrentLocation: true,
            gpsFetcher: () async => null,
            onLocationSelected: (result) {
              captured = result;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Use Current Location (GPS)'), findsOneWidget);
    expect(find.text('Location permission unavailable. Select a city below.'), findsOneWidget);
    expect(captured, isNull);
  });

  testWidgets(
      'MainNavigationScreen shows location loader on login, closes popup automatically once fetched, and updates header immediately',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final gpsCompleter = Completer<LocationResult?>();
    final state = AppState(repository: MockAppRepository());
    addTearDown(state.dispose);
    state.requestFirstLoginLocationPrompt();

    final themeNotifier = ValueNotifier<ThemeMode>(ThemeMode.light);
    addTearDown(themeNotifier.dispose);

    await tester.pumpWidget(
      AppStateScope(
        appState: state,
        child: MaterialApp(
          home: MainNavigationScreen(
            themeModeNotifier: themeNotifier,
            firstLoginGpsFetcher: () => gpsCompleter.future,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Popup and loading state appear while GPS fetch is in progress
    expect(find.text('Select Event Location'), findsOneWidget);
    expect(find.text('Fetching GPS Coordinates...'), findsOneWidget);

    // Complete location fetch
    gpsCompleter.complete(
      const LocationResult(
        latitude: 17.385044,
        longitude: 78.486671,
        formattedAddress: 'Current Location (17.3850°, 78.4867°)',
      ),
    );
    await tester.pumpAndSettle();

    // Popup auto-closes and header updates immediately without page refresh
    expect(find.text('Select Event Location'), findsNothing);
    expect(state.hasSelectedLocation, isTrue);
    expect(state.activeLatitude, 17.385044);
    expect(state.activeLongitude, 78.486671);
    expect(find.text('Current Location (17.3850°, 78.4867°)'), findsOneWidget);
  });

  testWidgets('LoginScreen requires login and has no Continue as Guest option',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final themeNotifier = ValueNotifier<ThemeMode>(ThemeMode.light);
    addTearDown(themeNotifier.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(themeModeNotifier: themeNotifier),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Continue as Guest →'), findsNothing);
    expect(find.textContaining('Guest'), findsNothing);
  });
}
