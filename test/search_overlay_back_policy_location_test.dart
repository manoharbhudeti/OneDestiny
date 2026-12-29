import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:one_destiny_customer_app/core/repositories/app_repository.dart';
import 'package:one_destiny_customer_app/core/state/app_state.dart';
import 'package:one_destiny_customer_app/core/state/app_state_scope.dart';
import 'package:one_destiny_customer_app/core/theme/app_colors.dart';
import 'package:one_destiny_customer_app/core/theme/app_theme.dart';
import 'package:one_destiny_customer_app/core/widgets/custom_search_bar.dart';
import 'package:one_destiny_customer_app/core/widgets/location_feedback.dart';
import 'package:one_destiny_customer_app/features/help_policies/views/help_policies_screen.dart';
import 'package:one_destiny_customer_app/features/main/views/main_navigation_screen.dart';
import 'package:one_destiny_customer_app/features/profile/views/profile_screen.dart';
import 'package:one_destiny_customer_app/features/search/views/search_overlay_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
      'Change 1: Blurred SearchOverlay opens on Search tap, autofocuses, filters dynamically, blurs on Done, and supports Dark/Light modes',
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
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: themeNotifier,
          builder: (context, mode, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: mode,
            home: MainNavigationScreen(themeModeNotifier: themeNotifier),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Search bar on HomeScreen -> launches blurred SearchOverlayScreen
    await tester.tap(find.byType(CustomSearchBar));
    await tester.pumpAndSettle();

    expect(find.byType(SearchOverlayScreen), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('Sorted by Popularity'), findsOneWidget);
    expect(find.textContaining('results available'), findsOneWidget);

    final EditableText editable = tester.widget<EditableText>(
      find.descendant(
        of: find.byType(SearchOverlayScreen),
        matching: find.byType(EditableText),
      ),
    );
    expect(editable.focusNode.hasFocus, isTrue);

    // Dynamic search while typing using an existing vendor name
    final targetVendorName = state.trendingVendors.first.name;
    final queryToken = targetVendorName.split(' ').first;
    await tester.enterText(
      find.descendant(
        of: find.byType(SearchOverlayScreen),
        matching: find.byType(TextField),
      ),
      queryToken,
    );
    await tester.pumpAndSettle();
    expect(editable.focusNode.hasFocus, isTrue);
    expect(state.filteredTrendingVendors.length, greaterThanOrEqualTo(1));
    expect(find.text(targetVendorName), findsWidgets);

    // Toggle Dark Mode while SearchOverlay is open (renders without errors)
    themeNotifier.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    expect(find.byType(SearchOverlayScreen), findsOneWidget);

    // Done/Search blurs input and closes keyboard while keeping results visible
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(editable.focusNode.hasFocus, isFalse);
    expect(find.byType(SearchOverlayScreen), findsOneWidget);

    // Close overlay via Back icon -> returns without losing query
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(SearchOverlayScreen), findsNothing);
    expect(state.homeSearchQuery, queryToken);
  });

  testWidgets(
      'Change 2: Android Back closes open overlay/dialog first, then navigates secondary tabs back to Home without exiting app',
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
          home: MainNavigationScreen(
            themeModeNotifier: themeNotifier,
            initialIndex: 1, // Explore tab
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Explore Vendors'), findsOneWidget);

    // Open SearchOverlay over Explore tab, then trigger Android system Back
    await tester.tap(find.byType(CustomSearchBar));
    await tester.pumpAndSettle();
    expect(find.byType(SearchOverlayScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    // First Back closes SearchOverlay, staying on Explore tab
    expect(find.byType(SearchOverlayScreen), findsNothing);
    expect(find.text('Explore Vendors'), findsOneWidget);

    // Second Back from secondary Explore tab switches to Home tab (does not pop MainNavigationScreen)
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MainNavigationScreen), findsOneWidget);
    expect(find.text('Top Vendors'), findsOneWidget);
  });

  testWidgets(
      'Issue 1: Returning from Help & Policies to Settings does not crash or auto-open the mobile keyboard',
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
          home: MainNavigationScreen(themeModeNotifier: themeNotifier),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open Search on Home so a kept-alive EditableText once held focus, then close overlay
    await tester.tap(find.byType(CustomSearchBar));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    // Switch to Profile / Settings tab
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Help & Policies'), findsOneWidget);

    // Scroll Settings list cleanly into view and open Policy page
    final profileScrollable = find.descendant(
      of: find.byType(ProfileScreen),
      matching: find.byType(Scrollable),
    );
    await tester.drag(profileScrollable.first, const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Help & Policies'));
    await tester.pumpAndSettle();
    expect(find.byType(HelpPoliciesScreen), findsOneWidget);

    // Switch tabs inside Policy page cleanly without offscreen hit-test warnings and navigate back
    await tester.drag(find.byType(TabBar), const Offset(-120, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancellation Policy'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    // Returns cleanly to Settings with zero focused text field (keyboard does not open)
    expect(find.byType(HelpPoliciesScreen), findsNothing);
    expect(find.text('Preferences & Settings'), findsOneWidget);
    expect(FocusManager.instance.primaryFocus?.context?.widget is EditableText, isFalse);
  });

  testWidgets(
      'Issue 2: Location confirmation SnackBar is red in Light Mode, black/gold in Dark Mode, and updates immediately on theme toggle',
      (tester) async {
    final themeNotifier = ValueNotifier<ThemeMode>(ThemeMode.light);
    addTearDown(themeNotifier.dispose);

    await tester.pumpWidget(
      ValueListenableBuilder<ThemeMode>(
        valueListenable: themeNotifier,
        builder: (context, mode, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showLocationUpdatedSnackBar(
                  ctx,
                  icon: Icons.my_location_rounded,
                  message: 'Location updated to Hyderabad',
                ),
                child: const Text('Show Location Msg'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show Location Msg'));
    await tester.pumpAndSettle();

    Container findSnackContainer() {
      final textFinder = find.text('Location updated to Hyderabad');
      return tester.widget<Container>(
        find.ancestor(of: textFinder, matching: find.byType(Container)).first,
      );
    }

    // Light Mode: existing burgundy/red background and white text
    final lightContainer = findSnackContainer();
    final lightDeco = lightContainer.decoration as BoxDecoration;
    expect(lightDeco.color, AppColors.darkPrimaryBurgundy);
    final lightText = tester.widget<Text>(find.text('Location updated to Hyderabad'));
    expect(lightText.style?.color, Colors.white);

    // Toggle directly to Dark Mode while SnackBar is visible -> updates immediately
    themeNotifier.value = ThemeMode.dark;
    await tester.pumpAndSettle();

    final darkContainer = findSnackContainer();
    final darkDeco = darkContainer.decoration as BoxDecoration;
    expect(darkDeco.color, Colors.black);
    expect(darkDeco.border, isNotNull);
    expect((darkDeco.border as Border).top.color, AppColors.accentGold);
    final darkText = tester.widget<Text>(find.text('Location updated to Hyderabad'));
    expect(darkText.style?.color, AppColors.accentGold);

    // SnackBar uses 2-second duration and dismisses cleanly after 2 seconds
    final snack = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snack.duration, const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Location updated to Hyderabad'), findsNothing);
  });
}
