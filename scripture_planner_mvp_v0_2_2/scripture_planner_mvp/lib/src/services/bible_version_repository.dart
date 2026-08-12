import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/bible_books.dart';
import '../models/reading_plan.dart';

class BibleVersionRepository {
  static const _installedKey = 'scripture_planner.installed_versions.v2';
  static const _kjvDownloadUrl =
      'https://ebible.org/Scriptures/eng-kjv_vpl.zip';
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<Set<BibleTranslation>> loadInstalled() async {
    final stored = await _preferences.getStringList(_installedKey);
    final result = <BibleTranslation>{
      ...?stored?.map(
        (name) => BibleTranslation.values.byName(name),
      ),
    };
    if (await isKjvInstalled()) {
      result.add(BibleTranslation.kjv);
    } else {
      result.remove(BibleTranslation.kjv);
    }
    return result;
  }

  Future<void> saveInstalled(Set<BibleTranslation> translations) async {
    await _preferences.setStringList(
      _installedKey,
      translations.map((item) => item.name).toList(),
    );
  }

  Future<void> install(BibleTranslation translation) async {
    switch (translation) {
      case BibleTranslation.kjv:
        await _downloadAndInstallKjv();
        break;
      case BibleTranslation.nlt:
        // NLT access is enabled after the protected API is configured.
        break;
    }
  }

  static Future<File> kjvDataFile() async {
    final directory = await getApplicationSupportDirectory();
    final versions = Directory('${directory.path}${Platform.pathSeparator}bibles');
    await versions.create(recursive: true);
    return File('${versions.path}${Platform.pathSeparator}kjv.json');
  }

  Future<bool> isKjvInstalled() async {
    final file = await kjvDataFile();
    if (!await file.exists()) return false;
    try {
      final decoded = jsonDecode(await file.readAsString());
      return decoded is Map<String, dynamic> &&
          (decoded['metadata'] as Map<String, dynamic>?)?['complete'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _downloadAndInstallKjv() async {
    final response = await http.get(
      Uri.parse(_kjvDownloadUrl),
      headers: const <String, String>{
        'User-Agent': 'ScripturePlanner/0.2',
      },
    ).timeout(const Duration(minutes: 2));
    if (response.statusCode != 200) {
      throw HttpException(
        'KJV download failed with status ${response.statusCode}.',
        uri: Uri.parse(_kjvDownloadUrl),
      );
    }

    final archiveBytes = response.bodyBytes;
    final payload = await Isolate.run(
      () => _convertKjvArchive(archiveBytes),
    );
    final destination = await kjvDataFile();
    final temporary = File('${destination.path}.download');
    await temporary.writeAsString(jsonEncode(payload), flush: true);
    if (await destination.exists()) await destination.delete();
    await temporary.rename(destination.path);
  }
}

Map<String, dynamic> _convertKjvArchive(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final aliases = buildBibleAliasMap();
  final sortedAliases = aliases.keys.toList()
    ..sort((left, right) => right.length.compareTo(left.length));
  final books = <String, Map<String, Map<String, String>>>{};
  var parsedCount = 0;

  for (final file in archive) {
    final lowerName = file.name.toLowerCase();
    if (!file.isFile ||
        (!lowerName.endsWith('.txt') && !lowerName.endsWith('.vpl')) ||
        lowerName.contains('copyright') ||
        lowerName.contains('readme')) {
      continue;
    }

    final content = file.readBytes();
    if (content == null) continue;
    final text = utf8.decode(content, allowMalformed: true);
    for (final rawLine in const LineSplitter().convert(text)) {
      final line = rawLine.trim();
      final lower = line.toLowerCase();
      for (final alias in sortedAliases) {
        if (!lower.startsWith(alias)) continue;
        final rest = line.substring(alias.length).trimLeft();
        final match = RegExp(r'^(\d+):(\d+)\s+(.+)$').firstMatch(rest);
        if (match == null) continue;
        final book = aliases[alias]!.name;
        final chapter = match.group(1)!;
        final verse = match.group(2)!;
        final verseText = match.group(3)!.trim();
        books
            .putIfAbsent(book, () => <String, Map<String, String>>{})
            .putIfAbsent(chapter, () => <String, String>{})[verse] =
            verseText;
        parsedCount++;
        break;
      }
    }
  }

  if (parsedCount < 30000) {
    throw const FormatException(
      'The downloaded KJV package used an unexpected format.',
    );
  }

  return <String, dynamic>{
    'metadata': <String, dynamic>{
      'translation': 'King James Version',
      'source': 'eBible.org standardized 1769 KJV',
      'complete': true,
      'verseCount': parsedCount,
    },
    'books': books,
  };
}
