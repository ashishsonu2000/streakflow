import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../core/ui/feedback/feedback_service.dart';
import '../domain/share_moment.dart';
import 'share_card.dart';
import 'share_moment_service.dart';

/// Shows [moment] as a card with a Share button.
///
/// [celebrate]: a moment that just happened (milestone reached,
/// achievement unlocked) gets a celebratory title and haptics; otherwise
/// the dialog is a plain "share this" preview.
Future<void> showShareMomentDialog(
  BuildContext context,
  ShareMoment moment, {
  bool celebrate = false,
}) {
  if (celebrate) {
    FeedbackService.heavyImpact();
    FeedbackService.celebrate();
  }
  return showDialog<void>(
    context: context,
    builder: (_) => ShareMomentDialog(moment: moment, celebrate: celebrate),
  );
}

class ShareMomentDialog extends StatefulWidget {
  const ShareMomentDialog({
    super.key,
    required this.moment,
    this.celebrate = false,
  });

  final ShareMoment moment;
  final bool celebrate;

  @override
  State<ShareMomentDialog> createState() => _ShareMomentDialogState();
}

class _ShareMomentDialogState extends State<ShareMomentDialog> {
  final _cardKey = GlobalKey();
  final _buttonKey = GlobalKey();
  bool _sharing = false;

  String get _title {
    if (!widget.celebrate) {
      return widget.moment.kind == ShareMomentKind.streak
          ? 'Share your streak'
          : 'Share your achievement';
    }
    return widget.moment.kind == ShareMomentKind.streak
        ? 'Milestone reached!'
        : 'Achievement unlocked!';
  }

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      final button =
          _buttonKey.currentContext?.findRenderObject() as RenderBox?;
      await ShareMomentService.share(
        widget.moment,
        cardBoundary: boundary,
        origin: button == null
            ? null
            : button.localToGlobal(Offset.zero) & button.size,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Unable to share right now.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        // Scrolls in landscape, where the square card is taller than
        // the screen allows.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _title,
                textAlign: TextAlign.center,
                style:
                    textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: RepaintBoundary(
                  key: _cardKey,
                  child: ShareCard(moment: widget.moment),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: _buttonKey,
                onPressed: _sharing ? null : _share,
                icon: const Icon(Icons.share_rounded),
                label: const Text('Share'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(widget.celebrate ? 'Keep going' : 'Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
