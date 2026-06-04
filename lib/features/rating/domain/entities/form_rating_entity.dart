class FormRatingEntity {
  final String clientId;
  final String clientName;
  final String? clientImageUrl;
  final int rating; 
  final String description;
  final String? fileUrl;
  final String? targetRole;

  const FormRatingEntity({
    required this.clientId,
    required this.clientName,
    this.clientImageUrl,
    required this.rating,
    required this.description,
    this.fileUrl,
    this.targetRole,
  });
}
