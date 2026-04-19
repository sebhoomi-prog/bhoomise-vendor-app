import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/admin_surface.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/admin_hub_app_bar.dart';

/// Retailer **Quick sale** — dense form card (mock JSON).
class QuickSalePage extends StatelessWidget {
  const QuickSalePage({super.key});

  Future<Map<String, dynamic>> _load() async {
    final raw = await rootBundle.loadString(
      'assets/mock_api/store/quick_sale.json',
    );
    final m = jsonDecode(raw) as Map<String, dynamic>;
    return m['data'] as Map<String, dynamic>? ?? {};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminSurface.background,
      appBar: const AdminHubAppBar(
        title: 'Quick sale',
        modeBadgeText: 'STORE',
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _load(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = snap.data!;
          final fields = (d['fields'] as List<dynamic>? ?? [])
              .map((e) => e as Map<String, dynamic>)
              .toList();
          return SingleChildScrollView(
            padding: AdminSurface.pagePadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'OFFLINE SALES',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AdminSurface.eyebrow,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  d['title'] as String? ?? 'Log offline sale',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AdminSurface.headline,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  d['subtitle'] as String? ?? '',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AdminSurface.headline.withValues(alpha: 0.65),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(DesignTokens.spaceLg),
                  decoration: BoxDecoration(
                    color: AdminSurface.darkCard,
                    borderRadius: BorderRadius.circular(DesignTokens.radiusXl),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AdminSurface.limeAccent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'INPUT',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF161F00),
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      for (final f in fields) ...[
                        Text(
                          f['label'] as String? ?? '',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: AdminSurface.onDarkMuted,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          enabled: false,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: f['type'] == 'number' ? '0' : 'Select…',
                            hintStyle: TextStyle(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.08),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                DesignTokens.radiusMd,
                              ),
                              borderSide: const BorderSide(
                                color: Colors.white24,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                DesignTokens.radiusMd,
                              ),
                              borderSide: const BorderSide(
                                color: Colors.white24,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AdminSurface.limeAccent,
                          foregroundColor: const Color(0xFF161F00),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              DesignTokens.radiusXl,
                            ),
                          ),
                        ),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                d['sync_message'] as String? ?? 'Synced',
                              ),
                            ),
                          );
                        },
                        child: const Text(
                          'Record sale',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AdminSurface.onDarkMuted,
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              DesignTokens.radiusXl,
                            ),
                          ),
                        ),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                d['sync_message'] as String? ?? 'Synced',
                              ),
                            ),
                          );
                        },
                        child: const Text('Sync to central inventory'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
