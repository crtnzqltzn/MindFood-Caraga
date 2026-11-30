class AllergenRecord {
  const AllergenRecord({
    required this.name,
    required this.presence,
    this.notes,
  });

  final String name;
  final String presence;
  final String? notes;

  factory AllergenRecord.fromJson(Map<String, dynamic> json) => AllergenRecord(
    name: (json['name'] ?? '').toString(),
    presence: (json['presence'] ?? '').toString(),
    notes: json['notes']?.toString(),
  );
}

class DelicacyRecord {
  const DelicacyRecord({
    required this.id,
    required this.name,
    required this.description,
    required this.ingredients,
    required this.cautionMessage,
    required this.allergens,
    this.imageRef,
    this.sourceRefs = const [],
    this.sourceTitles = const [],
  });

  final int id;
  final String name;
  final String description;
  final List<String> ingredients;
  final String cautionMessage;
  final List<AllergenRecord> allergens;
  final String? imageRef;
  final List<String> sourceRefs;
  final List<String> sourceTitles;

  factory DelicacyRecord.fromJson(Map<String, dynamic> json) {
    final rawAllergens = json['allergens'];
    final rawIngredients = json['ingredients'];
    final rawSources = json['source_refs'];
    final rawSourceTitles = json['source_titles'];
    return DelicacyRecord(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      ingredients: rawIngredients is List
          ? rawIngredients.map((value) => value.toString()).toList()
          : const [],
      cautionMessage: (json['caution_message'] ?? '').toString(),
      allergens: rawAllergens is List
          ? rawAllergens
                .whereType<Map>()
                .map(
                  (item) =>
                      AllergenRecord.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : const [],
      imageRef: json['image_ref']?.toString(),
      sourceRefs: rawSources is List
          ? rawSources.map((value) => value.toString()).toList()
          : const [],
      sourceTitles: rawSourceTitles is List
          ? rawSourceTitles.map((value) => value.toString()).toList()
          : const [],
    );
  }
}
