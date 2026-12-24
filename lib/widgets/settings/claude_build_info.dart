import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// LOCAL: version, build time and newest contained upstream commit of the "Claude" build, shown
/// like in the SmartTube Claude variant. The values are passed in by claude-build.sh; without them
/// (plain `flutter build`, tests) nothing is shown.
class ClaudeBuildInfo extends StatelessWidget {
  static const Color _green = Color(0xFF2FD655);
  static const Color _grey = Color(0xFFAAAAAA);
  static const int _buildTime = int.fromEnvironment('CLAUDE_BUILD_TIME');
  static const int _upstreamTime = int.fromEnvironment('CLAUDE_UPSTREAM_TIME');
  static const String _upstreamCommit = String.fromEnvironment('CLAUDE_UPSTREAM_COMMIT');

  final int buildTime;
  final int upstreamTime;
  final String upstreamCommit;

  const ClaudeBuildInfo({
    super.key,
    this.buildTime = _buildTime,
    this.upstreamTime = _upstreamTime,
    this.upstreamCommit = _upstreamCommit,
  });

  static String _formatTime(int seconds) =>
      DateFormat('dd.MM.yyyy HH:mm').format(DateTime.fromMillisecondsSinceEpoch(seconds * 1000));

  @override
  Widget build(BuildContext context) {
    if (buildTime == 0) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snapshot) => _row(
              Icons.info_outline,
              'LTvLauncher ${snapshot.data?.version ?? ''} Claude',
              const TextStyle(color: _green, fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
          _row(Icons.build_outlined, _formatTime(buildTime), const TextStyle(color: _grey, fontSize: 12)),
          _row(
            Icons.commit,
            upstreamTime > 0 ? '${_formatTime(upstreamTime)}  $upstreamCommit' : 'unknown',
            const TextStyle(color: _grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String text, TextStyle style) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Icon(icon, color: _green, size: 14),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
        ),
      );
}
