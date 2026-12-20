class Professional {
  final String id;
  final String ownerUid;
  final String name;
  final bool active;

  const Professional({
    this.id = '',
    required this.ownerUid,
    required this.name,
    this.active = true,
  });

  Professional copyWith({String? id, String? name, bool? active}) =>
      Professional(
        id: id ?? this.id,
        ownerUid: ownerUid,
        name: name ?? this.name,
        active: active ?? this.active,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerUid': ownerUid,
        'name': name,
        'active': active,
      };

  factory Professional.fromJson(Map<String, dynamic> d) => Professional(
        id: d['id'] as String? ?? '',
        ownerUid: d['ownerUid'] as String? ?? '',
        name: d['name'] as String? ?? '',
        active: d['active'] as bool? ?? true,
      );
}