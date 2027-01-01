class UserProfile {
  String? userName;
  String? lumiNickname; // Tên gọi Lumi (ví dụ: "Lumi")
  String? pronouns; // Cách xưng hô (cậu, bạn, anh, chị)
  String? lumiPersonality; // Tính cách (vui nhộn, dễ thương, hợp lý)
  String? userHobbies; // Sở thích
  bool isSetupComplete;
  DateTime createdAt;

  UserProfile({
    this.userName,
    this.lumiNickname = 'Lumi',
    this.pronouns = 'cậu',
    this.lumiPersonality = 'dễ thương',
    this.userHobbies = '',
    this.isSetupComplete = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'userName': userName,
      'lumiNickname': lumiNickname,
      'pronouns': pronouns,
      'lumiPersonality': lumiPersonality,
      'userHobbies': userHobbies,
      'isSetupComplete': isSetupComplete ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  static UserProfile fromMap(Map<String, dynamic> map) {
    return UserProfile(
      userName: map['userName'],
      lumiNickname: map['lumiNickname'] ?? 'Lumi',
      pronouns: map['pronouns'] ?? 'cậu',
      lumiPersonality: map['lumiPersonality'] ?? 'dễ thương',
      userHobbies: map['userHobbies'] ?? '',
      isSetupComplete: map['isSetupComplete'] == 1,
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}
