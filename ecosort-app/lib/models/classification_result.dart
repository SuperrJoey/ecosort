class ClassificationResult {
  final String category;
  final String instructions;

  ClassificationResult({required this.category, required this.instructions});

  factory ClassificationResult.fromJson(Map<String, dynamic> json) {
    return ClassificationResult(
      category: json['category'] as String? ?? 'Unknown',
      instructions:
          json['instructions'] as String? ?? 'No instructions available.',
    );
  }
}
