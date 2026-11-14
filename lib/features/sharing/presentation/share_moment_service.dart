import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/app_logger.dart';
import '../domain/share_moment.dart';

/// Shares a [ShareMoment] through the system share sheet: the card as an
/// image plus the text (with the store link). Falls back to the text
/// alone if the image can't be made.
abstract final class ShareMomentService {
  /// [cardBoundary] is the RepaintBoundary around the visible ShareCard.
  /// [origin] anchors the share sheet on iPad.
  static Future<void> share(
    ShareMoment moment, {
    RenderRepaintBoundary? cardBoundary,
    Rect? origin,
  }) async {
    final image = cardBoundary == null ? null : await _capture(cardBoundary);

    await SharePlus.instance.share(
      ShareParams(
        subject: moment.shareSubject,
        text: moment.shareText,
        files: image == null ? null : [image],
        sharePositionOrigin: origin,
      ),
    );
  }

  static Future<XFile?> _capture(RenderRepaintBoundary boundary) async {
    try {
      // About 1080 px wide for a card shown ~300 px wide.
      final image = await boundary.toImage(pixelRatio: 3.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (bytes == null) return null;

      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/streakflow_share.png');
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      return XFile(file.path, mimeType: 'image/png');
    } catch (error) {
      AppLogger.log('[Share] Could not make the image: $error');
      return null;
    }
  }
}
