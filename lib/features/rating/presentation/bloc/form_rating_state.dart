enum FormRatingStatus { initial, loading, success, failure }

class FormRatingState {
  final String clientId;
  final String clientName;
  final String? clientImageUrl;
  final int selectedRating;   
  final String description;
  final FormRatingStatus status;
  final String? errorMessage;
  final String? fileUrl;
  final String role; 
  final String reviewerRole;

  const FormRatingState({
    this.clientId = '',
    this.clientName = '',
    this.clientImageUrl,
    this.selectedRating = 0,
    this.description = '',
    this.status = FormRatingStatus.initial,
    this.errorMessage,
    this.fileUrl,
    this.role = 'client',
    this.reviewerRole = 'client',
  });

  FormRatingState copyWith({
    String? clientId,
    String? clientName,
    String? clientImageUrl,
    int? selectedRating,
    String? description,
    FormRatingStatus? status,
    String? errorMessage,
    String? fileUrl,
    bool nullifyFileUrl = false,
    String? role,
    String? reviewerRole,
  }) {
    return FormRatingState(
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      clientImageUrl: clientImageUrl ?? this.clientImageUrl,
      selectedRating: selectedRating ?? this.selectedRating,
      description: description ?? this.description,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      fileUrl: nullifyFileUrl ? null : (fileUrl ?? this.fileUrl),
      role: role ?? this.role,
      reviewerRole: reviewerRole ?? this.reviewerRole,
    );
  }
}
