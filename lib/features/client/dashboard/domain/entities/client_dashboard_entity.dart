
import 'package:buildmatch_mobile/features/client/project/domain/entities/client_project_entity.dart';

class ClientDashboardEntity {
  final String clientName;
  final String greeting;
  final String? avatarUrl;
  final List<ClientProjectEntity> ongoingProjects;

  const ClientDashboardEntity({
    required this.clientName,
    required this.greeting,
    this.avatarUrl,
    required this.ongoingProjects,
  });
}
