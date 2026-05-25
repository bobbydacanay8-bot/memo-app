class UserAccount {
  final String id;
  final String name;
  final String email;
  final String passwordHash;

  UserAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.passwordHash,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'passwordHash': passwordHash,
      };

  factory UserAccount.fromJson(Map<String, dynamic> j) => UserAccount(
        id: j['id'],
        name: j['name'],
        email: j['email'],
        passwordHash: j['passwordHash'],
      );

  static String hashPassword(String password) {
    int hash = 5381;
    for (int i = 0; i < password.length; i++) {
      hash = ((hash << 5) + hash) + password.codeUnitAt(i);
      hash &= 0x7FFFFFFF;
    }
    return hash.toRadixString(16);
  }
}
