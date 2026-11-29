import 'package:material_ui/material_ui.dart';

import '../../../constants/color_const.dart';
import '../../../extensions/logger_extension.dart';
import '../../atoms/indicators/custom_simmer_widget.dart';

typedef LibraryLoader = Future<void> Function();
typedef DeferredWidgetBuilder = Widget Function();

/// A widget that asynchronously loads a deferred library before rendering the target widget.
class DeferredLoaderWidget extends StatefulWidget {
  final LibraryLoader loader;
  final DeferredWidgetBuilder builder;
  final Widget? placeholder;

  const DeferredLoaderWidget({
    super.key,
    required this.loader,
    required this.builder,
    this.placeholder,
  });

  @override
  State<DeferredLoaderWidget> createState() => _DeferredLoaderWidgetState();
}

class _DeferredLoaderWidgetState extends State<DeferredLoaderWidget> {
  late Future<void> _loadingFuture;

  @override
  void initState() {
    super.initState();
    _loadingFuture = widget.loader();
  }

  @override
  void didUpdateWidget(covariant DeferredLoaderWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loader != widget.loader) {
      _loadingFuture = widget.loader();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loadingFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done && !snapshot.hasError) {
          try {
            return widget.builder();
          } catch (e, st) {
            AppLog.e(
              'DeferredLoaderWidget builder error: $e',
              tag: 'DeferredLoaderWidget',
              error: e,
              stackTrace: st,
            );
            return Scaffold(
              backgroundColor: ColorConst.scaffoldBg,
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 56,
                        color: ColorConst.red,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'SECTOR BUILD FAILURE // $e',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: ColorConst.red,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
        }
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: ColorConst.scaffoldBg,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 56,
                      color: ColorConst.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'SECTOR LOAD FAILURE // ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: ColorConst.red,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return widget.placeholder ?? const _DeferredLoadingShimmer();
      },
    );
  }
}

class _DeferredLoadingShimmer extends StatelessWidget {
  const _DeferredLoadingShimmer();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorConst.scaffoldBg,
      body: SafeArea(
        child: CustomSimmerWidget(
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _shimmerBox(width: 180, height: 24, radius: 8),
                    _shimmerBox(width: 36, height: 36, radius: 18),
                  ],
                ),
                const SizedBox(height: 24),
                _shimmerBox(width: double.infinity, height: 160, radius: 16),
                const SizedBox(height: 20),
                _shimmerBox(width: 140, height: 18, radius: 6),
                const SizedBox(height: 12),
                _shimmerBox(width: double.infinity, height: 84, radius: 12),
                const SizedBox(height: 12),
                _shimmerBox(width: double.infinity, height: 84, radius: 12),
                const SizedBox(height: 12),
                _shimmerBox(width: 220, height: 16, radius: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _shimmerBox({
    required double width,
    required double height,
    required double radius,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: ColorConst.lineGrey,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
