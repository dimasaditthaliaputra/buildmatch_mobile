import '../../domain/entities/architect_dashboard_entity.dart';

class ArchitectDashboardModel extends ArchitectDashboardEntity {
  const ArchitectDashboardModel({
    required super.architectName,
    required super.architecRole,
    super.avatarUrl,
    required super.financialSummary,
    required super.activeProjects,
    required super.projectListings,
    required super.financialChartData,
    required super.projectStats,
  });

  factory ArchitectDashboardModel.fromJson(Map<String, dynamic> json) {
    return ArchitectDashboardModel(
      architectName: json['architect_name'] ?? '',
      architecRole: json['architect_role'] ?? '',
      avatarUrl: json['avatar_url'],
      financialSummary: FinancialSummaryModel.fromJson(
        json['financial_summary'] ?? {},
      ),
      activeProjects:
          (json['active_projects'] as List<dynamic>? ?? [])
              .map((e) => ActiveProjectModel.fromJson(e))
              .toList(),
      projectListings:
          (json['project_listings'] as List<dynamic>? ?? [])
              .map((e) => ProjectListingModel.fromJson(e))
              .toList(),
      financialChartData:
          (json['financial_chart_data'] as List<dynamic>? ?? [])
              .map((e) => FinancialDataModel.fromJson(e))
              .toList(),
      projectStats: ProjectStatsModel.fromJson(json['project_stats'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'contractor_name': architectName,
      'contractor_role': architecRole,
      'avatar_url': avatarUrl,
      'financial_summary': {
        'total_income': financialSummary.totalIncome,
        'disbursed': financialSummary.disbursed,
        'not_disbursed': financialSummary.notDisbursed,
        'disbursed_transactions': financialSummary.disbursedTransactions,
        'pending_transactions': financialSummary.pendingTransactions,
        'disbursed_count': financialSummary.disbursedCount,
        'not_disbursed_count': financialSummary.notDisbursedCount,
        'period': financialSummary.period,
      },
      'active_projects': activeProjects.map((e) => {
        'id': e.id,
        'name': e.name,
        'location': e.location,
        'phase': e.phase,
        'progress_percent': e.progressPercent,
        'status': e.status,
        'target_date': e.targetDate,
        'start_date': e.startDate,
        'image_url': e.imageUrl,
      }).toList(),
      'project_listings': projectListings.map((e) => {
        'id': e.id,
        'name': e.name,
        'location': e.location,
        'min_price': e.minPrice,
        'max_price': e.maxPrice,
        'building_area': e.buildingArea,
        'is_new': e.isNew,
      }).toList(),
      'financial_chart_data': financialChartData.map((e) => {
        'month': e.month,
        'income': e.income,
        'expense': e.expense,
      }).toList(),
      'project_stats': {
        'total': projectStats.total,
        'active': projectStats.active,
        'done': projectStats.done,
        'pending': projectStats.pending,
        'average_rating': projectStats.averageRating,
      },
    };
  }
}

class FinancialSummaryModel extends FinancialSummaryEntity {
  const FinancialSummaryModel({
    required super.totalIncome,
    required super.disbursed,
    required super.notDisbursed,
    required super.disbursedTransactions,
    required super.pendingTransactions,
    required super.disbursedCount,
    required super.notDisbursedCount,
    required super.period,
  });

  factory FinancialSummaryModel.fromJson(Map<String, dynamic> json) {
    return FinancialSummaryModel(
      totalIncome: (json['total_income'] ?? 0).toDouble(),
      disbursed: (json['disbursed'] ?? 0).toDouble(),
      notDisbursed: (json['not_disbursed'] ?? 0).toDouble(),
      disbursedTransactions: json['disbursed_transactions'] ?? 0,
      pendingTransactions: json['pending_transactions'] ?? 0,
      disbursedCount: json['disbursed_count'] ?? 0,
      notDisbursedCount: json['not_disbursed_count'] ?? 0,
      period: json['period'] ?? '',
    );
  }
}

class ActiveProjectModel extends ActiveProjectEntity {
  const ActiveProjectModel({
    required super.id,
    required super.name,
    required super.location,
    required super.phase,
    required super.progressPercent,
    required super.status,
    super.targetDate,
    super.startDate,
    super.imageUrl,
  });

  factory ActiveProjectModel.fromJson(Map<String, dynamic> json) {
    return ActiveProjectModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      location: json['location'] ?? '',
      phase: json['phase'] ?? '',
      progressPercent: (json['progress_percent'] ?? 0).toDouble(),
      status: json['status'] ?? '',
      targetDate: json['target_date'],
      startDate: json['start_date'],
      imageUrl: json['image_url'],
    );
  }
}

class ProjectListingModel extends ProjectListingEntity {
  const ProjectListingModel({
    required super.id,
    required super.name,
    required super.location,
    required super.minPrice,
    required super.maxPrice,
    required super.buildingArea,
    required super.isNew,
  });

  factory ProjectListingModel.fromJson(Map<String, dynamic> json) {
    return ProjectListingModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      location: json['location'] ?? '',
      minPrice: (json['min_price'] ?? 0).toDouble(),
      maxPrice: (json['max_price'] ?? 0).toDouble(),
      buildingArea: (json['building_area'] ?? 0).toDouble(),
      isNew: json['is_new'] ?? false,
    );
  }
}

class FinancialDataModel extends FinancialDataEntity {
  const FinancialDataModel({
    required super.month,
    required super.income,
    required super.expense,
  });

  factory FinancialDataModel.fromJson(Map<String, dynamic> json) {
    return FinancialDataModel(
      month: json['month'] ?? '',
      income: (json['income'] ?? 0).toDouble(),
      expense: (json['expense'] ?? 0).toDouble(),
    );
  }
}

class ProjectStatsModel extends ProjectStatsEntity {
  const ProjectStatsModel({
    required super.total,
    required super.active,
    required super.done,
    required super.pending,
    required super.averageRating,
  });

  factory ProjectStatsModel.fromJson(Map<String, dynamic> json) {
    return ProjectStatsModel(
      total: json['total'] ?? 0,
      active: json['active'] ?? 0,
      done: json['done'] ?? 0,
      pending: json['pending'] ?? 0,
      averageRating: (json['average_rating'] ?? 0).toDouble(),
    );
  }
}