import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_destiny_customer_app/core/models/booking_model.dart';
import 'package:one_destiny_customer_app/core/models/vendor_model.dart';
import 'package:one_destiny_customer_app/core/network/api_response.dart';
import 'package:one_destiny_customer_app/core/repositories/app_repository.dart';
import 'package:one_destiny_customer_app/core/state/app_state.dart';
import 'package:one_destiny_customer_app/core/state/app_state_scope.dart';
import 'package:one_destiny_customer_app/features/bookings/views/booking_detail_screen.dart';

final stale = VendorModel.fromJson({
  'id': 11,
  'businessName': 'Studio',
  'bookingId': 42,
  'bookingStatus': 'Pending'
});
BookingModel row(String status, {int id = 42, int vendor = 11}) =>
    BookingModel.fromJson(
        {'id': id, 'vendorProfileId': vendor, 'statusName': status});

class _Repo extends MockAppRepository {
  List<BookingModel> rows = [row('Pending')];
  bool offline = false;
  bool reject = false;
  Completer<PagedResponse<BookingModel>>? pending;
  @override
  Future<List<VendorModel>> getTrendingVendors(
          {String? city, String? categoryId}) async =>
      [stale];
  @override
  Future<List<VendorModel>> getNearbyVendors(
          {String? city, String? categoryId, String? search}) async =>
      [stale];
  @override
  Future<PagedResponse<BookingModel>> getBookings(
      {int page = 1, String? status}) async {
    if (offline) throw TimeoutException('offline');
    if (pending != null) return pending!.future;
    final data =
        rows.where((b) => status == null || b.status == status).toList();
    return PagedResponse(
        items: data.skip(page - 1).take(1).toList(),
        page: page,
        pageSize: 1,
        totalCount: data.length,
        hasNextPage: page < data.length);
  }

  @override
  Future<ApiResponse<BookingModel>> cancelBooking(int bookingId,
      {String? reason}) async {
    if (reject) return ApiResponse.fail('rejected');
    rows = [row('Cancelled')];
    return ApiResponse(success: true, message: 'ok');
  }
}

void main() {
  testWidgets(
      'server confirmation then deletion overrides stale cards on every list',
      (tester) async {
    final repo = _Repo();
    final state = AppState(repository: repo);
    await tester.pump();
    state.exploreFeed.items = [stale];
    repo.rows = [row('Confirmed')];
    await state.refreshBookings();
    expect(state.filteredExploreVendors.single.bookingStatus, 'CONFIRMED');
    expect(state.filteredTrendingVendors.single.bookingStatus, 'CONFIRMED');
    state.selectBookingStatus('CONFIRMED');
    await tester.pump();
    repo.rows.clear();
    await state.refreshBookings();
    await state.refreshHome();
    expect(state.bookingFeed.items, isEmpty);
    expect(state.bookings, isEmpty);
    expect(state.hasActiveBookingForVendor('11'), isFalse);
    for (final v in [
      state.vendorById('11')!,
      state.filteredExploreVendors.single,
      state.filteredTrendingVendors.single,
      state.nearbyVendors.single,
      state.withBookingStatus(stale)
    ]) {
      expect(v.hasActiveBooking, isFalse);
      expect(v.bookingStatus, isNull);
      expect(v.bookingId, isNull);
    }
    state.dispose();
  });

  testWidgets(
      'active bookings beyond loaded pages survive and refresh preserves pages',
      (tester) async {
    final repo = _Repo()..rows.insert(0, row('Completed', id: 1, vendor: 9));
    final state = AppState(repository: repo);
    await tester.pump();
    expect(state.bookings.length, 1);
    expect(state.hasActiveBookingForVendor('11'), isTrue);
    await state.bookingFeed.next();
    repo.rows.last = row('Confirmed');
    await state.refreshBookings();
    expect(state.bookingFeed.page, 2);
    expect(state.bookings.last.status, 'CONFIRMED');
    repo.offline = true;
    await state.refreshBookings();
    expect(state.bookings.length, 2);
    expect(state.vendorById('11')!.bookingStatus, 'CONFIRMED');
    state.dispose();
  });

  testWidgets(
      'server rejection preserves status and success clears active badge',
      (tester) async {
    final repo = _Repo()..reject = true;
    final state = AppState(repository: repo);
    await tester.pump();
    expect(await state.cancelBooking('42'), isFalse);
    expect(state.vendorById('11')!.hasActiveBooking, isTrue);
    repo.reject = false;
    expect(await state.cancelBooking('42'), isTrue);
    await tester.pump();
    expect(state.bookings.single.status, 'CANCELLED');
    expect(state.vendorById('11')!.hasActiveBooking, isFalse);
    state.dispose();
  });

  testWidgets('late responses cannot resurrect a deleted booking',
      (tester) async {
    final repo = _Repo();
    final state = AppState(repository: repo);
    await tester.pump();
    final slow = Completer<PagedResponse<BookingModel>>();
    repo.pending = slow;
    final first = state.refreshBookings();
    repo.pending = null;
    repo.rows.clear();
    await state.refreshBookings(force: true);
    slow.complete(PagedResponse(items: [row('Pending')]));
    await first;
    expect(state.bookings, isEmpty);
    expect(state.hasActiveBookingForVendor('11'), isFalse);
    state.dispose();
  });

  testWidgets('open detail stops showing deleted booking', (tester) async {
    final repo = _Repo();
    final state = AppState(repository: repo);
    await tester.pump();
    await tester.pumpWidget(AppStateScope(
        appState: state,
        child:
            MaterialApp(home: BookingDetailScreen(booking: repo.rows.single))));
    repo.rows.clear();
    await state.refreshBookings();
    await tester.pump();
    expect(find.text('This booking is no longer available.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
  });
}
