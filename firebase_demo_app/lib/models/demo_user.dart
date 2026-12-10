class DemoUser {
  const DemoUser({
    required this.id,
    required this.name,
    required this.tier,
    required this.platform,
  });

  final String id;
  final String name;
  final String tier;
  final String platform;

  DemoUser copyWith({
    String? id,
    String? name,
    String? tier,
    String? platform,
  }) {
    return DemoUser(
      id: id ?? this.id,
      name: name ?? this.name,
      tier: tier ?? this.tier,
      platform: platform ?? this.platform,
    );
  }
}
