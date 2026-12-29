import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:one_destiny_customer_app/core/models/vendor_model.dart';
import 'package:one_destiny_customer_app/core/network/api_response.dart';
import 'package:one_destiny_customer_app/core/repositories/app_repository.dart';
import 'package:one_destiny_customer_app/core/services/location_service.dart';
import 'package:one_destiny_customer_app/core/state/app_state.dart';
import 'package:one_destiny_customer_app/core/state/app_state_scope.dart';
import 'package:one_destiny_customer_app/core/theme/app_theme.dart';
import 'package:one_destiny_customer_app/core/widgets/custom_search_bar.dart';
import 'package:one_destiny_customer_app/core/widgets/luxury_header.dart';
import 'package:one_destiny_customer_app/features/explore/views/explore_screen.dart';
import 'package:one_destiny_customer_app/features/home/views/home_screen.dart';
import 'package:one_destiny_customer_app/features/search/views/search_overlay_screen.dart';

class _FilteringMockAppRepository extends MockAppRepository {
  @override
  Future<PagedResponse<VendorModel>> searchVendors({
    String? query,
    String? categoryId,
    String? city,
    double? minPrice,
    double? maxPrice,
    String? sortBy,
    int page = 1,
    int pageSize = 20,
  }) async {
    final base = await super.searchVendors(
      query: query,
      categoryId: categoryId,
      city: city,
      minPrice: minPrice,
      maxPrice: maxPrice,
      sortBy: sortBy,
      page: page,
      pageSize: pageSize,
    );
    final q = (query ?? '').trim().toLowerCase();
    final filtered = base.items.where((v) {
      final matchesQ = q.isEmpty ||
          v.name.toLowerCase().contains(q) ||
          v.category.toLowerCase().contains(q);
      final matchesMin = minPrice == null || v.startingPrice >= minPrice;
      final matchesMax = maxPrice == null || v.startingPrice <= maxPrice;
      return matchesQ && matchesMin && matchesMax;
    }).toList();
    return PagedResponse(items: filtered, page: page);
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('AppState.detectCurrentLocationOnLogin updates location non-blockingly and shares in-flight future',
      () async {
    final state = AppState(repository: MockAppRepository());
    addTearDown(state.dispose);

    int calls = 0;
    Future<LocationResult?> fakeGps() async {
      calls++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return const LocationResult(
        latitude: 19.0760,
        longitude: 72.8777,
        formattedAddress: 'Current Location (19.0760°, 72.8777°)',
      );
    }

    final f1 = state.detectCurrentLocationOnLogin(gpsFetcher: fakeGps);
    final f2 = state.detectCurrentLocationOnLogin(gpsFetcher: fakeGps);
    expect(identical(f1, f2), isTrue);

    final result = await f1;
    expect(calls, 1);
    expect(result, isNotNull);
    expect(state.hasSelectedLocation, isTrue);
    expect(state.activeLocation, 'Current Location (19.0760°, 72.8777°)');
  });

  testWidgets('HomeScreen header stays fixed at top during scroll and pull-to-refresh on mobile',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final state = AppState(repository: MockAppRepository());
    addTearDown(state.dispose);
    await state.loadInitialData();

    final themeNotifier = ValueNotifier<ThemeMode>(ThemeMode.light);
    addTearDown(themeNotifier.dispose);

    await tester.pumpWidget(
      AppStateScope(
        appState: state,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              padding: EdgeInsets.only(top: 47.0),
            ),
            child: HomeScreen(themeModeNotifier: themeNotifier),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final headerFinder = find.byType(LuxuryHeader);
    expect(headerFinder, findsOneWidget);
    final initialRect = tester.getRect(headerFinder);
    expect(initialRect.top, 0.0);

    // Pull down below the fixed header (pull-to-refresh gesture)
    await tester.dragFrom(
      Offset(195, initialRect.bottom + 80),
      const Offset(0, 180),
    );
    await tester.pump();
    final duringPullRect = tester.getRect(headerFinder);
    expect(duringPullRect.top, 0.0);
    expect(duringPullRect.bottom, equals(initialRect.bottom));

    await tester.pumpAndSettle();

    // Scroll body upward
    await tester.dragFrom(
      Offset(195, initialRect.bottom + 180),
      const Offset(0, -320),
    );
    await tester.pumpAndSettle();
    final afterScrollRect = tester.getRect(headerFinder);
    expect(afterScrollRect.top, 0.0);
    expect(afterScrollRect.bottom, equals(initialRect.bottom));
  });

  testWidgets(
      'HomeScreen keeps search focus, preserves filters, keeps results positioned above keyboard, and blurs on Done',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final state = AppState(repository: MockAppRepository());
    addTearDown(state.dispose);
    await state.loadInitialData();

    final themeNotifier = ValueNotifier<ThemeMode>(ThemeMode.dark);
    addTearDown(themeNotifier.dispose);

    double keyboardBottom = 0;

    Widget buildWithKeyboard(double bottomInset) {
      return AppStateScope(
        appState: state,
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(390, 844),
              viewInsets: EdgeInsets.only(bottom: bottomInset),
            ),
            child: HomeScreen(themeModeNotifier: themeNotifier),
          ),
        ),
      );
    }

    await tester.pumpWidget(buildWithKeyboard(keyboardBottom));
    await tester.pumpAndSettle();

    // Apply price filter first
    state.applyHomeFilters(minPrice: 10000, maxPrice: 300000, sortBy: 'price_low_high');
    await tester.pumpAndSettle();

    final searchBarTopBefore = tester.getTopLeft(find.byType(CustomSearchBar)).dy;
    final vendorsHeaderTopWithFilter = tester.getTopLeft(find.text('Top Vendors')).dy;

    // Simulate soft keyboard inset (300px) and verify HomeScreen layout remains stable
    await tester.pumpWidget(buildWithKeyboard(300));
    await tester.pumpAndSettle();

    expect(state.isHomeFilterActive, isTrue);
    expect(state.homeMinPrice, 10000);
    expect(state.homeSortBy, 'price_low_high');

    // Search bar and results do NOT shift downward when keyboard opens
    final searchBarTopWithKeyboard = tester.getTopLeft(find.byType(CustomSearchBar)).dy;
    final vendorsHeaderTopWithKeyboard = tester.getTopLeft(find.text('Top Vendors')).dy;
    expect(searchBarTopWithKeyboard, equals(searchBarTopBefore));
    expect(vendorsHeaderTopWithKeyboard, equals(vendorsHeaderTopWithFilter));
    // And results sit in the upper region well above a 300px keyboard (bottom > 544)
    expect(vendorsHeaderTopWithKeyboard, lessThan(260));

    // Tap search bar to open blurred Search Overlay and type while preserving filters
    await tester.tap(find.byType(CustomSearchBar));
    await tester.pumpAndSettle();

    final overlayTextField = find.byType(TextField).last;
    await tester.enterText(overlayTextField, 'Studio');
    await tester.pumpAndSettle();

    final EditableText editable = tester.widget<EditableText>(
      find.descendant(of: overlayTextField, matching: find.byType(EditableText)),
    );
    expect(editable.focusNode.hasFocus, isTrue);
    expect(state.isHomeFilterActive, isTrue);

    // Press Search action on mobile keyboard -> blurs & closes keyboard
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(editable.focusNode.hasFocus, isFalse);

    // Close Search Overlay back to HomeScreen; results & filters remain intact
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    await tester.pumpWidget(buildWithKeyboard(0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Top Vendors')).dy, equals(vendorsHeaderTopWithKeyboard));
  });

  testWidgets(
      'ExploreScreen keeps search results top-aligned with filters & keyboard and blurs on Done',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final state = AppState(repository: _FilteringMockAppRepository());
    addTearDown(state.dispose);
    await state.loadInitialData();

    Widget buildExplore(double bottomInset) {
      return AppStateScope(
        appState: state,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(390, 844),
              viewInsets: EdgeInsets.only(bottom: bottomInset),
            ),
            child: const ExploreScreen(),
          ),
        ),
      );
    }

    await tester.pumpWidget(buildExplore(0));
    await tester.pumpAndSettle();

    // Apply filters and verify search + keyboard keep results stable
    state.applyExploreFilters(minPrice: 5000, maxPrice: 250000, sortBy: 'popular');
    await tester.pumpAndSettle();

    final searchBarTopInitial = tester.getTopLeft(find.byType(CustomSearchBar)).dy;
    await tester.pumpWidget(buildExplore(300));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(CustomSearchBar)).dy, equals(searchBarTopInitial));

    // Open Search Overlay from ExploreScreen
    await tester.tap(find.byType(CustomSearchBar));
    await tester.pumpAndSettle();

    final overlayTextField = find.byType(TextField).last;
    await tester.enterText(overlayTextField, 'no_such_vendor_xyz');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    final EditableText editable = tester.widget<EditableText>(
      find.descendant(of: overlayTextField, matching: find.byType(EditableText)),
    );
    expect(editable.focusNode.hasFocus, isTrue);
    expect(state.isExploreFilterActive, isTrue);

    // Even when empty search results show with 300px keyboard, widget is top-aligned cleanly
    final noResultsFinder = find.descendant(
      of: find.byType(SearchOverlayScreen),
      matching: find.text('No Vendors Found'),
    );
    expect(noResultsFinder, findsOneWidget);
    expect(tester.getTopLeft(noResultsFinder).dy, lessThan(420));

    // Done / Enter closes keyboard by blurring focus
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(editable.focusNode.hasFocus, isFalse);

    // Close overlay back to ExploreScreen; No Vendors Found remains top-aligned
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('No Vendors Found'), findsOneWidget);
    expect(tester.getTopLeft(find.text('No Vendors Found')).dy, lessThan(420));
  });
}
