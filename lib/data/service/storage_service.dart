import 'dart:developer';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shiv_physio_app/data/models/token.dart';
import 'package:shiv_physio_app/data/models/user.dart';

import '/data/clients/storage/storage_provider.dart';

class StorageService {
  final StorageProvider _storageProvider;

  static const String _tokenKey = '@storage_Key';
  static const String _userDataKey = '@user_Data';
  static const String _billReportSettingsKey = '@bill_report_settings';
  static const String _savedPostsKey = '@saved_posts';
  static const String _languageKey = '@language';
  static const String _clinicDoctorKey = '@clinic_doctor_id';

  StorageService(this._storageProvider);

  // logs
  void logger(String message) {
    log('StorageService: $message');
  }

  /// Saves user data to storage
  Future<void> setUser(User user) async {
    await _storageProvider.write(_userDataKey, user.toJson());
    logger('setUser: $user');
  }

  // Retrieves user data from storage
  User? getUser() {
    final userData = _storageProvider.read<Map<String, dynamic>>(_userDataKey);
    if (userData == null) {
      return null;
    }
    logger('getUser: $userData');
    return User.fromJson(userData);
  }

  /// The clinic's main doctor: bookings, timings, patients and posts all
  /// belong to this id. A clinic can have more doctor accounts, and every
  /// one of them works on the main doctor's clinic. Falls back to the
  /// logged-in user, which is right for the main doctor.
  String? getClinicDoctorId() {
    final id = _storageProvider.read<String>(_clinicDoctorKey);
    return (id == null || id.isEmpty) ? getUser()?.id : id;
  }

  Future<void> setClinicDoctorId(String id) =>
      _storageProvider.write(_clinicDoctorKey, id);

  /// Last-used doctor/clinic details and fee for the bill report generator
  Map<String, dynamic>? getBillReportSettings() {
    final data = _storageProvider.read<Map<String, dynamic>>(
      _billReportSettingsKey,
    );
    return data == null ? null : Map<String, dynamic>.from(data);
  }

  Future<void> setBillReportSettings(Map<String, dynamic> settings) async {
    await _storageProvider.write(_billReportSettingsKey, settings);
  }

  /// Checks if user data is present in storage
  bool hasUser() {
    final userData = _storageProvider.read<Map<String, dynamic>>(_userDataKey);
    return userData != null;
  }

  /// Ids of the clinic posts saved on this phone.
  Set<String> getSavedPosts() {
    final ids = _storageProvider.read<List<dynamic>>(_savedPostsKey);
    return {...?ids?.map((id) => id.toString())};
  }

  Future<void> setSavedPosts(Set<String> ids) =>
      _storageProvider.write(_savedPostsKey, ids.toList());

  /// Code of the language chosen on this phone, or null.
  String? getLanguage() => _storageProvider.read<String>(_languageKey);

  Future<void> setLanguage(String code) =>
      _storageProvider.write(_languageKey, code);

  /// Clears user data from storage
  Future<void> clearUser() async {
    await _storageProvider.delete(_userDataKey);
    await _storageProvider.delete(_clinicDoctorKey);
    logger('clearUser');
  }

  /// Clears all user related data (user and token)
  Future<void> clearUserData() async {
    await clearUser();
    await clearToken();
    logger('clearAuthData');
  }

  //set token
  Future<void> setToken(Tokens token) async {
    await _storageProvider.write(_tokenKey, token.toJson());
    logger('setToken: $token');

    // Also sync to SharedPreferences for background worker access
    // Background workers run in separate isolates and need SharedPreferences
    if (token.accessToken != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('bg_access_token', token.accessToken!);
      logger('Synced access token to SharedPreferences for background worker');
    }
  }

  //get token
  Tokens? getToken() {
    final tokenData = _storageProvider.read<Map<String, dynamic>>(_tokenKey);
    if (tokenData == null) {
      return null;
    }
    logger('getToken: $tokenData');
    return Tokens.fromJson(tokenData);
  }

  //get access token
  String? getAccessToken() {
    final token = getToken();
    logger('====================== Access Token =========================');
    logger('getAccessToken: ${token?.accessToken}');
    logger('=============================================================');
    return token?.accessToken;
  }

  //get refresh token
  String? getRefreshToken() {
    final token = getToken();
    logger('====================== Refresh Token =========================');
    logger('getRefreshToken: ${token?.refreshToken}');
    logger('=============================================================');
    return token?.refreshToken;
  }

  //clear token
  Future<void> clearToken() async {
    await _storageProvider.delete(_tokenKey);
    logger('clearToken');

    // Also clear from SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('bg_access_token');
    logger('Cleared access token from SharedPreferences');
  }
}
