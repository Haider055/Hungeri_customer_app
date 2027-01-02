import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../Others/Commons.dart';
import '../Repositories/AuthRepository.dart';
import '../models/UserModel.dart';
import '../services/ApiService.dart';
import '../services/photo_picker.dart';
import '../services/session_service.dart';

/// Edits the signed-in customer's name, email and date of birth with
/// PUT /auth/me. Only changed fields are sent. No password is ever asked.
class EditProfileController extends GetxController {
  final _repo = AuthRepository();
  SessionService get _session => SessionService.to;

  static final _ymd = DateFormat('yyyy-MM-dd');
  static final _shown = DateFormat('d MMMM yyyy');

  final firstNameCtrl = TextEditingController();
  final lastNameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final dobCtrl = TextEditingController();

  /// YYYY-MM-DD, or null for none.
  final Rxn<DateTime> dateOfBirth = Rxn<DateTime>();

  final RxBool isSaving = false.obs;
  final RxString error = ''.obs;

  /// The server's 422 errors, first message per field.
  final RxMap<String, String> fieldErrors = <String, String>{}.obs;

  @override
  void onInit() {
    super.onInit();
    final u = _session.user.value;
    firstNameCtrl.text = u?.firstName ?? '';
    lastNameCtrl.text = u?.lastName ?? '';
    emailCtrl.text = u?.email ?? '';
    _setDob(u?.birthDate);
  }

  void _setDob(DateTime? d) {
    dateOfBirth.value = d;
    dobCtrl.text = d == null ? '' : _shown.format(d);
    fieldErrors.remove('date_of_birth');
  }

  void clearDob() => _setDob(null);

  /// Latest allowed birthday: 13 years ago today.
  static DateTime get latestDob {
    final now = DateTime.now();
    return DateTime(now.year - 13, now.month, now.day);
  }

  Future<void> pickDob(BuildContext context) async {
    final last = latestDob;
    final picked = await showDatePicker(
      context: context,
      initialDate: dateOfBirth.value ?? DateTime(last.year - 10, 1, 1),
      firstDate: DateTime(1900, 1, 2),
      lastDate: last,
      helpText: 'Date of birth',
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (picked != null) _setDob(picked);
  }

  /// The signed-in customer's photo address, or null.
  String? get avatarUrl => _session.user.value?.avatarUrl;
  final RxBool isSavingPhoto = false.obs;

  Future<void> changePhoto() async {
    final path = await pickPhoto();
    if (path != null) await _savePhoto(() => _repo.uploadAvatar(path));
  }

  Future<void> removePhoto() => _savePhoto(_repo.removeAvatar);

  Future<void> _savePhoto(Future<UserModel> Function() call) async {
    if (isSavingPhoto.value) return;
    isSavingPhoto.value = true;
    try {
      await _session.updateUser(await call());
    } on ApiException catch (e) {
      Get.snackbar('Could not save your photo', e.message,
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isSavingPhoto.value = false;
    }
  }

  Future<void> save() async {
    final u = _session.user.value;
    if (u == null || isSaving.value) return;

    final first = firstNameCtrl.text.trim();
    final last = lastNameCtrl.text.trim();
    final email = emailCtrl.text.trim().toLowerCase();
    final dob = dateOfBirth.value == null ? '' : _ymd.format(dateOfBirth.value!);

    fieldErrors.clear();
    error.value = '';
    if (first.isEmpty) {
      fieldErrors['first_name'] = 'Enter your first name.';
      return;
    }
    if (email.isNotEmpty && !Commons.isValidEmail(email)) {
      fieldErrors['email'] = 'Enter a valid email address.';
      return;
    }

    String? changed(String now, String before) => now == before ? null : now;
    final firstC = changed(first, u.firstName);
    final lastC = changed(last, u.lastName);
    final emailC = changed(email, u.email);
    final dobC = changed(dob, u.dateOfBirth ?? '');
    if ([firstC, lastC, emailC, dobC].every((v) => v == null)) {
      Get.back();
      return;
    }

    isSaving.value = true;
    try {
      final updated = await _repo.updateMe(
        firstName: firstC,
        lastName: lastC,
        email: emailC,
        dateOfBirth: dobC,
      );
      await _session.updateUser(updated);
      Get.back();
      Get.snackbar('Profile saved', 'Your details are up to date.',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 2));
    } on ApiException catch (e) {
      if (e.errors.isNotEmpty) {
        for (final f in e.errors.keys) {
          final msg = e.fieldError(f);
          if (msg != null) fieldErrors[f] = msg;
        }
        // An error for a field this screen doesn't show goes in the banner.
        const shown = {'first_name', 'last_name', 'email', 'date_of_birth'};
        if (!e.errors.keys.any(shown.contains)) error.value = e.message;
      } else {
        error.value = e.message;
      }
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    for (final c in [firstNameCtrl, lastNameCtrl, emailCtrl, dobCtrl]) {
      c.dispose();
    }
    super.onClose();
  }
}
