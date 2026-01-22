import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import '../utils/web_utils.dart';
import '../providers/theme_provider.dart';
import '../providers/persona_provider.dart';
import '../theme/colors.dart';
import 'inventory_screen.dart';
import 'batch_tracking_screen.dart';
import 'executive_dashboard_screen.dart';
import 'planning_screen.dart';

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  int _selectedIndex = 0;

  Future<void> _launchDatabricksUrl() async {
    await openUrl('https://www.databricks.com/');
  }

  /// Tab definitions with index, icon, and label
  static const List<({int index, IconData icon, String label})> _allTabs = [
    (index: 0, icon: Icons.dashboard_rounded, label: 'Executive Dashboard'),
    (index: 1, icon: Icons.inventory_2_rounded, label: 'Real-time Snapshot'),
    (index: 2, icon: Icons.route_rounded, label: 'Shipment Tracking'),
    (index: 3, icon: Icons.psychology_rounded, label: 'Planning'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final currentPersona = ref.watch(personaProvider);
    final isRoleBasedAccess = ref.watch(roleBasedAccessProvider);

    // Determine allowed tabs based on role-based access toggle
    final allowedTabs = isRoleBasedAccess
        ? currentPersona.allowedTabs
        : [0, 1, 2, 3]; // All tabs when disabled

    // Ensure selected index is valid for current persona
    if (!allowedTabs.contains(_selectedIndex)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
          _selectedIndex = currentPersona.defaultTabIndex;
        });
      });
    }

    // Filter tabs based on persona (or show all if role-based access is disabled)
    final visibleTabs = _allTabs.where((tab) => allowedTabs.contains(tab.index)).toList();

    return Scaffold(
      body: Column(
        children: [
          // Header with tabs on the right
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: theme.colorScheme.border,
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                // Logo and title
                const Text('🚚', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Supply Chain Control Tower',
                      style: theme.textTheme.large.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: _launchDatabricksUrl,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Built on ',
                              style: theme.textTheme.muted.copyWith(
                                fontSize: 12,
                              ),
                            ),
                            Image.asset(
                              'assets/images/databricks.png',
                              height: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Databricks',
                              style: theme.textTheme.muted.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.open_in_new_rounded,
                              size: 10,
                              color: theme.colorScheme.mutedForeground,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 32),
                // Tabs - filtered by persona
                ...visibleTabs.map((tab) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _buildTab(
                    icon: tab.icon,
                    label: tab.label,
                    index: tab.index,
                  ),
                )),
                const Spacer(),
                // Role-based access toggle
                _buildRoleBasedToggle(theme, isRoleBasedAccess),
                const SizedBox(width: 12),
                // Persona selector (only visible when role-based access is enabled)
                if (isRoleBasedAccess)
                  _buildPersonaSelector(theme, currentPersona),
                if (isRoleBasedAccess)
                  const SizedBox(width: 16),
                // Theme toggle
                IconButton(
                  onPressed: () =>
                      ref.read(themeModeProvider.notifier).toggleTheme(),
                  icon: Icon(
                    Theme.of(context).brightness == Brightness.dark
                        ? Icons.wb_sunny_rounded
                        : Icons.nightlight_round,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
          // Content
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                const ExecutiveDashboardScreen(),
                const InventoryScreen(),
                const BatchTrackingScreen(),
                PlanningScreen(isVisible: _selectedIndex == 3),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleBasedToggle(ShadThemeData theme, bool isEnabled) {
    return Tooltip(
      message: isEnabled
          ? 'Role-based views enabled - click to show all tabs'
          : 'Showing all tabs - click to enable role-based views',
      child: InkWell(
        onTap: () {
          ref.read(roleBasedAccessProvider.notifier).state = !isEnabled;
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isEnabled
                ? AppColors.green600.withValues(alpha: 0.15)
                : theme.colorScheme.muted.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isEnabled
                  ? AppColors.green600.withValues(alpha: 0.5)
                  : theme.colorScheme.border,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isEnabled ? Icons.lock_rounded : Icons.lock_open_rounded,
                size: 14,
                color: isEnabled
                    ? AppColors.green600
                    : theme.colorScheme.mutedForeground,
              ),
              const SizedBox(width: 6),
              Text(
                'Roles',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isEnabled
                      ? AppColors.green600
                      : theme.colorScheme.mutedForeground,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                width: 32,
                height: 18,
                decoration: BoxDecoration(
                  color: isEnabled
                      ? AppColors.green600
                      : theme.colorScheme.muted,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  alignment: isEnabled
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    width: 14,
                    height: 14,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPersonaSelector(ShadThemeData theme, UserPersona currentPersona) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.muted.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: theme.colorScheme.border,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: UserPersona.values.map((persona) {
          final isSelected = persona == currentPersona;
          return Tooltip(
            message: persona.description,
            child: InkWell(
              onTap: () {
                ref.read(personaProvider.notifier).state = persona;
                // Reset to default tab for the new persona
                setState(() {
                  _selectedIndex = persona.defaultTabIndex;
                });
              },
              borderRadius: BorderRadius.circular(6),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.lava600
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      persona.icon,
                      size: 16,
                      color: isSelected
                          ? Colors.white
                          : theme.colorScheme.foreground,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      persona.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected
                            ? Colors.white
                            : theme.colorScheme.foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTab({
    required IconData icon,
    required String label,
    required int index,
  }) {
    final isSelected = _selectedIndex == index;
    final theme = ShadTheme.of(context);

    return TextButton.icon(
      onPressed: () => setState(() => _selectedIndex = index),
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: TextButton.styleFrom(
        backgroundColor: isSelected ? theme.colorScheme.secondary : Colors.transparent,
        foregroundColor: isSelected ? theme.colorScheme.secondaryForeground : theme.colorScheme.foreground,
      ),
    );
  }
}
