import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:one_destiny_customer_app/core/repositories/app_repository.dart';
import 'package:one_destiny_customer_app/core/state/app_state.dart';
import 'package:one_destiny_customer_app/core/state/app_state_scope.dart';
import 'package:one_destiny_customer_app/core/theme/app_colors.dart';
import 'package:one_destiny_customer_app/core/theme/app_theme.dart';
import 'package:one_destiny_customer_app/core/widgets/image_editor_screen.dart';
import 'package:one_destiny_customer_app/features/profile/views/profile_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('ProfileScreen renders reference sections and preserves interactive controls', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final state = AppState(repository: MockAppRepository());
    addTearDown(state.dispose);

    final themeNotifier = ValueNotifier<ThemeMode>(ThemeMode.light);
    addTearDown(themeNotifier.dispose);

    await tester.pumpWidget(
      AppStateScope(
        appState: state,
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: themeNotifier,
          builder: (_, mode, __) => MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            darkTheme: ThemeData.dark(useMaterial3: true),
            themeMode: mode,
            home: ProfileScreen(themeModeNotifier: themeNotifier),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit'), findsOneWidget);
    expect(find.byIcon(Icons.copy_rounded), findsNothing);
    expect(find.byIcon(Icons.tag_rounded), findsNothing);
    final emailRow = find.ancestor(
      of: find.byIcon(Icons.mail_outline_rounded),
      matching: find.byType(Row),
    );
    expect(find.descendant(of: emailRow.first, matching: find.text('Edit')), findsOneWidget);
    expect(find.text('Edit Location'), findsOneWidget);
    expect(find.text('My Account'), findsOneWidget);
    expect(find.text('Booking & Order History'), findsOneWidget);
    expect(find.text('Push Notifications'), findsOneWidget);
    expect(find.text('Preferences & Settings'), findsOneWidget);
    expect(find.text('Dark Theme'), findsOneWidget);
    expect(find.text('Light mode enabled'), findsOneWidget);
    expect(find.text('Active Sessions & Devices'), findsOneWidget);
    expect(find.text('Help & Policies'), findsOneWidget);
    expect(find.text('About OneDestiny'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Delete Account'), 200);
    expect(find.text('Log Out'), findsOneWidget);
    expect(find.text('Delete Account'), findsOneWidget);

    // Toggle Dark Theme switch
    await tester.scrollUntilVisible(find.text('Dark Theme'), -200);
    final switches = find.byType(Semantics).evaluate().where(
          (e) => (e.widget as Semantics).properties.toggled != null,
        );
    expect(switches.length, 2);

    final darkRow = find.ancestor(
      of: find.text('Dark Theme'),
      matching: find.byType(Row),
    ).first;
    final darkSwitch = find.descendant(
      of: darkRow,
      matching: find.byType(GestureDetector),
    ).first;
    await tester.tap(darkSwitch);
    await tester.pumpAndSettle();

    expect(themeNotifier.value, ThemeMode.dark);
    expect(find.text('Dark mode enabled'), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, AppColors.darkBackground);

    // Verify Edit Profile modal opens and closes
    await tester.drag(find.byType(ListView), const Offset(0, 500));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Edit'));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Profile Details'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // Verify dynamic full-width resizing on wider desktop viewport (900px)
    await tester.binding.setSurfaceSize(const Size(900, 900));
    await tester.pumpAndSettle();
    final listWidth = tester.getSize(find.byType(ListView).first).width;
    expect(listWidth, 900);
    final rowWidth = tester.getSize(find.ancestor(of: find.text('Dark Theme'), matching: find.byType(Row)).first).width;
    expect(rowWidth, greaterThan(800));

    // Verify Booking History modal opens and closes
    await tester.ensureVisible(find.text('Booking & Order History'));
    await tester.tap(find.text('Booking & Order History'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // Verify Choose Photo bottom sheet opens with Gallery & Camera only
    await tester.drag(find.byType(ListView), const Offset(0, 500));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.photo_camera_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Choose Photo'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
  });

  testWidgets('ImageEditorScreen renders Crop Photo reference layout without overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const transparentPngBase64 =
        'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=';

    await tester.pumpWidget(
      MaterialApp(
        home: ImageEditorScreen(
          currentImageUrl: transparentPngBase64,
          onSave: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Crop Photo'), findsOneWidget);
    expect(find.text('Pinch to zoom or drag to position'), findsOneWidget);
    expect(find.text('Save Photo'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    expect(find.byIcon(Icons.rotate_right_rounded), findsOneWidget);
    expect(find.byIcon(Icons.zoom_out_rounded), findsOneWidget);
    expect(find.byIcon(Icons.zoom_in_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.rotate_right_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pumpAndSettle();
  });

  testWidgets('compactFooterBottomInset minimizes gap across device insets', (tester) async {
    Future<double> measureForInset(double bottomInset) async {
      late double result;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(padding: EdgeInsets.only(bottom: bottomInset)),
          child: Builder(
            builder: (context) {
              result = AppTheme.compactFooterBottomInset(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      return result;
    }

    expect(await measureForInset(0), 6.0);
    expect(await measureForInset(24), 12.0);
    expect(await measureForInset(34), 17.0);
    expect(await measureForInset(48), 52.0);
  });
}
