import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/core/widgets/in_app_file_preview.dart';
import 'package:printing/printing.dart';

void main() {
  testWidgets('previews remote images inside the app', (tester) async {
    final client = MockClient((request) async {
      expect(request.url, Uri.parse('https://files.example/photo.png'));
      return http.Response.bytes(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADUlEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC',
        ),
        200,
        headers: const {'content-type': 'image/png'},
      );
    });
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showInAppFilePreview(
                context,
                'https://files.example/photo.png',
                client: client,
              ),
              child: const Text('Preview'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('rejects non-HTTPS file links', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showInAppFilePreview(
                  context, 'http://files.example/file.pdf'),
              child: const Text('Preview'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();

    expect(find.text('This file link is invalid.'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('previews authenticated text files and offers download',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showInAppFilePreview(
                context,
                '',
                fileName: 'instructions.txt',
                loadFile: () async => InAppFilePreviewData(
                  bytes: Uint8List.fromList(
                    utf8.encode('First line\nSecond line'),
                  ),
                  fileName: 'instructions.txt',
                  contentType: 'text/plain',
                ),
              ),
              child: const Text('Preview'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();

    expect(find.text('First line\nSecond line'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
  });

  testWidgets('opens the file preview full-screen when requested',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showInAppFilePreview(
                context,
                '',
                fullScreen: true,
                loadFile: () async => InAppFilePreviewData(
                  bytes: Uint8List.fromList(utf8.encode('Long attachment')),
                  fileName: 'attachment.txt',
                  contentType: 'text/plain',
                ),
              ),
              child: const Text('Preview'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();

    expect(tester.widget<Dialog>(find.byType(Dialog)).insetPadding,
        EdgeInsets.zero);
    expect(find.text('Long attachment'), findsOneWidget);
  });

  testWidgets('detects a PDF returned with a .txt filename', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showInAppFilePreview(
                context,
                '',
                fileName: 'legacy-document.txt',
                loadFile: () async => InAppFilePreviewData(
                  bytes: Uint8List.fromList(utf8.encode('%PDF-1.4')),
                  fileName: 'legacy-document.txt',
                  contentType: 'text/plain',
                ),
              ),
              child: const Text('Preview'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Preview'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(PdfPreview), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
  });
}
