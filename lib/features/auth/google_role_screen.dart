import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../core/theme/app_theme.dart';

class GoogleRoleScreen extends StatefulWidget {
  const GoogleRoleScreen({super.key});

  @override
  State<GoogleRoleScreen> createState() => _GoogleRoleScreenState();
}

class _GoogleRoleScreenState extends State<GoogleRoleScreen> {
  String _role = 'buyer';
  bool _loading = false;

  Future<void> _continue() async {
    setState(() => _loading = true);

    try {
      await AuthService().completeGoogleProfile(role: _role);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to create profile: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Widget _roleCard({
    required String role,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final selected = _role == role;

    return Card(
      color: selected
          ? AppTheme.primary.withValues(alpha: 0.10)
          : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected
              ? AppTheme.primary
              : Colors.grey.shade300,
          width: selected ? 2 : 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(20),
        leading: Icon(
          icon,
          size: 36,
          color: AppTheme.primary,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(description),
        trailing: Icon(
          selected
              ? Icons.check_circle
              : Icons.radio_button_unchecked,
          color: AppTheme.primary,
        ),
        onTap: _loading
            ? null
            : () => setState(() => _role = role),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete your profile'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),

            const Icon(
              Icons.home_work_rounded,
              size: 72,
              color: AppTheme.primary,
            ),

            const SizedBox(height: 24),

            Text(
              'Welcome, ${user?.displayName ?? 'User'}!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              user?.email ?? '',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 32),

            const Text(
              'How would you like to use PropertyPulse?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 16),

            _roleCard(
              role: 'buyer',
              title: 'Buyer',
              description:
                  'Explore, compare and book property viewings.',
              icon: Icons.search_rounded,
            ),

            const SizedBox(height: 12),

            _roleCard(
              role: 'seller',
              title: 'Seller',
              description:
                  'Publish listings and connect with buyers.',
              icon: Icons.real_estate_agent_rounded,
            ),

            const SizedBox(height: 28),

            FilledButton(
              onPressed: _loading ? null : _continue,
              child: _loading
                  ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                  : const Text('Continue'),
            ),

            const SizedBox(height: 12),

            TextButton(
              onPressed: _loading
                  ? null
                  : () async {
                      await AuthService().logout();
                    },
              child: const Text('Sign out'),
            ),
          ],
        ),
      ),
    );
  }
}