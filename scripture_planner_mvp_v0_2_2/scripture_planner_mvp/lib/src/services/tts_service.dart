import 'dart:convert';
import 'dart:io';

import 'package:flutter_tts/flutter_tts.dart';

class TtsVoiceOption {
  const TtsVoiceOption({
    required this.key,
    required this.name,
    required this.locale,
    required this.settings,
    required this.networkRequired,
  });

  final String key;
  final String name;
  final String locale;
  final Map<String, String> settings;
  final bool networkRequired;

  String get label => locale.isEmpty ? name : '$name ($locale)';
}

class TtsService {
  final FlutterTts _tts = FlutterTts();

  bool _configured = false;
  bool _isSpeaking = false;
  double _speechRate = 0.45;
  Process? _windowsSpeechProcess;
  String? _windowsVoiceName;

  bool get isSpeaking => _isSpeaking;

  Future<void> _configure() async {
    if (_configured) return;

    // flutter_tts has a known Windows 11 crash in its native stop() path.
    // Windows therefore uses an isolated System.Speech process below, while
    // Android and the remaining supported platforms keep using flutter_tts.
    if (!Platform.isWindows) {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(_speechRate);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
    }

    _configured = true;
  }

  Future<List<TtsVoiceOption>> getVoices() async {
    await _configure();
    if (Platform.isWindows) return _getWindowsVoices();

    final raw = await _tts.getVoices;
    if (raw is! List) return const <TtsVoiceOption>[];

    final voices = <TtsVoiceOption>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final map = <String, String>{
        for (final entry in item.entries)
          if (entry.value != null) '${entry.key}': '${entry.value}',
      };
      final name = map['name'] ?? map['identifier'] ?? 'System voice';
      final locale = map['locale'] ?? '';
      if (locale.isNotEmpty && !locale.toLowerCase().startsWith('en')) {
        continue;
      }
      final identifier = map['identifier'];
      final settings = <String, String>{
        if (map['name'] != null) 'name': map['name']!,
        if (locale.isNotEmpty) 'locale': locale,
        if (identifier != null) 'identifier': identifier,
      };
      voices.add(
        TtsVoiceOption(
          key: identifier ?? '$name|$locale',
          name: name,
          locale: locale,
          settings: settings,
          networkRequired: map['network_required'] == 'true',
        ),
      );
    }
    voices.sort((left, right) => left.label.compareTo(right.label));
    return voices;
  }

  Future<List<TtsVoiceOption>> _getWindowsVoices() async {
    const script = r'''
Add-Type -AssemblyName System.Speech
$synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
try {
  $voices = @($synth.GetInstalledVoices() | ForEach-Object {
    $info = $_.VoiceInfo
    [PSCustomObject]@{
      name = $info.Name
      locale = $info.Culture.Name
      identifier = $info.Name
      network_required = 'false'
    }
  })
  ConvertTo-Json -InputObject $voices -Compress
}
finally {
  $synth.Dispose()
}
''';

    final result = await Process.run(
      'powershell.exe',
      const <String>[
        '-NoProfile',
        '-NonInteractive',
        '-Command',
        script,
      ],
      runInShell: false,
    );

    if (result.exitCode != 0) return const <TtsVoiceOption>[];
    final output = '${result.stdout}'.trim();
    if (output.isEmpty) return const <TtsVoiceOption>[];

    try {
      final decoded = jsonDecode(output);
      final entries = decoded is List ? decoded : <dynamic>[decoded];
      final voices = <TtsVoiceOption>[];
      for (final entry in entries) {
        if (entry is! Map) continue;
        final name = '${entry['name'] ?? 'Windows voice'}';
        final locale = '${entry['locale'] ?? ''}';
        if (locale.isNotEmpty && !locale.toLowerCase().startsWith('en')) {
          continue;
        }
        voices.add(
          TtsVoiceOption(
            key: name,
            name: name,
            locale: locale,
            settings: <String, String>{
              'name': name,
              if (locale.isNotEmpty) 'locale': locale,
              'identifier': name,
            },
            networkRequired: false,
          ),
        );
      }
      voices.sort((left, right) => left.label.compareTo(right.label));
      return voices;
    } catch (_) {
      return const <TtsVoiceOption>[];
    }
  }

  Future<void> setVoice(TtsVoiceOption voice) async {
    await _configure();
    if (Platform.isWindows) {
      _windowsVoiceName = voice.name;
      return;
    }
    await _tts.setVoice(voice.settings);
  }

  Future<void> speak(String text) async {
    await _configure();
    final normalized = text.trim();
    if (normalized.isEmpty) return;

    if (_isSpeaking) await stop();
    _isSpeaking = true;

    try {
      if (Platform.isWindows) {
        await _speakWithWindowsSystemVoice(normalized);
      } else {
        await _tts.speak(normalized);
      }
    } finally {
      _isSpeaking = false;
    }
  }

  Future<void> _speakWithWindowsSystemVoice(String text) async {
    final tempDirectory = await Directory.systemTemp.createTemp(
      'scripture_planner_tts_',
    );
    final textFile = File('${tempDirectory.path}\\reading.txt');
    final scriptFile = File('${tempDirectory.path}\\speak.ps1');

    await textFile.writeAsString(text, encoding: utf8, flush: true);
    await scriptFile.writeAsString(
      _windowsSpeechScript,
      encoding: utf8,
      flush: true,
    );

    final windowsRate = ((_speechRate - 0.45) * 20).round().clamp(-10, 10);
    final arguments = <String>[
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      scriptFile.path,
      '-TextPath',
      textFile.path,
      '-Rate',
      '$windowsRate',
      if (_windowsVoiceName != null) ...<String>[
        '-VoiceName',
        _windowsVoiceName!,
      ],
    ];

    final process = await Process.start(
      'powershell.exe',
      arguments,
      runInShell: false,
    );
    _windowsSpeechProcess = process;

    final errorFuture = process.stderr.transform(utf8.decoder).join();
    await process.stdout.drain();
    final exitCode = await process.exitCode;
    final errorOutput = (await errorFuture).trim();
    final wasStopped = !identical(_windowsSpeechProcess, process);

    if (identical(_windowsSpeechProcess, process)) {
      _windowsSpeechProcess = null;
    }

    try {
      await tempDirectory.delete(recursive: true);
    } catch (_) {
      // Windows can briefly retain a file handle after process exit.
    }

    if (exitCode != 0 && !wasStopped) {
      throw StateError(
        errorOutput.isEmpty
            ? 'Windows narration failed with exit code $exitCode.'
            : errorOutput,
      );
    }
  }

  Future<void> stop() async {
    if (!_isSpeaking) return;

    if (Platform.isWindows) {
      final process = _windowsSpeechProcess;
      _windowsSpeechProcess = null;
      _isSpeaking = false;
      process?.kill();
      return;
    }

    try {
      await _tts.stop();
    } finally {
      _isSpeaking = false;
    }
  }

  Future<void> setRate(double rate) async {
    _speechRate = rate;
    await _configure();
    if (!Platform.isWindows) {
      await _tts.setSpeechRate(rate);
    }
  }
}

const String _windowsSpeechScript = r'''
param(
  [Parameter(Mandatory = $true)]
  [string]$TextPath,

  [int]$Rate = 0,

  [string]$VoiceName = ''
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Speech

$synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
try {
  if (-not [string]::IsNullOrWhiteSpace($VoiceName)) {
    $synth.SelectVoice($VoiceName)
  }

  $synth.Rate = [Math]::Max(-10, [Math]::Min(10, $Rate))
  $text = [System.IO.File]::ReadAllText(
    $TextPath,
    [System.Text.Encoding]::UTF8
  )
  $synth.Speak($text)
}
finally {
  $synth.Dispose()
}
''';
