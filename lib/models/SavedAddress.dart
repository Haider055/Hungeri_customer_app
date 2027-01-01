/// A place to deliver to: one saved on the account (/addresses), or one a
/// guest keeps on this phone until they sign in.
class SavedAddress {
  /// The server's id. Null for a guest's address.
  final String? id;

  /// home | work | other.
  final String label;

  /// The customer's own name for an "other" address.
  final String labelName;
  final String addressLine;

  /// Flat, floor or house number.
  final String building;
  final String area;
  final String city;

  /// Directions for the rider.
  final String instructions;
  final double latitude;
  final double longitude;
  final bool isDefault;
  final String _oneLine;

  const SavedAddress({
    this.id,
    this.label = 'other',
    this.labelName = '',
    required this.addressLine,
    this.building = '',
    this.area = '',
    this.city = '',
    this.instructions = '',
    required this.latitude,
    required this.longitude,
    this.isDefault = false,
    String oneLine = '',
  }) : _oneLine = oneLine;

  factory SavedAddress.fromJson(Map<String, dynamic> j) {
    String s(String k) => j[k]?.toString() ?? '';
    double d(String k) => double.tryParse(s(k)) ?? 0;
    return SavedAddress(
      id: s('id').isEmpty ? null : s('id'),
      label: s('label').isEmpty ? 'other' : s('label').toLowerCase(),
      labelName: s('label_name'),
      addressLine: s('address_line'),
      building: s('building'),
      area: s('area'),
      city: s('city'),
      instructions: s('instructions'),
      latitude: d('latitude'),
      longitude: d('longitude'),
      isDefault: j['is_default'] == true,
      oneLine: s('one_line'),
    );
  }

  /// An address in the form older versions of the app kept on the phone.
  factory SavedAddress.fromOldPhoneCopy(Map<String, dynamic> j) =>
      SavedAddress(
        label: j['label']?.toString().toLowerCase() ?? 'other',
        addressLine: j['address']?.toString() ?? '',
        city: j['city']?.toString() ?? '',
        latitude: double.tryParse('${j['lat']}') ?? 0,
        longitude: double.tryParse('${j['lng']}') ?? 0,
        isDefault: j['isDefault'] == true,
      );

  /// What POST and PUT /addresses take.
  Map<String, dynamic> toBody() => {
        'label': label,
        'label_name': labelName.isEmpty ? null : labelName,
        'address_line': addressLine,
        'building': building.isEmpty ? null : building,
        'area': area.isEmpty ? null : area,
        'city': city.isEmpty ? null : city,
        'instructions': instructions.isEmpty ? null : instructions,
        'latitude': latitude,
        'longitude': longitude,
        'is_default': isDefault,
      };

  SavedAddress copyWith({
    String? label,
    String? labelName,
    String? building,
    String? instructions,
    bool? isDefault,
  }) =>
      SavedAddress(
        id: id,
        label: label ?? this.label,
        labelName: labelName ?? this.labelName,
        addressLine: addressLine,
        building: building ?? this.building,
        area: area,
        city: city,
        instructions: instructions ?? this.instructions,
        latitude: latitude,
        longitude: longitude,
        isDefault: isDefault ?? this.isDefault,
      );

  String get title => switch (label) {
        'home' => 'Home',
        'work' => 'Work',
        _ => labelName.isEmpty ? 'Other' : labelName,
      };

  /// The address on one line, as the server writes it on an order.
  String get oneLine => _oneLine.isNotEmpty
      ? _oneLine
      : [building, addressLine, area, city]
          .where((p) => p.isNotEmpty)
          .join(', ');

  /// What an order reads when the address isn't on the account; the same
  /// wording as the server gives a saved one.
  String get forOrder => instructions.isEmpty
      ? oneLine
      : '$oneLine (Rider: $instructions)';
}
