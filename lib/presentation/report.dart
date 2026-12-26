import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../data/report_pdf.dart';
import '../domain/viva.dart';
import '../logic/agent.dart';
import 'viva_screens.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key, required this.viva, required this.answers, required this.readiness, required this.fillers});
  final Viva viva;
  final List<Answer> answers;
  final int readiness, fillers;

  /// The fonts are downloaded once, so English and Urdu text both print.
  Future<void> _pdf(BuildContext context, {required bool share}) async {
    try {
      final urdu = viva.language == 'ur-PK';
      final latin = await PdfGoogleFonts.notoSansRegular();
      final arabic = await PdfGoogleFonts.notoNaskhArabicRegular();
      final theme = pw.ThemeData.withFont(base: urdu ? arabic : latin, bold: urdu ? arabic : latin, fontFallback: [latin, arabic]);
      final bytes = await buildReportPdf(title: viva.title, readiness: readiness, fillers: fillers, answers: answers, theme: theme, rtl: urdu);
      if (share) {
        await Printing.sharePdf(bytes: bytes, filename: 'BraveTalk report.pdf');
      } else {
        await Printing.layoutPdf(onLayout: (_) async => bytes, name: 'BraveTalk report');
      }
    } catch (e) {
      if (context.mounted) showMessage(context, 'Could not make the PDF. Check your internet. ($e)');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final words = answers.fold(0, (s, a) => s + a.text.split(RegExp(r'\s+')).length);
    return Scaffold(
      appBar: AppBar(title: const Text('Viva report')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: Text('$readiness%', style: text.displayMedium)),
        const Center(child: Text('viva readiness')),
        Card(
          child: ListTile(
            leading: const Icon(Icons.graphic_eq),
            title: const Text('Speaking habits'),
            subtitle: Text('Filler words: $fillers. Average answer: ${answers.isEmpty ? 0 : (words / answers.length).round()} words.'),
          ),
        ),
        for (final a in answers)
          Card(
            child: ExpansionTile(
              leading: CircleAvatar(backgroundColor: a.score < 6 ? Colors.orange.shade200 : Colors.green.shade200, child: Text('${a.score}')),
              title: Text(a.question),
              subtitle: Text(a.examiner.isEmpty ? a.topic : '${a.examiner} · ${a.topic}'),
              childrenPadding: const EdgeInsets.all(12),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [Text('You said: ${a.text}\n\nFeedback: ${a.feedback}\n\nBetter answer: ${a.modelAnswer}')],
            ),
          ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          icon: const Icon(Icons.download),
          label: const Text('Save or print PDF report'),
          onPressed: () => _pdf(context, share: false),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.picture_as_pdf),
          label: const Text('Share PDF report'),
          onPressed: () => _pdf(context, share: true),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.share),
          label: const Text('Share score card'),
          onPressed: () => SharePlus.instance.share(ShareParams(
              text: 'BraveTalk score card\nReadiness: $readiness%\nQuestions answered: ${answers.length}')),
        ),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
      ]),
    );
  }
}
