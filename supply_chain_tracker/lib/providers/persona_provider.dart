import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// User personas for role-based access control
enum UserPersona {
  executive,
  logisticsManager,
  planner,
}

/// Extension to provide display properties for each persona
extension UserPersonaExtension on UserPersona {
  String get label {
    switch (this) {
      case UserPersona.executive:
        return 'Executive';
      case UserPersona.logisticsManager:
        return 'Logistics';
      case UserPersona.planner:
        return 'Planner';
    }
  }

  String get description {
    switch (this) {
      case UserPersona.executive:
        return 'Strategic overview & KPIs';
      case UserPersona.logisticsManager:
        return 'Operations & tracking';
      case UserPersona.planner:
        return 'Planning & optimization';
    }
  }

  IconData get icon {
    switch (this) {
      case UserPersona.executive:
        return Icons.insights_rounded;
      case UserPersona.logisticsManager:
        return Icons.local_shipping_rounded;
      case UserPersona.planner:
        return Icons.psychology_rounded;
    }
  }

  /// Returns the list of tab indices this persona can access
  /// Tab indices: 0=Executive Dashboard, 1=Real-time Snapshot, 2=Shipment Tracking, 3=Planning
  List<int> get allowedTabs {
    switch (this) {
      case UserPersona.executive:
        return [0, 1]; // Executive Dashboard + Real-time Snapshot
      case UserPersona.logisticsManager:
        return [1, 2]; // Real-time Snapshot + Shipment Tracking
      case UserPersona.planner:
        return [0, 1, 2, 3]; // All tabs - full access
    }
  }

  /// Returns the default tab index for this persona
  int get defaultTabIndex {
    switch (this) {
      case UserPersona.executive:
        return 0; // Executive Dashboard
      case UserPersona.logisticsManager:
        return 1; // Real-time Snapshot
      case UserPersona.planner:
        return 3; // Planning
    }
  }
}

/// Provider for the current user persona
final personaProvider = StateProvider<UserPersona>((ref) {
  return UserPersona.executive; // Default to Executive
});

/// Provider to toggle role-based access control
/// When false, all tabs are visible regardless of persona
final roleBasedAccessProvider = StateProvider<bool>((ref) {
  return false; // Default to disabled - show all tabs
});
