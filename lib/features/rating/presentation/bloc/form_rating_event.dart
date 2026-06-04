abstract class FormRatingEvent {}

class LoadFormRatingData extends FormRatingEvent {
  final String clientId;
  final String clientName;
  final String? clientImageUrl;
  final String? role;

  LoadFormRatingData({
    required this.clientId,
    required this.clientName,
    this.clientImageUrl,
    this.role,
  });
}

class FormRatingStarSelected extends FormRatingEvent {
  final int rating;
  FormRatingStarSelected(this.rating);
}

class FormRatingDescriptionChanged extends FormRatingEvent {
  final String description;
  FormRatingDescriptionChanged(this.description);
}

class SubmitFormRatingRequested extends FormRatingEvent {}

class FormRatingFileUrlChanged extends FormRatingEvent {
  final String? fileUrl;
  FormRatingFileUrlChanged(this.fileUrl);
}
