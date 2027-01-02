import 'package:get/get.dart';
import '../models/SavedAddress.dart';
import '../routes/app_routes.dart';
import '../services/ApiService.dart';
import '../services/address_book.dart';
import '../widgets/address_form.dart';

/// The "Saved addresses" screen over the shared [AddressBook].
class AddressesController extends GetxController {
  final AddressBook book = AddressBook.to;

  @override
  void onInit() {
    super.onInit();
    book.load();
  }

  Future<void> setDefault(SavedAddress a) async {
    try {
      await book.setDefault(a);
    } on ApiException catch (e) {
      Get.snackbar('Could not change the default', e.message,
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> edit(SavedAddress a) => showAddressForm(a, editing: true);
  Future<void> delete(SavedAddress a) => confirmDeleteAddress(a);
  Future<void> addNewAddress() async =>
      Get.toNamed(AppRoutes.locationPicker);
}
