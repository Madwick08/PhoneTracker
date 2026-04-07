import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../core/theme/app_theme.dart';

class LoadingSkeleton extends StatelessWidget {
  final double height;
  final double? width;
  final double borderRadius;

  const LoadingSkeleton({
    super.key,
    required this.height,
    this.width,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE8E0F0),
      highlightColor: const Color(0xFFF5F0FF),
      child: Container(
        height: height,
        width: width ?? double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LoadingSkeleton(height: 56, borderRadius: 16),
          const SizedBox(height: 20),
          const LoadingSkeleton(height: 200),
          const SizedBox(height: 16),
          Row(children: const [
            Expanded(child: LoadingSkeleton(height: 100)),
            SizedBox(width: 16),
            Expanded(child: LoadingSkeleton(height: 100)),
          ]),
          const SizedBox(height: 16),
          const LoadingSkeleton(height: 80),
          const SizedBox(height: 12),
          const LoadingSkeleton(height: 80),
          const SizedBox(height: 12),
          const LoadingSkeleton(height: 80),
        ],
      ),
    );
  }
}

class ContactListSkeleton extends StatelessWidget {
  const ContactListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: List.generate(
          3,
          (i) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Shimmer.fromColors(
              baseColor: const Color(0xFFE8E0F0),
              highlightColor: const Color(0xFFF5F0FF),
              child: Container(
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                                height: 14,
                                width: 120,
                                color: Colors.white),
                            const SizedBox(height: 8),
                            Container(
                                height: 10,
                                width: 80,
                                color: Colors.white),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
