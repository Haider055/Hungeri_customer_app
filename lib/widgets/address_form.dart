import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../models/SavedAddress.dart';
import '../services/ApiService.dart';
import '../services/address_book.dart';
import '../utils/app_colors.dart';
import 'auth_widgets.dart';

IconData addressIcon(SavedAddress a) => switch (a.label) {
      'home' => Icons.home_outlined,
      'work' => Icons.work_outline,
      _ => Icons.location_on_outlined,
    };

/// Asks for the details the map can't give (flat, directions, a name) and
/// saves the address. Answers the saved address, or null if closed.
Future<SavedAddress?> showAddressForm(SavedAddress draft,
        {bool editing = false}) =>
    Get.bottomSheet<SavedAddress>(
      AddressForm(draft: draft, editing: editing),
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    );

/// Answers whether [a] was deleted.
Future<bool> confirmDeleteAddress(SavedAddress a) async {
  final sure = await Get.dialog<bool>(AlertDialog(
    title: const Text('Delete address'),
    content: Text('Remove ${a.title} from your saved addresses?'),
    actions: [
      TextButton(
          onPressed: () => Get.back(result: false),
          child: const Text('Cancel')),
      TextButton(
        onPressed: () => Get.back(result: true),
        child: const Text('Delete', style: TextStyle(color: Colors.red)),
      ),
    ],
  ));
  if (sure != true) return false;
  try {
    await AddressBook.to.remove(a);
    return true;
  } on ApiException catch (e) {
    Get.snackbar('Could not delete the address', e.message,
        snackPosition: SnackPosition.BOTTOM);
    return false;
  }
}

class AddressForm extends StatefulWidget {
  const AddressForm({super.key, required this.draft, this.editing = false});
  final SavedAddress draft;
  final bool editing;

  @override
  State<AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<AddressForm> {
  late String _label = widget.editing ? widget.draft.label : 'home';
  late final _name = TextEditingController(text: widget.draft.labelName);
  late final _building = TextEditingController(text: widget.draft.building);
  late final _directions =
      TextEditingController(text: widget.draft.instructions);
  late bool _default = widget.draft.isDefault;
  final _saving = false.obs;
  final _error = ''.obs;

  Future<void> _save() async {
    if (_saving.value) return;
    _saving.value = true;
    _error.value = '';
    try {
      final saved = await AddressBook.to.save(
        widget.draft.copyWith(
          label: _label,
          labelName: _label == 'other' ? _name.text.trim() : '',
          building: _building.text.trim(),
          instructions: _directions.text.trim(),
          isDefault: _default,
        ),
        replacing: widget.editing ? widget.draft : null,
      );
      if (mounted) Navigator.of(context).pop(saved);
    } on ApiException catch (e) {
      _error.value = e.message;
    } finally {
      _saving.value = false;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _building.dispose();
    _directions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 16.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.editing ? 'Edit address' : 'Save address',
                style:
                    TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w800)),
            SizedBox(height: 4.h),
            Text(widget.draft.addressLine,
                style: TextStyle(fontSize: 13.sp, color: Colors.grey.shade600)),
            SizedBox(height: 14.h),
            Wrap(
              spacing: 8.w,
              children: [
                for (final (value, text) in const [
                  ('home', 'Home'),
                  ('work', 'Work'),
                  ('other', 'Other'),
                ])
                  ChoiceChip(
                    label: Text(text),
                    selected: _label == value,
                    selectedColor: AppColors.primary.withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _label = value),
                  ),
              ],
            ),
            SizedBox(height: 12.h),
            if (_label == 'other')
              AuthField(
                  label: 'Name (optional)',
                  controller: _name,
                  hint: 'Gym, parents\' house',
                  maxLength: 40),
            AuthField(
                label: 'Flat, floor or house number (optional)',
                controller: _building,
                maxLength: 120),
            AuthField(
                label: 'Directions for the rider (optional)',
                controller: _directions,
                hint: 'Ring the bell, blue gate',
                maxLength: 300),
            if (!widget.draft.isDefault)
              SwitchListTile(
                value: _default,
                onChanged: (v) => setState(() => _default = v),
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.primary,
                title: const Text('Use as my default address'),
              ),
            AuthErrorBanner(_error),
            AuthPrimaryButton(
                label: 'Save', loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
