import 'package:flutter/material.dart';

import 'auth.dart';
import 'theme.dart';

/// Tawarkan login sekali saat aplikasi dibuka, setelah splash selesai.
Future<void> maybeShowLoginPrompt(BuildContext context) async {
  if (!auth.isConfigured || auth.isSignedIn) return;

  final wantsLogin = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _LoginPromptSheet(),
  );
  if (wantsLogin != true || !context.mounted) return;

  final error = await auth.signInWithGoogle();
  if (error != null && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }
}

class _LoginPromptSheet extends StatelessWidget {
  const _LoginPromptSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        decoration: BoxDecoration(
          color: C.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: C.line),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 42,
            height: 4,
            margin: const EdgeInsets.only(bottom: 22),
            decoration: BoxDecoration(
              color: C.line,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: C.gradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: C.primary.withValues(alpha: .28),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.cloud_sync_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Simpan patunganmu',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: C.text,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -.4,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Masuk dengan Google supaya riwayat otomatis dicadangkan dan '
            'bisa dibuka di perangkat lain.',
            textAlign: TextAlign.center,
            style: TextStyle(color: C.muted, height: 1.45, fontSize: 13.5),
          ),
          const SizedBox(height: 20),
          const _Benefit(
            icon: Icons.history_rounded,
            text: 'Riwayat tersimpan di akun',
          ),
          const SizedBox(height: 10),
          const _Benefit(
            icon: Icons.workspace_premium_outlined,
            text: 'Premium mengikuti akun yang sama',
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.login_rounded, size: 20),
              label: const Text('Masuk dengan Google'),
              style: FilledButton.styleFrom(
                backgroundColor: C.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Nanti saja',
              style: TextStyle(color: C.muted),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: C.primary.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, color: C.primarySoft, size: 17),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(color: C.muted, fontSize: 13),
        ),
      ),
    ]);
  }
}
