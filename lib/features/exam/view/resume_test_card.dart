import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/aura.dart';
import '../../../core/widgets/aura/aura_widgets.dart';
import '../data/exam_draft.dart';

/// Shown on the dashboard and the mock tab while a test is unfinished.
class ResumeTestCard extends ConsumerWidget {
  /// Space below the card, so nothing is left behind when there is no card.
  final double gap;
  const ResumeTestCard({super.key, this.gap = 14});

  Future<void> _discard(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard this test?'),
        content: const Text(
            'Your answers for it will be deleted and it will not be scored.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: ctx.aura.danger),
            child: const Text('Discard'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: FilledButton.styleFrom(minimumSize: const Size(110, 48)),
            child: const Text('Keep it'),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(examDraftProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = context.aura;
    final d = ref.watch(examDraftProvider);
    if (d == null || d.answered == 0) return const SizedBox.shrink();
    void resume() => context.push('/mock-test/resume/draft', extra: d);

    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: a.tint,
          borderRadius: BorderRadius.circular(AuraSpace.radius),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Eyebrow('Unfinished test', color: a.onTint)),
                IconButton(
                  tooltip: 'Discard this test',
                  onPressed: () => _discard(context, ref),
                  icon: Icon(CupertinoIcons.xmark, size: 17, color: a.onTint),
                ),
              ]),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AuraType.serif(20, a.onTint, height: 1.25)),
                    const SizedBox(height: 4),
                    Text(draftSummary(d),
                        style: AuraType.sans(13.5, a.onTint, height: 1.4)),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: resume,
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48)),
                      child: const Text('Continue'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
