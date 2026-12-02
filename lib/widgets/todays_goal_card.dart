import 'package:flutter/material.dart';

import '../core/extensions.dart';
import 'editorial_card.dart';
import 'literary_illustrations.dart';

/// Kartu "Target Hari Ini" / "Today's Goal" yang menghitung waktu baca otomatis.
class TodaysGoalCard extends StatelessWidget {
  const TodaysGoalCard({
    super.key,
    required this.readSeconds,
    required this.goalMinutes,
  });

  final int readSeconds;
  final int goalMinutes;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final goalSeconds = (goalMinutes * 60).clamp(1, 10800);
    final progress = (readSeconds / goalSeconds).clamp(0.0, 1.0);
    final goalReached = readSeconds >= goalSeconds;

    return EditorialCard(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      goalReached ? Icons.verified_rounded : Icons.track_changes_rounded,
                      size: 19,
                      color: goalReached ? p.primary : p.ink,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        goalReached ? s.goalReached : s.todaysGoal,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleSmall?.copyWith(fontSize: 15.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  s.readGoalSubtitle(goalMinutes, readSeconds),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(color: p.muted, fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: p.paperDeep,
                          color: goalReached ? p.primary : p.accent,
                          minHeight: 7,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      s.goalUnit(readSeconds ~/ 60, goalMinutes),
                      style: context.text.labelMedium?.copyWith(
                        color: goalReached ? p.primary : p.onAccentSoft,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const CozyBooksTeaIllustration(size: Size(80, 60)),
        ],
      ),
    );
  }
}
