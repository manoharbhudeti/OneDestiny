import 'dart:async';
import 'package:one_destiny_customer_app/core/models/booking_model.dart';
import 'package:one_destiny_customer_app/core/network/api_response.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:one_destiny_customer_app/core/models/flash_card_model.dart';
import 'package:one_destiny_customer_app/core/repositories/app_repository.dart';
import 'package:one_destiny_customer_app/core/state/app_state.dart';
import 'package:one_destiny_customer_app/core/state/app_state_scope.dart';
import 'package:one_destiny_customer_app/core/widgets/add_cards_carousel.dart';
import 'package:one_destiny_customer_app/features/home/views/home_screen.dart';

class _NoOffers extends MockAppRepository {
  @override
  Future<List<FlashCardModel>> getFlashCards() async => [];
}

class _SlowBookings extends _NoOffers {
  final pending = Completer<PagedResponse<BookingModel>>();

  @override
  Future<PagedResponse<BookingModel>> getBookings({int page = 1, String? status}) =>
      pending.future;
}

void main() {
  testWidgets('Home cards stay visible while bookings and Explore load', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final repo = _SlowBookings();
    final state = AppState(repository: repo);
    final theme = ValueNotifier(ThemeMode.light);
    await tester.pumpWidget(AppStateScope(
      appState: state,
      child: MaterialApp(home: HomeScreen(themeModeNotifier: theme)),
    ));
    await tester.pump();
    expect(state.bookingFeed.loading, isTrue);
    expect(find.byType(AddCardsCarousel), findsOneWidget);
    await state.exploreFeed.refresh();
    await tester.pump();
    expect(find.byType(AddCardsCarousel), findsOneWidget);
    repo.pending.complete(const PagedResponse());
    await tester.pump();
    expect(find.byType(AddCardsCarousel), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
    theme.dispose();
  });

  for (final offers in [true, false]) {
    testWidgets('Home shows flash cards with offers = $offers', (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      final state = AppState(repository: offers ? MockAppRepository() : _NoOffers());
      final theme = ValueNotifier(ThemeMode.light);
      await tester.pump();
      await tester.pumpWidget(AppStateScope(
        appState: state,
        child: MaterialApp(home: HomeScreen(themeModeNotifier: theme)),
      ));
      final carousel = tester.widget<AddCardsCarousel>(find.byType(AddCardsCarousel));
      expect(carousel.isVendorShowcase, !offers);
      expect(carousel.cards, isNotEmpty);
      if (offers) {
        final card = state.flashCards.first;
        await tester.tap(find.text(card.title).first);
        await tester.pump();
        expect(state.homeSelectedCategoryId, card.targetCategoryId);
      } else {
        expect(carousel.cards.first.title, state.trendingVendors.first.name);
        expect(find.text('Exclusive Deals'), findsNothing);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
      theme.dispose();
    });
  }
}
