import 'package:flutter/material.dart';

class DashboardAction {
  const DashboardAction(this.label, this.icon, this.onTap);

  final String label;
  final IconData icon;
  final VoidCallback onTap;
}

/// The row of buttons at the top of the recruiter and company dashboards.
class DashboardActions extends StatelessWidget {
  const DashboardActions({super.key, required this.actions});

  final List<DashboardAction> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final action in actions)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2B7FD0),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: action.onTap,
              icon: Icon(action.icon, size: 18),
              label: Text(action.label),
            ),
        ],
      ),
    );
  }
}
