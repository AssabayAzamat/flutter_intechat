import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerCard extends StatelessWidget {
  final double height;
  final double? width;
  final BorderRadius? borderRadius;

  const ShimmerCard({
    super.key,
    required this.height,
    this.width,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFF1E293B),
      highlightColor: const Color(0xFF334155),
      child: Container(
        height: height,
        width: width ?? double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: borderRadius ?? BorderRadius.circular(12),
        ),
      ),
    );
  }
}

class ChatListShimmer extends StatelessWidget {
  const ChatListShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: 8,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              // Avatar
              const ShimmerCard(
                height: 50,
                width: 50,
                borderRadius: BorderRadius.all(Radius.circular(25)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerCard(
                      height: 16,
                      width: MediaQuery.of(context).size.width * 0.4,
                    ),
                    const SizedBox(height: 8),
                    ShimmerCard(
                      height: 14,
                      width: MediaQuery.of(context).size.width * 0.6,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ConferenceCardShimmer extends StatelessWidget {
  const ConferenceCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header banner
          const ShimmerCard(height: 120),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                ShimmerCard(
                  height: 20,
                  width: MediaQuery.of(context).size.width * 0.7,
                ),
                const SizedBox(height: 12),
                // Details
                ShimmerCard(
                  height: 14,
                  width: MediaQuery.of(context).size.width * 0.5,
                ),
                const SizedBox(height: 8),
                ShimmerCard(
                  height: 14,
                  width: MediaQuery.of(context).size.width * 0.6,
                ),
                const SizedBox(height: 16),
                // Buttons row
                Row(
                  children: [
                    Expanded(child: ShimmerCard(height: 45)),
                    const SizedBox(width: 12),
                    Expanded(child: ShimmerCard(height: 45)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
