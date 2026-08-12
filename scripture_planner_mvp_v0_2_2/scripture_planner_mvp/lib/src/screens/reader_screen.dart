import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../models/reading_plan.dart';
import '../services/scripture_service.dart';
import '../services/tts_service.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    required this.controller,
    required this.planId,
    required this.assignmentIndex,
    super.key,
  });

  final AppController controller;
  final String planId;
  final int assignmentIndex;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final TtsService _tts = TtsService();
  late Future<List<ScriptureTextResult>> _passagesFuture;
  List<TtsVoiceOption> _voices = const <TtsVoiceOption>[];
  String? _selectedVoiceKey;
  late BibleTranslation _translation;
  double _speechRate = 0.45;
  bool _isSpeaking = false;

  ReadingPlan? get _plan => widget.controller.plans
      .where((plan) => plan.id == widget.planId)
      .firstOrNull;

  ScheduledReading? get _reading {
    final plan = _plan;
    if (plan == null || widget.assignmentIndex >= plan.assignments.length) {
      return null;
    }
    return plan.assignments[widget.assignmentIndex];
  }

  @override
  void initState() {
    super.initState();
    final plan = _plan;
    final reading = _reading;
    _translation = reading?.effectiveTranslation(
          plan?.defaultTranslation ?? BibleTranslation.kjv,
        ) ??
        BibleTranslation.kjv;
    _passagesFuture = _loadPassages();
    _loadVoices();
  }

  @override
  void dispose() {
    unawaited(_tts.stop());
    super.dispose();
  }

  Future<void> _loadVoices() async {
    try {
      final voices = await _tts.getVoices();
      if (!mounted) return;
      setState(() {
        _voices = voices;
        if (voices.isNotEmpty) _selectedVoiceKey ??= voices.first.key;
      });
    } catch (_) {
      // The device default voice remains available even if enumeration fails.
    }
  }

  Future<List<ScriptureTextResult>> _loadPassages() async {
    final reading = _reading;
    if (reading == null) {
      throw const ScriptureUnavailableException(
        'This scheduled reading is unavailable.',
      );
    }
    if (!widget.controller.isTranslationInstalled(_translation)) {
      throw ScriptureUnavailableException(
        '${_translation.label} is not installed. Tap the download icon beside the version selector.',
      );
    }

    final service = scriptureServiceFor(_translation);
    final results = <ScriptureTextResult>[];
    for (final reference in reading.references) {
      results.add(await service.getPassage(reference));
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    final reading = _reading;
    if (plan == null || reading == null) {
      return const Scaffold(body: Center(child: Text('Plan not found.')));
    }

    final installed = widget.controller.isTranslationInstalled(_translation);
    return Scaffold(
      appBar: AppBar(
        title: Text(reading.references.map((item) => item.display).join(', ')),
      ),
      body: FutureBuilder<List<ScriptureTextResult>>(
        future: _passagesFuture,
        builder: (context, snapshot) {
          final passages = snapshot.data ?? <ScriptureTextResult>[];
          final speechText = passages
              .map((item) => '${item.reference}. ${item.text}')
              .join('\n');

          return Column(
            children: <Widget>[
              Material(
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      DropdownButton<BibleTranslation>(
                        value: _translation,
                        hint: const Text('Bible version'),
                        items: BibleTranslation.values
                            .map(
                              (translation) => DropdownMenuItem(
                                value: translation,
                                child: Text(translation.shortLabel),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) _changeTranslation(value);
                        },
                      ),
                      if (!installed)
                        IconButton.filledTonal(
                          tooltip: 'Install ${_translation.label}',
                          onPressed: _installSelectedTranslation,
                          icon: const Icon(Icons.download_outlined, size: 20),
                        ),
                      FilledButton.icon(
                        onPressed: snapshot.hasData &&
                                speechText.isNotEmpty &&
                                !_isSpeaking
                            ? () => _startListening(speechText)
                            : null,
                        icon: Icon(
                          _isSpeaking ? Icons.graphic_eq : Icons.play_arrow,
                        ),
                        label: Text(_isSpeaking ? 'Reading…' : 'Listen'),
                      ),
                      IconButton.filledTonal(
                        tooltip: _isSpeaking
                            ? 'Stop narration'
                            : 'Narration is not playing',
                        onPressed: _isSpeaking ? _stopListening : null,
                        icon: const Icon(Icons.stop),
                      ),
                      DropdownButton<double>(
                        value: _speechRate,
                        items: const <DropdownMenuItem<double>>[
                          DropdownMenuItem(value: 0.35, child: Text('0.75×')),
                          DropdownMenuItem(value: 0.45, child: Text('1×')),
                          DropdownMenuItem(value: 0.55, child: Text('1.25×')),
                          DropdownMenuItem(value: 0.65, child: Text('1.5×')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _speechRate = value);
                          }
                        },
                      ),
                      if (_voices.isNotEmpty)
                        SizedBox(
                          width: 260,
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: _selectedVoiceKey,
                            hint: const Text('Voice'),
                            items: _voices
                                .map(
                                  (voice) => DropdownMenuItem<String>(
                                    value: voice.key,
                                    child: Row(
                                      children: <Widget>[
                                        Expanded(
                                          child: Text(
                                            voice.label,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (voice.networkRequired) ...<Widget>[
                                          const SizedBox(width: 6),
                                          const Icon(Icons.cloud_outlined, size: 16),
                                        ],
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedVoiceKey = value);
                              }
                            },
                          ),
                        )
                      else
                        IconButton(
                          tooltip: 'Voice installation information',
                          onPressed: _showVoiceHelp,
                          icon: const Icon(Icons.record_voice_over_outlined),
                        ),
                      FilledButton.tonalIcon(
                        onPressed: () async {
                          await widget.controller.toggleReading(
                            plan.id,
                            widget.assignmentIndex,
                          );
                          if (mounted) setState(() {});
                        },
                        icon: Icon(reading.completed ? Icons.undo : Icons.check),
                        label: Text(
                          reading.completed ? 'Mark incomplete' : 'Complete',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _buildReadingBody(snapshot, passages),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildReadingBody(
    AsyncSnapshot<List<ScriptureTextResult>> snapshot,
    List<ScriptureTextResult> passages,
  ) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      return _ErrorState(
        message: snapshot.error.toString(),
        onRetry: () => setState(() => _passagesFuture = _loadPassages()),
      );
    }

    return SelectionArea(
      child: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: passages.length,
        separatorBuilder: (_, _) => const Divider(height: 40),
        itemBuilder: (context, index) {
          final passage = passages[index];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    passage.reference,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  if (passage.notice != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Card(
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(passage.notice!),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    passage.text,
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(height: 1.75),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _startListening(String speechText) async {
    if (_isSpeaking) return;

    try {
      await _tts.setRate(_speechRate);
      final voice = _voices
          .where((item) => item.key == _selectedVoiceKey)
          .firstOrNull;
      if (voice != null) await _tts.setVoice(voice);
      if (!mounted) return;
      setState(() => _isSpeaking = true);
      await _tts.speak(speechText);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Narration could not continue: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSpeaking = false);
    }
  }

  Future<void> _stopListening() async {
    if (!_isSpeaking) return;
    setState(() => _isSpeaking = false);

    try {
      await _tts.stop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not stop narration: $error')),
        );
      }
    }
  }

  Future<void> _changeTranslation(BibleTranslation value) async {
    setState(() {
      _translation = value;
      _passagesFuture = _loadPassages();
    });
    if (widget.controller.isTranslationInstalled(value)) {
      await widget.controller.setReadingTranslation(
        widget.planId,
        widget.assignmentIndex,
        value,
      );
    }
  }

  Future<void> _installSelectedTranslation() async {
    if (_translation == BibleTranslation.nlt &&
        !NltScriptureService.isConfigured) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Connect NLT first'),
          content: const Text(
            'NLT is copyrighted. The MVP cannot bundle a full offline NLT file. '
            'Configure the protected NLT API described in docs/NLT_SETUP.md. '
            'After that, the install button enables NLT access and chapters can '
            'be loaded on demand.',
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Understood'),
            ),
          ],
        ),
      );
      return;
    }

    await widget.controller.installTranslation(_translation);
    await widget.controller.setReadingTranslation(
      widget.planId,
      widget.assignmentIndex,
      _translation,
    );
    if (!mounted) return;
    setState(() => _passagesFuture = _loadPassages());
  }

  Future<void> _showVoiceHelp() async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Install a reading voice'),
        content: const Text(
          'Bible versions and voices are separate. Bible text is managed by '
          'Scripture Planner, while voice packs are installed by Android or '
          'Windows. Install an English text-to-speech voice in your device '
          'settings, then reopen this reader to select it.',
        ),
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.menu_book_outlined, size: 54),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }
}
