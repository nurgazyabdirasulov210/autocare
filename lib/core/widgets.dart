import 'dart:convert';

import 'package:flutter/material.dart';

import 'enums/job_status.dart';
import 'extensions/extensions.dart';

class Photo extends StatelessWidget {
  const Photo(this.id, {super.key, this.height = 180});
  final String id;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.network(
          'https://images.unsplash.com/photo-$id?w=900&q=75&fit=crop',
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            height: height,
            color: context.colors.surfaceContainerHighest,
            alignment: Alignment.center,
            child: Icon(Icons.directions_car_outlined,
                size: 48, color: context.colors.onSurfaceVariant),
          ),
        ),
      );
}

class LocalOrAssetImage extends StatelessWidget {
  const LocalOrAssetImage({
    super.key,
    this.base64Data,
    this.assetPath = 'assets/car.png',
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.borderRadius,
  });

  final String? base64Data;
  final String assetPath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (base64Data != null && base64Data!.isNotEmpty) {
      try {
        child = Image.memory(
          base64Decode(base64Data!),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => _assetFallback(context),
        );
      } catch (_) {
        child = _assetFallback(context);
      }
    } else {
      child = _assetFallback(context);
    }
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }

  Widget _assetFallback(BuildContext context) => Image.asset(
        assetPath,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => Container(
          width: width,
          height: height,
          color: context.colors.surfaceContainerHighest,
          alignment: Alignment.center,
          child: Icon(Icons.directions_car_outlined,
              size: 40, color: context.colors.onSurfaceVariant),
        ),
      );
}

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.base64Data,
    this.assetPath,
    this.name = '',
    this.radius = 22,
  });

  final String? base64Data;
  final String? assetPath;
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    ImageProvider? image;
    if (base64Data != null && base64Data!.isNotEmpty) {
      try {
        image = MemoryImage(base64Decode(base64Data!));
      } catch (_) {}
    } else if (assetPath != null && assetPath!.isNotEmpty) {
      image = AssetImage(assetPath!);
    }
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: context.colors.secondaryContainer,
      backgroundImage: image,
      child: image == null
          ? Text(
              initial,
              style: TextStyle(
                color: context.colors.onSecondaryContainer,
                fontWeight: FontWeight.w600,
                fontSize: radius * 0.78,
              ),
            )
          : null,
    );
  }
}

class Spec extends StatelessWidget {
  const Spec(this.label, this.value, {super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: context.colors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
}

class CarTitle extends StatelessWidget {
  const CarTitle(this.name, this.year, {super.key});
  final String name;
  final int year;

  @override
  Widget build(BuildContext context) {
    final style = context.textTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w600,
      letterSpacing: -0.6,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(
          '$year',
          style: style?.copyWith(color: context.colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

class BigBar extends StatelessWidget implements PreferredSizeWidget {
  const BigBar(
    this.title,
    this.subtitle, {
    super.key,
    this.actions,
    this.bottom,
  });

  final String title;
  final String subtitle;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(104 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final style = context.textTheme.displaySmall?.copyWith(
      fontSize: 32,
      fontWeight: FontWeight.w600,
      letterSpacing: -1.2,
      height: 1.08,
    );
    return AppBar(
      toolbarHeight: 104,
      actions: actions,
      bottom: bottom,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(
            subtitle,
            style: style?.copyWith(color: context.colors.onSurfaceVariant),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox.expand(
        child: Material(
          color: context.colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: child,
          ),
        ),
      );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key, this.compact = false});
  final JobStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: compact ? 14 : 16, color: status.color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              status.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: status.color,
                fontWeight: FontWeight.w600,
                fontSize: compact ? 11.5 : 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.colors.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40,
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.colors.onSurfaceVariant),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              FilledButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: context.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

void showFullScreenPhoto(
  BuildContext context, {
  required String base64Data,
  String? caption,
}) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: caption != null && caption.isNotEmpty
              ? Text(caption, style: const TextStyle(color: Colors.white))
              : null,
        ),
        body: Center(
          child: InteractiveViewer(
            child: LocalOrAssetImage(
              base64Data: base64Data,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    ),
  );
}
