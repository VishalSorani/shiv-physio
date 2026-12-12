import 'dart:async';

import 'package:flutter/material.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/patient_display.dart';
import '/data/modules/patients_repository.dart';

/// Searchable patient list that loads more while scrolling. Used by the
/// Patients tab and by the page that picks a patient.
class PatientManagementController extends BaseController {
  static const String countId = 'patients_count';
  static const String filterId = 'patients_filter';
  static const String listId = 'patients_list';

  static const int _pageSize = 25;

  final PatientsRepository _patientsRepository;

  PatientManagementController(this._patientsRepository);

  final TextEditingController searchController = TextEditingController();
  Timer? _searchDelay;

  PatientFilter _filter = PatientFilter.all;
  PatientFilter get filter => _filter;

  List<PatientDisplay> _patients = [];
  List<PatientDisplay> get patients => _patients;

  int? _total;
  int? get total => _total;

  int _page = 0;
  bool _hasMore = true;
  bool get hasMore => _hasMore;
  bool _isLoading = true;
  @override
  bool get isLoading => _isLoading;
  bool _failed = false;
  bool get failed => _failed;

  /// Bumped by every new search, so late answers to an old one are dropped.
  int _request = 0;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_patients_screen');
    refreshPatients();
  }

  @override
  void onClose() {
    _searchDelay?.cancel();
    searchController.dispose();
    super.onClose();
  }

  /// Load the first page again.
  Future<void> refreshPatients() => _load(restart: true);

  Future<void> retry() {
    _failed = false;
    _isLoading = true;
    update([listId]);
    return refreshPatients();
  }

  /// Called when the end of the list comes into view.
  void loadMore() {
    if (_hasMore && !_isLoading && !_failed) _load(restart: false);
  }

  Future<void> _load({required bool restart}) async {
    final request = ++_request;
    final page = restart ? 1 : _page + 1;
    _isLoading = true;
    try {
      final query = searchController.text.trim();
      final items = await _patientsRepository.getPatients(
        page: page,
        limit: _pageSize,
        searchQuery: query,
        filter: _filter,
      );
      final total = restart
          ? await _patientsRepository.getPatientsCount(
              searchQuery: query,
              filter: _filter,
            )
          : _total;
      if (request != _request || isClosed) return;
      _patients = restart ? items : [..._patients, ...items];
      _page = page;
      _hasMore = items.length == _pageSize;
      _total = total;
      _failed = false;
    } catch (_) {
      if (request != _request || isClosed) return;
      _failed = true; // Logged by the repository
    }
    _isLoading = false;
    update([listId, countId]);
  }

  void onSearchChanged(String _) {
    _searchDelay?.cancel();
    _searchDelay = Timer(const Duration(milliseconds: 350), _restart);
  }

  void onFilterChanged(int index) {
    _filter = PatientFilter.values[index];
    update([filterId]);
    _restart();
  }

  void _restart() {
    _patients = [];
    _isLoading = true;
    update([listId]);
    refreshPatients();
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected) refreshPatients();
  }
}
