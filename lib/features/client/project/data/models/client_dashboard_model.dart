import 'package:buildmatch_mobile/features/client/project/data/models/client_project_model.dart';

import '../../../dashboard/domain/entities/client_dashboard_entity.dart';

class ClientDashboardModel extends ClientDashboardEntity {
  const ClientDashboardModel({
    required super.clientName,
    required super.greeting,
    super.avatarUrl,
    required super.ongoingProjects,
  });

  factory ClientDashboardModel.fromJson(Map<String, dynamic> json) {
    final projectsJson = json['ongoing_projects'] as List<dynamic>? ?? [];
    return ClientDashboardModel(
      clientName: json['client_name'] as String,
      greeting: json['greeting'] as String,
      avatarUrl: json['avatar_url'] as String?,
      ongoingProjects: projectsJson
          .map((e) => ClientProjectModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'client_name': clientName,
      'greeting': greeting,
      'avatar_url': avatarUrl,
      'ongoing_projects': (ongoingProjects as List<ClientProjectModel>)
          .map((e) => e.toJson())
          .toList(),
    };
  }
}
