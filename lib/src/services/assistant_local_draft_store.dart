import 'dart:convert';

import 'package:bomoko_mobile/src/utils/bomoko_text_encoding.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AssistantLocalDraftStore {
  static const _storageKey = 'bomoko.assistant.localDraft';

  Future<AssistantLocalDraft?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }

    return AssistantLocalDraft.fromJson(
      BomokoTextEncoding.decodeJson(raw) as Map<String, dynamic>,
    );
  }

  Future<void> save(AssistantLocalDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(draft.toJson()));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}

class AssistantLocalDraft {
  AssistantLocalDraft({
    required this.localId,
    required this.title,
    required this.location,
    required this.displayDateLabel,
    required this.celebrantName,
    required this.themeName,
    required this.rite,
    required this.maestroNames,
    required this.choirLogoUrl,
    required this.liturgicalSeason,
    required this.contextType,
    required this.celebrationType,
    required this.sectionKey,
    required this.step,
    required this.templateName,
    required this.syncStatus,
    required this.updatedAtUtc,
    required this.items,
    this.serverProgramId,
    this.choirName,
    this.notes,
    this.celebrationDateUtc,
    this.serverSnapshotUpdatedAtUtc,
    this.syncError,
  });

  final String localId;
  final String? serverProgramId;
  final String title;
  final String? choirName;
  final String choirLogoUrl;
  final String location;
  final String displayDateLabel;
  final String celebrantName;
  final String themeName;
  final String rite;
  final String maestroNames;
  final String liturgicalSeason;
  final String contextType;
  final String celebrationType;
  final String sectionKey;
  final String? notes;
  final DateTime? celebrationDateUtc;
  final DateTime? serverSnapshotUpdatedAtUtc;
  final int step;
  final String templateName;
  final String syncStatus;
  final String? syncError;
  final DateTime updatedAtUtc;
  final List<AssistantLocalDraftItem> items;

  Map<String, dynamic> toJson() {
    return {
      'localId': localId,
      'serverProgramId': serverProgramId,
      'title': title,
      'choirName': choirName,
      'choirLogoUrl': choirLogoUrl,
      'location': location,
      'displayDateLabel': displayDateLabel,
      'celebrantName': celebrantName,
      'themeName': themeName,
      'rite': rite,
      'maestroNames': maestroNames,
      'liturgicalSeason': liturgicalSeason,
      'contextType': contextType,
      'celebrationType': celebrationType,
      'sectionKey': sectionKey,
      'notes': notes,
      'celebrationDateUtc': celebrationDateUtc?.toIso8601String(),
      'serverSnapshotUpdatedAtUtc': serverSnapshotUpdatedAtUtc
          ?.toIso8601String(),
      'step': step,
      'templateName': templateName,
      'syncStatus': syncStatus,
      'syncError': syncError,
      'updatedAtUtc': updatedAtUtc.toIso8601String(),
      'items': items.map((item) => item.toJson()).toList(),
    };
  }

  factory AssistantLocalDraft.fromJson(Map<String, dynamic> json) {
    return AssistantLocalDraft(
      localId: json['localId'] as String? ?? '',
      serverProgramId: json['serverProgramId'] as String?,
      title: json['title'] as String? ?? '',
      choirName: json['choirName'] as String?,
      choirLogoUrl: json['choirLogoUrl'] as String? ?? '',
      location: json['location'] as String? ?? '',
      displayDateLabel: json['displayDateLabel'] as String? ?? '',
      celebrantName: json['celebrantName'] as String? ?? '',
      themeName: json['themeName'] as String? ?? '',
      rite: json['rite'] as String? ?? 'Roman',
      maestroNames: json['maestroNames'] as String? ?? '',
      liturgicalSeason: json['liturgicalSeason'] as String? ?? '',
      contextType: json['contextType'] as String? ?? '',
      celebrationType: json['celebrationType'] as String? ?? '',
      sectionKey: json['sectionKey'] as String? ?? '',
      notes: json['notes'] as String?,
      celebrationDateUtc: json['celebrationDateUtc'] == null
          ? null
          : DateTime.parse(json['celebrationDateUtc'] as String),
      serverSnapshotUpdatedAtUtc: json['serverSnapshotUpdatedAtUtc'] == null
          ? null
          : DateTime.parse(json['serverSnapshotUpdatedAtUtc'] as String),
      step: json['step'] as int? ?? 0,
      templateName: json['templateName'] as String? ?? '',
      syncStatus: json['syncStatus'] as String? ?? 'localDraft',
      syncError: json['syncError'] as String?,
      updatedAtUtc: DateTime.parse(json['updatedAtUtc'] as String),
      items: ((json['items'] as List<dynamic>?) ?? [])
          .map(
            (item) => AssistantLocalDraftItem.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}

class AssistantLocalDraftItem {
  AssistantLocalDraftItem({
    required this.id,
    required this.songId,
    required this.sectionKey,
    required this.sectionLabel,
    required this.sequence,
    required this.orderIndex,
    required this.songTitle,
    this.songComposer,
    this.keySignature = '',
    this.selectedSheetUrl = '',
    this.recommendationScore,
    this.selectionSource,
    this.recommendationReasons = const [],
  });

  final String id;
  final String songId;
  final String sectionKey;
  final String sectionLabel;
  final int sequence;
  final int orderIndex;
  final String songTitle;
  final String? songComposer;
  final String keySignature;
  final String selectedSheetUrl;
  final double? recommendationScore;
  final String? selectionSource;
  final List<String> recommendationReasons;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'songId': songId,
      'sectionKey': sectionKey,
      'sectionLabel': sectionLabel,
      'sequence': sequence,
      'orderIndex': orderIndex,
      'songTitle': songTitle,
      'songComposer': songComposer,
      'keySignature': keySignature,
      'selectedSheetUrl': selectedSheetUrl,
      'recommendationScore': recommendationScore,
      'selectionSource': selectionSource,
      'recommendationReasons': recommendationReasons,
    };
  }

  factory AssistantLocalDraftItem.fromJson(Map<String, dynamic> json) {
    return AssistantLocalDraftItem(
      id: json['id'] as String? ?? '',
      songId: json['songId'] as String? ?? '',
      sectionKey: json['sectionKey'] as String? ?? '',
      sectionLabel: json['sectionLabel'] as String? ?? '',
      sequence: json['sequence'] as int? ?? 0,
      orderIndex: json['orderIndex'] as int? ?? 0,
      songTitle: json['songTitle'] as String? ?? '',
      songComposer: json['songComposer'] as String? ?? '',
      keySignature: json['keySignature'] as String? ?? '',
      selectedSheetUrl: json['selectedSheetUrl'] as String? ?? '',
      recommendationScore:
          (json['recommendationScore'] as num?)?.toDouble() ?? 0,
      selectionSource: json['selectionSource'] as String? ?? 'manual',
      recommendationReasons:
          ((json['recommendationReasons'] as List<dynamic>?) ?? [])
              .cast<String>(),
    );
  }
}
