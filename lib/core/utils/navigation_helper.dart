import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:buildmatch_mobile/config/injection_container.dart';
import 'package:buildmatch_mobile/services/local_storage_service.dart';

class NavigationHelper {
  NavigationHelper._();

  static void openInboxTab(BuildContext context) {
    final cachedProfileJson = sl<LocalStorageService>().getString('cached_user_profile');
    int roleId = 2; // Default to client (role_id = 2)

    if (cachedProfileJson != null && cachedProfileJson.isNotEmpty) {
      try {
        final Map<String, dynamic> jsonMap = jsonDecode(cachedProfileJson);
        roleId = jsonMap['role_id'] as int? ?? 2;
      } catch (_) {
        // Fallback to client if JSON decoding fails
      }
    }

    if (roleId == 4) {
      // Contractor
      context.go('/contractor-dashboard?tab=2');
    } else if (roleId == 3) {
      // Architect
      context.go('/architect-dashboard?tab=2');
    } else {
      // Client (Default)
      context.go('/client-dashboard?tab=2');
    }
  }
}
