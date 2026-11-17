class Pharmacy {
  const Pharmacy({
    required this.id,
    required this.name,
    required this.city,
    this.isOpen,
  });

  final int id;
  final String name;
  final String city;

  /// Whether the pharmacy is open now. Null when the server did not say, in
  /// which case no Open or Closed label is shown.
  final bool? isOpen;
}
