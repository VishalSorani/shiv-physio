import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../base_class/base_repository.dart';
import '../models/user.dart' as app;
import '../service/storage_service.dart';

/// Repository for managing doctor profile data
class ProfileRepository extends BaseRepository {
  final SupabaseClient _supabase;
  final StorageService _storageService;
  final FirebaseStorage _firebaseStorage;

  ProfileRepository({
    required SupabaseClient supabase,
    required StorageService storageService,
    FirebaseStorage? firebaseStorage,
  }) : _supabase = supabase,
       _storageService = storageService,
       _firebaseStorage = firebaseStorage ?? FirebaseStorage.instance;

  /// Get current doctor ID from storage
  String? _getDoctorId() {
    final user = _storageService.getUser();
    return user?.id;
  }

  /// Upload profile photo to Firebase Storage
  Future<String> uploadProfilePhoto(File imageFile) async {
    try {
      final doctorId = _getDoctorId();
      if (doctorId == null) {
        throw Exception('No doctor ID found in storage');
      }

      logD('Uploading profile photo for doctor: $doctorId');

      // Create a reference to the file location
      final fileName =
          'profile_photos/$doctorId/${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _firebaseStorage.ref().child(fileName);

      // Upload the file
      final uploadTask = ref.putFile(
        imageFile,
        SettableMetadata(
          contentType: 'image/jpeg',
          cacheControl: 'public, max-age=31536000',
        ),
      );

      // Wait for upload to complete
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      logI('Profile photo uploaded successfully: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      logE('Error uploading profile photo', error: e);
      handleRepositoryError(e);
      rethrow;
    }
  }

  /// Save the signed-in patient's own details, on the server and on the phone.
  /// Fields left null keep their current value.
  Future<app.User> savePatientDetails({
    required String fullName,
    required String phone,
    int? age,
    String? gender,
    String? address,
    String? avatarUrl,
  }) async {
    try {
      final user = _storageService.getUser();
      if (user == null) throw Exception('No signed-in user');
      await _supabase.from('users').upsert({
        'id': user.id,
        'full_name': fullName,
        'phone': phone,
        'age': ?age,
        'gender': ?gender,
        'address': ?address,
        'avatar_url': ?avatarUrl,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      final updated = user.copyWith(
        fullName: fullName,
        phone: phone,
        age: age,
        gender: gender,
        address: address,
        avatarUrl: avatarUrl,
      );
      await _storageService.setUser(updated);
      return updated;
    } catch (e) {
      logE('Error saving patient details', error: e);
      handleRepositoryError(e);
    }
  }

  /// Get doctor profile from Supabase
  Future<Map<String, dynamic>?> getDoctorProfile() async {
    try {
      final doctorId = _getDoctorId();
      if (doctorId == null) {
        logW('No doctor ID found in storage');
        return null;
      }

      logD('Fetching doctor profile for: $doctorId');

      final response = await _supabase
          .from('users')
          .select()
          .eq('id', doctorId)
          .eq('is_doctor', true)
          .maybeSingle();

      if (response == null) {
        logD('No doctor profile found');
        return null;
      }

      logI('Doctor profile fetched successfully');
      return Map<String, dynamic>.from(response);
    } catch (e) {
      logE('Error fetching doctor profile', error: e);
      handleRepositoryError(e);
      rethrow;
    }
  }

  /// Save the doctor's profile. Empty fields are stored as null.
  Future<void> saveDoctorProfile({
    required String fullName,
    String? avatarUrl,
    String? email,
    String? phone,
    String? title,
    String? qualifications,
    String? specializations,
    int? yearsOfExperience,
    String? clinicName,
    String? clinicAddress,
    int? consultationFee,
  }) async {
    try {
      final doctorId = _getDoctorId();
      if (doctorId == null) {
        throw Exception('No doctor ID found in storage');
      }
      final row = await _supabase
          .from('users')
          .update({
            'full_name': fullName,
            'email': email,
            'phone': phone,
            'avatar_url': avatarUrl,
            'title': title,
            'qualifications': qualifications,
            'specializations': specializations,
            'years_of_experience': yearsOfExperience,
            'clinic_name': clinicName,
            'clinic_address': clinicAddress,
            'consultation_fee': consultationFee,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', doctorId)
          .select()
          .single();
      await _storageService.setUser(app.User.fromJson(row));
      logI('Doctor profile saved successfully');
    } catch (e) {
      logE('Error saving doctor profile', error: e);
      handleRepositoryError(e);
    }
  }
}
