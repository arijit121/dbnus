import 'package:material_ui/material_ui.dart';

import '../../../constants/color_const.dart';
import '../../../extensions/logger_extension.dart';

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
        return widget.placeholder ??
            const Scaffold(
              backgroundColor: ColorConst.scaffoldBg,
              body: Center(
                child: CircularProgressIndicator(
                  color: ColorConst.baseHexColor,
                  strokeWidth: 2.5,
                ),
              ),
            );
      },
    );
  }
}
