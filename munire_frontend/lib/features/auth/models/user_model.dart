class UserModel {
  final int id;
  final String email;
  final String name;
  final bool isAdmin;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    this.isAdmin = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    // Backend returns first_name & last_name or name
    String fullName = json['name'] ?? '';
    if (fullName.isEmpty) {
      final firstName = json['first_name'] ?? '';
      final lastName = json['last_name'] ?? '';
      fullName = '$firstName $lastName'.trim();
    }

    return UserModel(
      id: json['id'] ?? 0,
      email: json['email'] ?? '',
      name: fullName,
      isAdmin: json['is_admin'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'is_admin': isAdmin,
    };
  }
}