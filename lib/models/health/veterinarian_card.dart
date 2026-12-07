class VeterinarianCard {
  final String veterinarianName;
  final String clinicName;
  final String phone;
  final String address;
  final String email;
  final String notes;

  const VeterinarianCard({
    this.veterinarianName = '',
    this.clinicName = '',
    this.phone = '',
    this.address = '',
    this.email = '',
    this.notes = '',
  });

  factory VeterinarianCard.fromJson(Map<String, dynamic> json) =>
      VeterinarianCard(
        veterinarianName: (json['veterinarianName'] ?? '').toString(),
        clinicName: (json['clinicName'] ?? '').toString(),
        phone: (json['phone'] ?? '').toString(),
        address: (json['address'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        notes: (json['notes'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
    'veterinarianName': veterinarianName,
    'clinicName': clinicName,
    'phone': phone,
    'address': address,
    'email': email,
    'notes': notes,
  };
}
