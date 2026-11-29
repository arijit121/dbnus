import 'dart:async';

import 'package:dbnus/shared/ui/atoms/indicators/custom_simmer_widget.dart';
import 'package:dbnus/shared/ui/organisms/deferred_loader/deferred_loader_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'shows CustomSimmerWidget while loading when no placeholder is provided',
    (WidgetTester tester) async {
      final completer = Completer<void>();

      await tester.pumpWidget(
        MaterialApp(
          home: DeferredLoaderWidget(
            loader: () => completer.future,
            builder: () => const Text('Loaded Content'),
          ),
        ),
      );

      expect(find.byType(CustomSimmerWidget), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Loaded Content'), findsNothing);

      await tester.pump(const Duration(milliseconds: 32));
      expect(find.byType(CustomSimmerWidget), findsOneWidget);

      completer.complete();
      await tester.pumpAndSettle();

      expect(find.text('Loaded Content'), findsOneWidget);
      expect(find.byType(CustomSimmerWidget), findsNothing);
    },
  );

  testWidgets(
    'shows custom placeholder instead of CustomSimmerWidget when provided',
    (WidgetTester tester) async {
      final completer = Completer<void>();

      await tester.pumpWidget(
        MaterialApp(
          home: DeferredLoaderWidget(
            loader: () => completer.future,
            placeholder: const Text('Custom Placeholder'),
            builder: () => const Text('Loaded Content'),
          ),
        ),
      );

      expect(find.text('Custom Placeholder'), findsOneWidget);
      expect(find.byType(CustomSimmerWidget), findsNothing);

      completer.complete();
      await tester.pumpAndSettle();

      expect(find.text('Loaded Content'), findsOneWidget);
    },
  );
}
