import 'dart:typed_data';
import 'dart:async';

import '../network/api_response.dart';
import 'page_feed.dart';
import '../ui_states/utils/error_message_mapper.dart';
import 'package:flutter/material.dart';

import '../models/booking_model.dart';
import '../models/category_model.dart';
import '../models/chat_model.dart';
import '../models/event_model.dart';
import '../models/flash_card_model.dart';
import '../models/help_policy_model.dart';
import '../models/notification_model.dart';
import '../models/service_model.dart';
import '../models/user_profile_model.dart';
import '../models/vendor_detail_models.dart';
import '../models/vendor_model.dart';
import '../repositories/app_repository.dart';
import '../services/location_service.dart';

class AppState extends ChangeNotifier {
  AppState({AppRepository? repository}) : _repository = repository ?? ApiAppRepository() {
    _categories = [];
    _popularServices = [];
    _nearbyVendors = [];
    _trendingVendors = [];
    _profile = const UserProfileModel(
      name: '',
      mobile: '',
      email: '',
      avatarUrl: '',
      notificationsEnabled: true,
    );
    _bookings = [];
    _conversations = [];
    _notifications = _repository.getNotifications();
    _faqs = _repository.getFaqs();
    _cancellationTiers = _repository.getCancellationTiers();
    _policySections = _repository.getPolicySections();

    // Trigger initial async data fetch from backend
    loadInitialData();
  }

  final AppRepository _repository;

  List<FlashCardModel> _flashCards = [];
  List<EventModel> _events = [];
  List<CategoryModel> _categories = [];
  List<ServiceModel> _popularServices = [];
  List<VendorModel> _nearbyVendors = [];
  List<VendorModel> _trendingVendors = [];
  UserProfileModel _profile = const UserProfileModel(
    name: '',
    mobile: '',
    email: '',
    avatarUrl: '',
    notificationsEnabled: true,
  );
  late final _allBookings = PageFeed<BookingModel>(
    (page) => _repository.getBookings(page: page), (b) => b.id, notifyListeners,
  );
  String? _bookingStatus;
  String get bookingStatus => _bookingStatus ?? 'ALL';
  late final _statusBookings = PageFeed<BookingModel>(
    (page) => _repository.getBookings(page: page, status: _bookingStatus),
    (b) => b.id, notifyListeners,
  );
  PageFeed<BookingModel> get bookingFeed =>
      _bookingStatus == null ? _allBookings : _statusBookings;
  List<BookingModel> get _bookings => _allBookings.items;
  set _bookings(List<BookingModel> value) => _allBookings.items = value;
  List<ChatConversationModel> _conversations = [];
  List<NotificationModel> _notifications = [];
  List<FaqItem> _faqs = [];
  List<CancellationTier> _cancellationTiers = [];
  List<PolicySection> _policySections = [];
  final Map<String, List<ChatMessageModel>> _messagesByConversation = {};
  final Set<String> _loadingMessageThreads = {};

  bool _isLoadingInitial = true;
  bool _isLoadingVendors = false;
  bool _isLoadingChat = false;

  String? _vendorsError;
  String? _chatError;

  String _homeSelectedCategoryId = 'all';
  String _homeSearchQuery = '';
  String _exploreSelectedCategory = 'All';
  String _exploreSearchQuery = '';
  String _chatSearchQuery = '';
  bool _locationSelected = false;
  bool _pendingFirstLoginLocationPrompt = false;
  String _activeLocation = 'Select location';
  double? _activeLatitude;
  double? _activeLongitude;

  // Home Filter Parameters
  double _homeMinPrice = 0.0;
  double _homeMaxPrice = 500000.0;
  String _homeSortBy = 'popular';
  DateTime? _homeSelectedDate;

  // Explore Filter Parameters
  double _exploreMinPrice = 0.0;
  double _exploreMaxPrice = 500000.0;
  String _exploreSortBy = 'popular';
  DateTime? _exploreSelectedDate;

  List<FlashCardModel> get flashCards => List.unmodifiable(_flashCards);
  List<EventModel> get events => List.unmodifiable(_events);
  List<CategoryModel> get categories => List.unmodifiable(_categories);
  List<ServiceModel> get popularServices => List.unmodifiable(_popularServices);
  List<VendorModel> get nearbyVendors => List.unmodifiable(_nearbyVendors.map(withBookingStatus));
  List<VendorModel> get trendingVendors => List.unmodifiable(_trendingVendors.map(withBookingStatus));
  List<BookingModel> get bookings => List.unmodifiable(_bookings);
  UserProfileModel get profile => _profile;
  String get activeLocation => _activeLocation;
  double? get activeLatitude => _activeLatitude;
  double? get activeLongitude => _activeLongitude;
  bool get hasSelectedLocation =>
      _locationSelected ||
      (_profile.location.trim().isNotEmpty &&
          _profile.location.trim().toLowerCase() != 'select location');
  int get conversationCount => _conversations.length;
  bool get isLoadingInitial => _isLoadingInitial;
  bool get isLoadingVendors => _isLoadingVendors;
  bool get isLoadingChat => _isLoadingChat;
  String? get vendorsError => _vendorsError;
  String? get chatError => _chatError;

  void clearVendorsError() {
    _vendorsError = null;
    notifyListeners();
  }

  void clearChatError() {
    _chatError = null;
    notifyListeners();
  }

  List<NotificationModel> get notifications => List.unmodifiable(_notifications);
  int get unreadNotificationCount => _notifications.where((n) => !n.isRead).length;
  int get unreadChatCount => _conversations.fold<int>(0, (sum, item) => sum + item.unreadCount);

  List<FaqItem> get faqs => List.unmodifiable(_faqs);
  List<CancellationTier> get cancellationTiers => List.unmodifiable(_cancellationTiers);
  List<PolicySection> get policySections => List.unmodifiable(_policySections);

  void markNotificationAsRead(String notificationId) {
    _notifications = _notifications.map((n) {
      if (n.id == notificationId) {
        return n.copyWith(isRead: true);
      }
      return n;
    }).toList(growable: false);
    notifyListeners();
  }

  void markAllNotificationsAsRead() {
    _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList(growable: false);
    notifyListeners();
  }

  String get greeting {
    if (_profile.name.isNotEmpty && _profile.name != 'User') {
      return 'Hello, ${_profile.name}';
    }
    return 'OneDestiny';
  }
  String get homeSearchQuery => _homeSearchQuery;
  String get exploreSearchQuery => _exploreSearchQuery;
  String get homeSelectedCategoryId => _homeSelectedCategoryId;
  String get exploreSelectedCategory => _exploreSelectedCategory;

  // Home filter getters
  DateTime? get homeSelectedDate => _homeSelectedDate;
  double get homeMinPrice => _homeMinPrice;
  double get homeMaxPrice => _homeMaxPrice;
  String get homeSortBy => _homeSortBy;
  bool get isHomeFilterActive =>
      _homeMinPrice > 0 ||
      _homeMaxPrice < 500000 ||
      _homeSortBy != 'popular' ||
      _homeSelectedDate != null;

  // Explore filter getters
  DateTime? get exploreSelectedDate => _exploreSelectedDate;
  double get exploreMinPrice => _exploreMinPrice;
  double get exploreMaxPrice => _exploreMaxPrice;
  String get exploreSortBy => _exploreSortBy;
  bool get isExploreFilterActive =>
      _exploreMinPrice > 0 ||
      _exploreMaxPrice < 500000 ||
      _exploreSortBy != 'popular' ||
      _exploreSelectedDate != null;

  List<VendorModel> get allVendors {
    final map = <String, VendorModel>{};
    for (final v in _trendingVendors) {
      map[v.id] = v;
    }
    for (final v in _nearbyVendors) {
      map[v.id] = v;
    }
    for (final v in exploreFeed.items) {
      map[v.id] = v;
    }
    return map.values.map(withBookingStatus).toList();
  }

  List<VendorModel> get favoriteVendors =>
      allVendors.where((vendor) => vendor.isFavorite).toList(growable: false);

  List<VendorModel> get filteredTrendingVendors {
    final source = _trendingVendors.isNotEmpty ? trendingVendors : allVendors;
    final list = source.where((vendor) {
      final matchesQuery = _matchesQuery(vendor, _homeSearchQuery);
      final matchesCat = _matchesCategoryId(vendor, _homeSelectedCategoryId);
      final matchesPrice = vendor.startingPrice >= _homeMinPrice && vendor.startingPrice <= _homeMaxPrice;
      final matchesDate = vendor.isAvailableOnDate(_homeSelectedDate);
      return matchesQuery && matchesCat && matchesPrice && matchesDate;
    }).toList();

    if (_homeSortBy == 'price_low_high') {
      list.sort((a, b) => a.startingPrice.compareTo(b.startingPrice));
    } else if (_homeSortBy == 'price_high_low') {
      list.sort((a, b) => b.startingPrice.compareTo(a.startingPrice));
    }
    return List.unmodifiable(list);
  }

  Timer? _searchTimer;
  late final exploreFeed = PageFeed<VendorModel>(
    (page) => _repository.searchVendors(
      query: _exploreSearchQuery,
      categoryId: _categories.where((c) => c.title == _exploreSelectedCategory).firstOrNull?.id,
      minPrice: _exploreMinPrice,
      maxPrice: _exploreMaxPrice,
      sortBy: _exploreSortBy,
      page: page,
    ),
    (v) => v.id,
    notifyListeners,
  );

  List<VendorModel> get filteredExploreVendors => exploreFeed.items
      .map(withBookingStatus)
      .where((v) => v.isAvailableOnDate(_exploreSelectedDate))
      .toList();

  void _reloadExplore({bool debounce = false}) {
    _searchTimer?.cancel();
    if (debounce) {
      exploreFeed.reset();
      _searchTimer = Timer(const Duration(milliseconds: 300), exploreFeed.next);
      notifyListeners();
    } else {
      exploreFeed.refresh();
    }
  }

  @override
  void dispose() {
    _bookingRevision++;
    _confirmedRevision = 0;
    _bookingSync = null;
    _activeByVendor = null;
    _homeRevision++;
    _searchTimer?.cancel();
    exploreFeed.reset();
    _allBookings.reset();
    _statusBookings.reset();
    super.dispose();
  }

  int _avatarRevision = 0;

  // A slow profile request can finish after a newer photo has been uploaded.
  void _applyProfile(UserProfileModel profile, int revision) {
    if (revision == _avatarRevision) {
      _profile = profile;
      return;
    }
    _profile = profile.copyWith(avatarUrl: _profile.avatarUrl);
  }

  Future<void> loadInitialData() async {
    _isLoadingInitial = true;
    notifyListeners();

    try {
      // Home cards should not wait for bookings, profile or Explore.
      await Future.wait<void>([
        refreshHome(),
        _repository.getCategories().then((items) { _categories = items; }),
        _repository.getFlashCards().then((items) {
          _flashCards = items;
          if (items.isNotEmpty) notifyListeners();
        }),
        _repository.getEvents().then((items) { _events = items; }),
        _repository.getPopularServices().then((items) { _popularServices = items; }),
        refreshProfile(),
        refreshBookings(),
      ]);
    } catch (e) {
      debugPrint('[AppState loadInitialData Error] $e');
    } finally {
      _isLoadingInitial = false;
      notifyListeners();
    }
  }

  int _homeRevision = 0;

  Future<void> refreshHome() async {
    final revision = ++_homeRevision;
    _isLoadingVendors = true;
    _vendorsError = null;
    notifyListeners();

    Future<void> load(Future<List<VendorModel>> Function() fetch,
        void Function(List<VendorModel>) apply) async {
      try {
        final items = await fetch();
        if (revision != _homeRevision) return;
        apply(items);
        notifyListeners();
      } catch (e) {
        if (revision == _homeRevision) _vendorsError = ErrorMessageMapper.map(e);
      }
    }

    await Future.wait([
      load(() => _repository.getTrendingVendors(), (items) => _trendingVendors = items),
      load(() => _repository.getNearbyVendors(), (items) => _nearbyVendors = items),
    ]);
    if (revision != _homeRevision) return;
    if (_trendingVendors.isNotEmpty || _nearbyVendors.isNotEmpty) _vendorsError = null;
    _isLoadingVendors = false;
    notifyListeners();
  }

  void selectBookingStatus(String status) {
    if (status == bookingStatus) return;
    _statusBookings.reset();
    _bookingStatus = status == 'ALL' ? null : status;
    if (_bookingStatus == null) _allBookings.reset();
    refreshBookings(force: true);
  }

  int _bookingRevision = 0;
  Future<void>? _bookingSync;
  Map<String, BookingModel>? _activeByVendor;
  static const _activeStatuses = {'PENDING', 'CONFIRMED', 'TENTATIVE', 'REQUESTED'};

  // Do not infer a deletion from a missing row on just the first page.
  Future<List<BookingModel>> _activePages(String status, int revision) async {
    if (_bookingStatus == status && _statusBookings.page > 0 &&
        !_statusBookings.hasMore && !_statusBookings.loading && _statusBookings.error == null) {
      return _statusBookings.items;
    }
    final rows = <BookingModel>[];
    for (var page = 1; revision == _bookingRevision; page++) {
      final result = await _repository.getBookings(page: page, status: status);
      if (result.page != page) throw StateError('Unexpected booking page');
      rows.addAll(result.items);
      if (!result.hasNextPage) break;
    }
    return rows;
  }

  Future<void> refreshBookings({bool force = false}) {
    if (!force && _bookingSync != null) return _bookingSync!;
    final revision = ++_bookingRevision;
    return _bookingSync = _syncBookings(revision).whenComplete(() {
      if (revision == _bookingRevision) _bookingSync = null;
    });
  }

  Future<void> _syncBookings(int revision) async {
    await Future.wait([
      _allBookings.revalidate(),
      if (_bookingStatus != null) _statusBookings.revalidate(),
    ]);
    if (revision != _bookingRevision || _allBookings.error != null) return;
    // A complete unfiltered history is authoritative even if the filter failed.
    if (!_allBookings.hasMore && _bookingStatus != null && _statusBookings.error != null) {
      _statusBookings.items = _bookings.where((b) => b.status == _bookingStatus).toList();
      _statusBookings.page = 1;
      _statusBookings.hasMore = false;
      _statusBookings.error = null;
    }
    Iterable<BookingModel> rows = _bookings;
    if (_allBookings.hasMore) {
      try {
        final pages = await Future.wait([
          for (final status in ['PENDING', 'CONFIRMED', 'TENTATIVE'])
            _activePages(status, revision),
        ]);
        if (revision != _bookingRevision) return;
        rows = pages.expand((page) => page);
      } catch (e) {
        debugPrint('Could not refresh active booking statuses: $e');
        return;
      }
    }
    final active = <String, BookingModel>{};
    for (final booking in rows) {
      if (!_activeStatuses.contains(booking.status)) continue;
      final previous = active[booking.vendorId];
      if (previous == null || (int.tryParse(booking.id) ?? 0) >
          (int.tryParse(previous.id) ?? 0)) {
        active[booking.vendorId] = booking;
      }
    }
    _activeByVendor = active;
    _confirmedRevision = revision;
    notifyListeners();
  }

  VendorModel withBookingStatus(VendorModel vendor) {
    final active = getActiveBookingForVendor(vendor.id);
    if (active == null) {
      return _activeByVendor != null && vendor.hasActiveBooking
          ? vendor.copyWith(clearBooking: true)
          : vendor;
    }
    return vendor.copyWith(
      bookingId: int.tryParse(active.id),
      bookingStatus: active.status,
      hasActiveBooking: true,
    );
  }

  BookingModel? bookingById(String id) => [
    ..._bookings, ...?_activeByVendor?.values, ..._statusBookings.items,
  ].where((b) => b.id == id).firstOrNull;

  int get bookingRevision => _confirmedRevision;
  int _confirmedRevision = 0;
  Future<BookingModel?> fetchBookingDetail(int id) => _repository.getBookingDetail(id);

  bool get hasCompleteBookingHistory => _allBookings.page > 0 &&
      !_allBookings.hasMore && _allBookings.error == null;

  Future<void> refreshConversations({bool silent = false}) async {
    if (!silent) {
      _isLoadingChat = true;
      _chatError = null;
      notifyListeners();
    }
    try {
      final remote = await _repository.getConversations();
      _conversations = _mergeUnsentThreads(remote);
      _chatError = null;
    } catch (e) {
      _chatError = ErrorMessageMapper.map(e);
      debugPrint('[AppState refreshConversations Error] $e');
    } finally {
      _isLoadingChat = false;
      notifyListeners();
    }
  }

  Future<void> refreshAfterAuth() async {
    _notifications = _repository.getNotifications();
    await Future.wait([
      refreshProfile(),
      refreshBookings(force: true),
      refreshHome(),
      refreshConversations(silent: true),
    ]);
  }

  Future<void> refreshProfile() async {
    try {
      final revision = _avatarRevision;
      _applyProfile(await _repository.getUserProfile(), revision);
      if (_profile.location.isNotEmpty && !_locationSelected) {
        _activeLocation = _profile.location;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('[AppState refreshProfile Error] $e');
    }
  }

  void setHomeDateFilter(DateTime? date) {
    _homeSelectedDate = date;
    notifyListeners();
  }

  void applyHomeFilters({
    required double minPrice,
    required double maxPrice,
    required String sortBy,
    DateTime? selectedDate,
  }) {
    _homeMinPrice = minPrice;
    _homeMaxPrice = maxPrice;
    _homeSortBy = sortBy;
    _homeSelectedDate = selectedDate;
    notifyListeners();
  }

  void resetHomeFilters({bool clearSearch = false}) {
    if (clearSearch) {
      _homeSearchQuery = '';
      _homeSelectedCategoryId = 'all';
    }
    _homeMinPrice = 0.0;
    _homeMaxPrice = 500000.0;
    _homeSortBy = 'popular';
    _homeSelectedDate = null;
    notifyListeners();
  }

  void setExploreDateFilter(DateTime? date) {
    _exploreSelectedDate = date;
    _reloadExplore();
  }

  void applyExploreFilters({
    required double minPrice,
    required double maxPrice,
    required String sortBy,
    DateTime? selectedDate,
  }) {
    _exploreMinPrice = minPrice;
    _exploreMaxPrice = maxPrice;
    _exploreSortBy = sortBy;
    _exploreSelectedDate = selectedDate;
    _reloadExplore();
  }

  void resetExploreFilters({bool clearSearch = false}) {
    if (clearSearch) {
      _exploreSearchQuery = '';
      _exploreSelectedCategory = 'All';
    }
    _exploreMinPrice = 0.0;
    _exploreMaxPrice = 500000.0;
    _exploreSortBy = 'popular';
    _exploreSelectedDate = null;
    _reloadExplore();
  }

  List<ChatConversationModel> get filteredConversations {
    if (_chatSearchQuery.trim().isEmpty) return List.unmodifiable(_conversations);
    final query = _chatSearchQuery.toLowerCase().trim();
    return _conversations.where((conversation) {
      return conversation.vendorName.toLowerCase().contains(query) ||
          conversation.vendorCategory.toLowerCase().contains(query) ||
          conversation.lastMessage.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  bool isLoadingMessages(String conversationId) => _loadingMessageThreads.contains(conversationId);

  List<ChatMessageModel> messagesFor(String conversationId) {
    return List.unmodifiable(_messagesByConversation[conversationId] ?? const <ChatMessageModel>[]);
  }

  Future<bool> refreshMessages(String conversationId, {int? vendorId}) async {
    final partyId = vendorId ?? int.tryParse(conversationId);
    final firstLoad = !_messagesByConversation.containsKey(conversationId);
    if (firstLoad) {
      _loadingMessageThreads.add(conversationId);
      notifyListeners();
    }
    try {
      final msgs = await _repository.getMessages(conversationId, vendorId: partyId);
      _messagesByConversation[conversationId] = msgs;
      return true;
    } catch (e) {
      debugPrint('[AppState refreshMessages Error] $e');
      _messagesByConversation.putIfAbsent(conversationId, () => <ChatMessageModel>[]);
      return false;
    } finally {
      _loadingMessageThreads.remove(conversationId);
      notifyListeners();
    }
  }

  Future<void> markConversationRead(String conversationId, {int? vendorId}) async {
    final partyId = vendorId ?? int.tryParse(conversationId);
    if (partyId == null) return;
    final ok = await _repository.markConversationRead(vendorProfileId: partyId);
    if (!ok) return;
    _conversations = _conversations.map((conversation) {
      if (conversation.id != conversationId && conversation.vendorId != partyId.toString()) {
        return conversation;
      }
      return conversation.copyWith(unreadCount: 0);
    }).toList(growable: false);
    notifyListeners();
  }

  VendorModel? vendorById(String vendorId) {
    for (final vendor in allVendors) {
      if (vendor.id == vendorId) return vendor;
    }
    return null;
  }

  Future<VendorFullProfile?> vendorProfile(String id) async {
    final vendorId = int.tryParse(id);
    if (vendorId == null) return null;
    return _repository.getVendorProfile(vendorId);
  }

  Future<List<VendorServiceItem>> vendorServices(String id) async {
    final vendorId = int.tryParse(id);
    if (vendorId == null) return [];
    return _repository.getVendorServices(vendorId);
  }

  Future<List<VendorPortfolioItem>> getVendorPortfolio(VendorModel vendor) async {
    final vendorId = int.tryParse(vendor.id);
    if (vendorId == null) return [];
    return _repository.getVendorPortfolio(vendorId);
  }

  /// Returns candidates/vendors tailored for a specific event (e.g. Marriage)
  /// and optionally filtered by a specific arrangement category (e.g. Photography).
  List<VendorModel> getVendorsForEvent(EventModel event, {String? categoryName}) {
    final all = allVendors;

    if (categoryName != null &&
        categoryName.isNotEmpty &&
        categoryName.toLowerCase() != 'all') {
      final filtered = all.where((v) {
        final vCat = v.category.toLowerCase();
        final filterCat = categoryName.toLowerCase();
        return vCat.contains(filterCat) || filterCat.contains(vCat);
      }).toList();

      if (filtered.isNotEmpty) return filtered;
    }

    // Curated prioritization: vendors specified in event.vendorIds first
    final List<VendorModel> curated = [];
    final Set<String> addedIds = {};

    for (final id in event.vendorIds) {
      final match = vendorById(id);
      if (match != null && addedIds.add(match.id)) {
        curated.add(match);
      }
    }

    // Match all vendors whose category aligns with event arrangements
    final eventCategories =
        event.arrangements.map((a) => a.categoryName.toLowerCase()).toSet();

    for (final v in all) {
      final vCat = v.category.toLowerCase();
      if (!addedIds.contains(v.id) &&
          eventCategories.any((cat) => vCat.contains(cat) || cat.contains(vCat))) {
        addedIds.add(v.id);
        curated.add(v);
      }
    }

    return curated.isNotEmpty ? curated : all;
  }

  ChatConversationModel? conversationById(String conversationId) {
    for (final conversation in _conversations) {
      if (conversation.id == conversationId) return conversation;
    }
    return null;
  }

  void selectHomeCategory(String categoryId) {
    _homeSelectedCategoryId = categoryId;
    notifyListeners();
  }

  void updateHomeSearch(String query) {
    _homeSearchQuery = query;
    notifyListeners();
  }

  void selectExploreCategory(String category) {
    _exploreSelectedCategory = category;
    _reloadExplore();
  }

  void updateExploreSearch(String query) {
    _exploreSearchQuery = query;
    _reloadExplore(debounce: true);
  }

  void updateChatSearch(String query) {
    _chatSearchQuery = query;
    notifyListeners();
  }

  Future<ApiResponse<UserProfileModel>> updateProfile({
    required String name,
    required String email,
    String? mobile,
  }) async {
    final revision = _avatarRevision;
    final res = await _repository.updateUserProfile(name: name, email: email, mobile: mobile);
    if (res.success && res.data != null) {
      _applyProfile(res.data!, revision);
      notifyListeners();
    }
    return res;
  }

  Future<void> updateProfileAvatar(Uint8List png) async {
    final avatarUrl = await _repository.uploadProfilePhoto(png);
    _avatarRevision++;
    _profile = _profile.copyWith(avatarUrl: avatarUrl);
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _profile = _profile.copyWith(notificationsEnabled: enabled);
    notifyListeners();
  }

  Future<LocationResult?>? _loginLocationFuture;

  Future<LocationResult?>? get inFlightLoginLocationFuture => _loginLocationFuture;

  /// Fetches the user's current GPS location during login without blocking
  /// navigation and updates the header immediately once resolved.
  Future<LocationResult?> detectCurrentLocationOnLogin({
    Future<LocationResult?> Function()? gpsFetcher,
  }) {
    if (_loginLocationFuture != null) return _loginLocationFuture!;
    final future = (gpsFetcher?.call() ?? LocationService.getCurrentLocation())
        .then<LocationResult?>((result) async {
      if (result != null) {
        await updateLocation(result);
      }
      return result;
    }).catchError((Object _) => null).whenComplete(() {
      _loginLocationFuture = null;
    });
    _loginLocationFuture = future;
    return future;
  }

  void requestFirstLoginLocationPrompt() {
    if (!hasSelectedLocation) {
      _pendingFirstLoginLocationPrompt = true;
    }
  }

  bool consumeFirstLoginLocationPrompt() {
    if (!_pendingFirstLoginLocationPrompt || hasSelectedLocation) {
      _pendingFirstLoginLocationPrompt = false;
      return false;
    }
    _pendingFirstLoginLocationPrompt = false;
    return true;
  }

  void resetAuth() {
    _bookingRevision++;
    _confirmedRevision = 0;
    _bookingSync = null;
    _activeByVendor = null;
    _homeRevision++;
    _isLoadingVendors = false;
    _locationSelected = false;
    _pendingFirstLoginLocationPrompt = false;
    _loginLocationFuture = null;
    _homeSearchQuery = '';
    _exploreSearchQuery = '';
    _activeLocation = 'Select location';
    _activeLatitude = null;
    _activeLongitude = null;
    _trendingVendors = [];
    _nearbyVendors = [];
    _profile = const UserProfileModel(
      name: '',
      mobile: '',
      email: '',
      avatarUrl: '',
      notificationsEnabled: true,
    );
    _searchTimer?.cancel();
    exploreFeed.reset();
    _bookingStatus = null;
    _statusBookings.reset();
    _allBookings.reset();
    _conversations = [];
    _notifications = _repository.getNotifications();
    _messagesByConversation.clear();
    notifyListeners();
  }

  Future<void> updateLocation(LocationResult result) async {
    _locationSelected = true;
    _activeLocation = result.formattedAddress;
    _activeLatitude = result.latitude;
    _activeLongitude = result.longitude;
    notifyListeners();
  }

  Future<void> toggleFavorite(String vendorId) async {
    _nearbyVendors = _toggleFavoriteInList(_nearbyVendors, vendorId);
    exploreFeed.items = _toggleFavoriteInList(exploreFeed.items, vendorId);
    _trendingVendors = _toggleFavoriteInList(_trendingVendors, vendorId);
    notifyListeners();

  }

  bool hasActiveBookingForVendor(String vendorId) =>
      getActiveBookingForVendor(vendorId) != null;

  BookingModel? getActiveBookingForVendor(String vendorId) {
    if (_activeByVendor != null) return _activeByVendor![vendorId];
    return _bookings.where((b) => b.vendorId == vendorId &&
        _activeStatuses.contains(b.status)).firstOrNull;
  }

  String? getBookingStatusForVendor(String vendorId) {
    final active = getActiveBookingForVendor(vendorId);
    if (active != null) return active.status;
    final vendor = vendorById(vendorId);
    return vendor?.bookingStatus;
  }

  /// Returns null when the request is accepted, or an error message when it is not.
  Future<String?> createBookingForVendor(
    VendorModel vendor, {
    DateTime? eventDate,
    String? venue,
    String? location,
    String? notes,
    int? guestCount,
    double? budget,
  }) async {
    if (withBookingStatus(vendor).hasActiveBooking) {
      return 'A booking request already exists with ${vendor.name}.';
    }

    final parsedVendorId = int.tryParse(vendor.id);
    final bookingDate = eventDate ?? DateTime.now().add(const Duration(days: 30));
    final venueText = (venue != null && venue.trim().isNotEmpty) ? venue.trim() : null;
    final locationText = (location != null && location.trim().isNotEmpty)
        ? location.trim()
        : vendor.location;

    if (parsedVendorId != null) {
      final res = await _repository.bookVendor(
        vendorId: parsedVendorId,
        eventDate: bookingDate,
        venue: venueText ?? locationText,
        location: locationText,
        notes: notes,
        guestCount: guestCount,
        budget: budget ?? vendor.startingPrice,
      );

      if (res.success && res.data != null) {
        _bookings = [res.data!, ..._bookings.where((b) => b.id != res.data!.id)];
        _activeByVendor?[vendor.id] = res.data!;
        unawaited(refreshBookings(force: true));
        notifyListeners();
        return null;
      }

      var message = res.message.trim();
      if(res.errors.isNotEmpty){
        message += " ${res.errors.join(" , ")}";
      }
      return message.isNotEmpty ? message : 'Could not submit the booking request.';
    }

    final exists = _bookings.any((booking) => booking.vendorId == vendor.id);
    if (exists) return 'A booking request already exists with ${vendor.name}.';

    final place = [
      if (venueText != null) venueText,
      if (locationText.isNotEmpty) locationText,
    ].join(', ');
    _bookings = [
      BookingModel(
        id: 'b_${_bookings.length + 1}',
        vendorId: vendor.id,
        title: vendor.name,
        category: vendor.category,
        dateLabel: _formatBookingDate(bookingDate),
        location: place.isEmpty ? vendor.location : place,
        amount: vendor.formattedPrice.replaceFirst('Starts ', ''),
        status: 'REQUESTED',
        imageUrl: vendor.imageUrl,
      ),
      ..._bookings,
    ];
    _activeByVendor?[vendor.id] = _bookings.first;
    notifyListeners();
    return null;
  }

  String _formatBookingDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<bool> cancelBooking(String bookingId, {String? reason}) async {
    final parsedId = int.tryParse(bookingId);
    if (parsedId != null) {
      final result = await _repository.cancelBooking(parsedId, reason: reason);
      if (!result.success) {
        await refreshBookings(force: true);
        return false;
      }
    }
    _bookings = _bookings.map((b) => b.id == bookingId
        ? b.copyWith(status: 'CANCELLED') : b).toList();
    _statusBookings.items.removeWhere((b) => b.id == bookingId);
    _activeByVendor?.removeWhere((_, b) => b.id == bookingId);
    notifyListeners();
    if (parsedId != null) unawaited(refreshBookings(force: true));
    return true;
  }

  ChatConversationModel conversationForVendor(VendorModel vendor) {
    return openConversationWithVendor(
      vendorId: vendor.id,
      vendorName: vendor.name,
      vendorCategory: vendor.category,
      avatarUrl: vendor.imageUrl,
    );
  }

  /// Opens the thread for a vendor profile id. The id is the vendor profile id
  /// the chat API expects as `otherPartyId` / `recipientVendorProfileId`.
  ChatConversationModel openConversationWithVendor({
    required String vendorId,
    required String vendorName,
    String vendorCategory = 'Wedding Services',
    String avatarUrl = '',
  }) {
    final index = _conversations.indexWhere(
      (conversation) => conversation.vendorId == vendorId || conversation.id == vendorId,
    );
    if (index >= 0) {
      final existing = _conversations[index];
      if (existing.id == vendorId) return existing;
      final fixed = existing.copyWith(id: vendorId, vendorId: vendorId);
      final updated = List<ChatConversationModel>.of(_conversations);
      updated[index] = fixed;
      final moved = _messagesByConversation.remove(existing.id);
      if (moved != null) _messagesByConversation[vendorId] = moved;
      _conversations = updated;
      notifyListeners();
      return fixed;
    }

    final conversation = ChatConversationModel(
      id: vendorId,
      vendorId: vendorId,
      vendorName: vendorName.isEmpty ? 'Vendor' : vendorName,
      vendorCategory: vendorCategory,
      lastMessage: 'Say hello to ${vendorName.isEmpty ? 'this vendor' : vendorName}',
      time: 'Now',
      unreadCount: 0,
      avatarUrl: avatarUrl,
    );
    _conversations = [conversation, ..._conversations];
    notifyListeners();
    return conversation;
  }

  Future<bool> sendMessage(String conversationId, String text, {int? vendorId}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    final partyId = vendorId ?? int.tryParse(conversationId);
    final messages = List<ChatMessageModel>.of(_messagesByConversation[conversationId] ?? []);
    final localMsg = ChatMessageModel(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      conversationId: conversationId,
      text: trimmed,
      time: 'Now',
      isMine: true,
    );
    messages.add(localMsg);
    _messagesByConversation[conversationId] = messages;
    _touchConversation(conversationId, trimmed);
    notifyListeners();

    final sent = await _repository.sendMessage(
      conversationId: partyId,
      vendorId: partyId,
      text: trimmed,
    );
    if (sent == null) {
      _messagesByConversation[conversationId] = messages.where((m) => m.id != localMsg.id).toList();
      notifyListeners();
      return false;
    }

    final loaded = await refreshMessages(conversationId, vendorId: partyId);
    final current = List<ChatMessageModel>.of(_messagesByConversation[conversationId] ?? const []);
    final alreadyOnServer = current.any((m) => m.isMine && m.text == trimmed && !m.id.startsWith('local_'));
    if (loaded && !alreadyOnServer) {
      current.add(sent);
      _messagesByConversation[conversationId] = current;
    }
    _touchConversation(conversationId, trimmed);
    notifyListeners();
    unawaited(refreshConversations(silent: true));
    return true;
  }

  void _touchConversation(String conversationId, String lastMessage) {
    _conversations = _conversations.map((conversation) {
      if (conversation.id != conversationId) return conversation;
      return conversation.copyWith(
        lastMessage: lastMessage,
        time: 'Now',
        unreadCount: 0,
      );
    }).toList(growable: false);
  }

  List<ChatConversationModel> _mergeUnsentThreads(List<ChatConversationModel> remote) {
    final remoteKeys = remote.expand((c) => [c.id, c.vendorId]).toSet();
    final localOnly = _conversations.where((conversation) {
      final numeric = int.tryParse(conversation.vendorId) != null;
      if (!numeric) return false;
      if (remoteKeys.contains(conversation.id) || remoteKeys.contains(conversation.vendorId)) return false;
      final localMessages = _messagesByConversation[conversation.id];
      final waitingToSend = localMessages != null && localMessages.isNotEmpty;
      final openedDraft = conversation.lastMessage.startsWith('Say hello');
      return waitingToSend || openedDraft;
    });
    return [...localOnly, ...remote];
  }

  bool _matchesQuery(VendorModel vendor, String query) {
    final normalizedQuery = query.toLowerCase().trim();
    if (normalizedQuery.isEmpty) return true;
    return vendor.name.toLowerCase().contains(normalizedQuery) ||
        vendor.category.toLowerCase().contains(normalizedQuery) ||
        vendor.location.toLowerCase().contains(normalizedQuery);
  }

  bool _matchesCategoryId(VendorModel vendor, String categoryId) {
    if (categoryId == 'all') return true;
    final category = _categories.where((item) => item.id == categoryId);
    if (category.isEmpty) return true;
    return _matchesCategoryName(vendor, category.first.title);
  }

  bool _matchesCategoryName(VendorModel vendor, String categoryName) {
    if (categoryName == 'All') return true;
    final category = categoryName.toLowerCase();
    return vendor.category.toLowerCase().contains(category);
  }



  List<VendorModel> _toggleFavoriteInList(List<VendorModel> vendors, String vendorId) {
    return vendors.map((vendor) {
      if (vendor.id != vendorId) return vendor;
      return vendor.copyWith(isFavorite: !vendor.isFavorite);
    }).toList(growable: false);
  }
}
