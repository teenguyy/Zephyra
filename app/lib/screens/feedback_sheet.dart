import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data_hub.dart';
import '../theme.dart';
import 'widgets.dart';

const _categories = ['Bug', 'Idea', 'Hardware', 'Design', 'Other'];
const _ratingText = ['Tap to rate', 'Poor', 'Fair', 'Good', 'Very good', 'Excellent'];

String _two(int n) => n.toString().padLeft(2, '0');
String feedbackTime(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';
String _date(DateTime t) => '${t.year}-${_two(t.month)}-${_two(t.day)} ${feedbackTime(t)}';

/// Opens the feedback form as a bottom sheet.
Future<void> showFeedbackSheet(BuildContext context, DataHub hub) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.z.card,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
        child: _FeedbackSheet(hub: hub),
      ),
    );

class _FeedbackSheet extends StatefulWidget {
  final DataHub hub;
  const _FeedbackSheet({required this.hub});

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  int _rating = 0;
  String _cat = 'Idea';
  bool _details = true;
  bool _copied = false;
  String? _error;
  String? _out;
  final _text = TextEditingController();
  final _name = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final hub = widget.hub;
    final txt = _text.text.trim();
    if (_rating == 0 && txt.isEmpty) {
      setState(() => _error = 'Add a rating or a comment first.');
      return;
    }
    final e = FeedbackEntry(
        time: DateTime.now(), rating: _rating, category: _cat, text: txt, name: _name.text.trim());
    final b = StringBuffer()
      ..writeln('ZEPHYRA feedback')
      ..writeln('Date: ${_date(e.time)}')
      ..writeln('Rating: ${e.rating > 0 ? '${e.rating}/5' : 'not rated'}')
      ..writeln('Type: ${e.category}');
    if (e.name.isNotEmpty) b.writeln('From: ${e.name}');
    b.write('Comment: ${e.text.isEmpty ? '(none)' : e.text}');
    if (_details) {
      b
        ..writeln()
        ..writeln('---')
        ..write('App: v0.6.0 (${hub.demo ? 'demo data' : 'live'}) · theme ${hub.themeMode.value.name}'
            ' · reading every ${hub.podIntervalSec} s · alert level ${hub.alertThreshold.round()}'
            ' · pod ${hub.podBattery ?? '--'}% · pendant ${hub.pendantBattery ?? '--'}%');
    }
    Haptics.tap();
    await hub.addFeedback(e);
    if (mounted) setState(() => _out = b.toString());
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final title = TextStyle(color: z.text, fontSize: 20, fontWeight: FontWeight.w700);
    final body = TextStyle(color: z.muted, fontSize: ZType.body, height: 1.4);
    final out = _out;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: out != null
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text('Thanks for the feedback!', style: title),
              const SizedBox(height: 8),
              Text(
                  "It's saved on this phone under Settings → Feedback. "
                  'Copy it and send it to the ZEPHYRA team.',
                  style: body),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: z.bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: z.line)),
                child: SelectableText(out,
                    style: TextStyle(color: z.text, fontSize: ZType.caption, fontFamily: 'monospace', height: 1.4)),
              ),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                    child: OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close'))),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: out));
                      Haptics.tap();
                      if (mounted) setState(() => _copied = true);
                    },
                    icon: Icon(_copied ? Icons.check : Icons.copy),
                    label: Text(_copied ? 'Copied' : 'Copy'),
                  ),
                ),
              ]),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text('Send feedback', style: title),
              const SizedBox(height: 6),
              Text('How is ZEPHYRA working for you?', style: body),
              const SizedBox(height: 8),
              Row(children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    onPressed: () {
                      Haptics.toggle();
                      setState(() => _rating = i);
                    },
                    icon: Icon(i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 34, color: i <= _rating ? z.warn : z.muted),
                  ),
                const SizedBox(width: 4),
                Flexible(
                    child: Text(_ratingText[_rating],
                        style: TextStyle(color: z.muted, fontWeight: FontWeight.w600, fontSize: ZType.label))),
              ]),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in _categories)
                  ChoiceChip(
                    label: Text(c),
                    selected: _cat == c,
                    onSelected: (_) {
                      Haptics.toggle();
                      setState(() => _cat = c);
                    },
                  ),
              ]),
              const SizedBox(height: 14),
              TextField(
                controller: _text,
                maxLines: 4,
                minLines: 3,
                style: TextStyle(color: z.text),
                decoration: const InputDecoration(
                  hintText: "What worked, what didn't, or what you'd like to see…",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _name,
                style: TextStyle(color: z.text),
                decoration: const InputDecoration(hintText: 'Your name (optional)', border: OutlineInputBorder()),
              ),
              CheckboxListTile(
                value: _details,
                onChanged: (v) => setState(() => _details = v ?? true),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text('Include app details (version, settings, battery)',
                    style: TextStyle(color: z.muted, fontSize: ZType.label)),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: TextStyle(color: z.bad, fontSize: ZType.label)),
                ),
              Row(children: [
                Expanded(
                    child: OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel'))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton(onPressed: _submit, child: const Text('Submit'))),
              ]),
            ]),
    );
  }
}
