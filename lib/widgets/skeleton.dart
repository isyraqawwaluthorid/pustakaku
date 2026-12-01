import 'package:flutter/material.dart';

import '../core/extensions.dart';

/// Kotak kerangka berdenyut sebagai penanda konten yang sedang dimuat.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 14, this.radius = 6});

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_c),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: p.paperDeep,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// Kerangka beranda bebas overflow untuk layar sempit maupun lebar.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Skeleton(height: 162, radius: 26),
          const SizedBox(height: 18),
          const Align(
            alignment: Alignment.centerLeft,
            child: Skeleton(width: 150, height: 20),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, _) => const Skeleton(width: 88, height: 88, radius: 22),
            ),
          ),
          const SizedBox(height: 18),
          const Skeleton(height: 148, radius: 24),
          const SizedBox(height: 14),
          const Align(
            alignment: Alignment.centerLeft,
            child: Skeleton(width: 160, height: 20),
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Expanded(child: Skeleton(height: 220, radius: 20)),
              SizedBox(width: 14),
              Expanded(child: Skeleton(height: 220, radius: 20)),
            ],
          ),
        ],
      );
}
