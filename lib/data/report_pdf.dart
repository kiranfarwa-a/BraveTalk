import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;

import '../domain/models.dart';

/// Builds the viva report as a PDF file.
Future<Uint8List> buildReportPdf(
    {required String title, required int readiness, required int fillers, required List<Answer> answers, pw.ThemeData? theme, bool rtl = false}) {
  final doc = pw.Document(theme: theme);
  doc.addPage(pw.MultiPage(
    textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
    build: (_) => [
      pw.Header(level: 0, text: 'BraveTalk viva report'),
      pw.Paragraph(text: title),
      pw.Paragraph(text: 'Readiness: $readiness%    Questions: ${answers.length}    Filler words: $fillers'),
      for (final (i, a) in answers.indexed) ...[
        pw.Header(level: 1, text: 'Question ${i + 1}${a.examiner.isEmpty ? '' : ' (${a.examiner})'}  -  ${a.score}/10'),
        pw.Paragraph(text: a.question),
        pw.Paragraph(text: 'Your answer: ${a.text}'),
        pw.Paragraph(text: 'Feedback: ${a.feedback}'),
        pw.Paragraph(text: 'Better answer: ${a.modelAnswer}'),
      ],
      pw.Paragraph(text: 'AI scores can be wrong. Check important answers with your course material.'),
    ],
  ));
  return doc.save();
}
