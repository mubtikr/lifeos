/// Module 6 Deen & Relations domain models (Doc 02 §6.2–6.3, TASK-401).
///
/// Pure Dart value types mirroring the Rust contract's wire vocabularies.
/// Exact decimals (Zakat amounts, rates) stay as decimal strings — never
/// doubles (Doc 06 §2.3-4, Doc 01 §8-7 tabular numerals).
library;

/// One of the five daily prayers.
enum PrayerName {
  /// Dawn.
  fajr('fajr'),

  /// Midday.
  dhuhr('dhuhr'),

  /// Afternoon.
  asr('asr'),

  /// Sunset.
  maghrib('maghrib'),

  /// Night.
  isha('isha');

  const PrayerName(this.wireValue);

  /// Stable wire label.
  final String wireValue;

  /// Parses a wire label; null for unknown values.
  static PrayerName? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw.trim()) return value;
    }
    return null;
  }
}

/// Four discrete prayer execution states (Doc 02 §6.2-4).
enum PrayerLogStatus {
  /// On-time in congregation.
  congregation('congregation'),

  /// On-time individually.
  ontime('ontime'),

  /// Late within the window.
  late('late'),

  /// Missed.
  missed('missed');

  const PrayerLogStatus(this.wireValue);

  /// Stable wire label.
  final String wireValue;

  /// Parses a wire label; null for unknown values.
  static PrayerLogStatus? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw.trim()) return value;
    }
    return null;
  }
}

/// One logged prayer (`prayer_logs`).
class PrayerLogEntry {
  /// Creates a prayer log entry.
  const PrayerLogEntry({
    required this.id,
    required this.date,
    required this.prayer,
    required this.status,
  });

  /// Primary key.
  final String id;

  /// Calendar day `YYYY-MM-DD`.
  final String date;

  /// Which prayer.
  final PrayerName prayer;

  /// Execution state.
  final PrayerLogStatus status;
}

/// One heat-strip day: performed and missed prayer counts.
class HeatDay {
  /// Creates a heat-strip day.
  const HeatDay({
    required this.date,
    required this.performed,
    required this.missed,
  });

  /// Calendar date `YYYY-MM-DD`.
  final String date;

  /// Logged prayers that were performed.
  final int performed;

  /// Logged prayers that were missed.
  final int missed;

  /// 0..1 intensity for the heat-strip fill (performed out of 5 daily prayers).
  double get intensity {
    final clamped = performed.clamp(0, 5);
    return clamped / 5;
  }

  /// Cache form.
  Map<String, Object?> toJson() => {
    'date': date,
    'performed': performed,
    'missed': missed,
  };

  /// Rehydrates from cache JSON.
  // ignore: sort_constructors_first
  factory HeatDay.fromJson(Map<String, Object?> json) => HeatDay(
    date: json['date'] as String? ?? '',
    performed: (json['performed'] as num?)?.toInt() ?? 0,
    missed: (json['missed'] as num?)?.toInt() ?? 0,
  );
}

/// Non-judgmental prayer analytics payload (Doc 02 §6.2-4).
class PrayerAnalyticsView {
  /// Creates an analytics view.
  const PrayerAnalyticsView({
    required this.from,
    required this.to,
    required this.heatStrip,
    required this.pairedDays,
    required this.lateBedtimeDays,
    required this.fajrMissedOnLateDays,
    required this.missedRateOnLateDays,
    required this.fajrMissedOtherDays,
    required this.missedRateOtherDays,
    required this.fajrLoggedDays,
  });

  /// First day of the window.
  final String from;

  /// Last day of the window.
  final String to;

  /// Per-day performed/missed counts.
  final List<HeatDay> heatStrip;

  /// Mornings with both bedtime and Fajr data.
  final int pairedDays;

  /// Paired mornings with a bedtime after 01:00.
  final int lateBedtimeDays;

  /// Fajr misses on late-bedtime mornings.
  final int fajrMissedOnLateDays;

  /// Miss rate (%) on late-bedtime mornings (exact decimal string).
  final String? missedRateOnLateDays;

  /// Fajr misses on other mornings.
  final int fajrMissedOtherDays;

  /// Miss rate (%) on other mornings (exact decimal string).
  final String? missedRateOtherDays;

  /// Mornings with a Fajr log in the window.
  final int fajrLoggedDays;

  /// True when the gentle correlation insight has data to show.
  bool get hasCorrelation =>
      pairedDays > 0 && missedRateOnLateDays != null && lateBedtimeDays > 0;

  /// Cache form.
  Map<String, Object?> toJson() => {
    'from': from,
    'to': to,
    'heat_strip': [for (final day in heatStrip) day.toJson()],
    'paired_days': pairedDays,
    'late_bedtime_days': lateBedtimeDays,
    'fajr_missed_on_late_days': fajrMissedOnLateDays,
    'missed_rate_on_late_days': missedRateOnLateDays,
    'fajr_missed_other_days': fajrMissedOtherDays,
    'missed_rate_other_days': missedRateOtherDays,
    'fajr_logged_days': fajrLoggedDays,
  };

  /// Rehydrates from cache JSON.
  // ignore: sort_constructors_first
  factory PrayerAnalyticsView.fromJson(Map<String, Object?> json) =>
      PrayerAnalyticsView(
        from: json['from'] as String? ?? '',
        to: json['to'] as String? ?? '',
        heatStrip: [
          for (final item in (json['heat_strip'] as List?) ?? const [])
            if (item is Map) HeatDay.fromJson(item.cast<String, Object?>()),
        ],
        pairedDays: (json['paired_days'] as num?)?.toInt() ?? 0,
        lateBedtimeDays: (json['late_bedtime_days'] as num?)?.toInt() ?? 0,
        fajrMissedOnLateDays:
            (json['fajr_missed_on_late_days'] as num?)?.toInt() ?? 0,
        missedRateOnLateDays: json['missed_rate_on_late_days'] as String?,
        fajrMissedOtherDays:
            (json['fajr_missed_other_days'] as num?)?.toInt() ?? 0,
        missedRateOtherDays: json['missed_rate_other_days'] as String?,
        fajrLoggedDays: (json['fajr_logged_days'] as num?)?.toInt() ?? 0,
      );
}

/// Concentric contact rings (matches `relationships.ring` CHECK).
enum Ring {
  /// Inner household — daily cadence.
  household('household'),

  /// Close kin — weekly cadence.
  closeKin('close_kin'),

  /// Extended Silat al-Rahim — bi-weekly cadence.
  extendedKin('extended_kin'),

  /// Mentors & key allies — monthly cadence.
  mentors('mentors'),

  /// Professional network — displayed separately from family floors.
  professionalNetwork('professional_network');

  const Ring(this.wireValue);

  /// Stable wire label.
  final String wireValue;

  /// True for the inner family rings the Floor Guard monitors.
  bool get isFloorGuarded => this == Ring.household || this == Ring.closeKin;

  /// Parses a wire label; null for unknown values.
  static Ring? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw.trim()) return value;
    }
    return null;
  }
}

/// Computed cadence status of one relationship.
enum CadenceStatus {
  /// Contacted recently — green.
  ok('ok'),

  /// Due soon — amber.
  dueSoon('due_soon'),

  /// Overdue — rose.
  breached('breached');

  const CadenceStatus(this.wireValue);

  /// Stable wire label.
  final String wireValue;

  /// Parses a wire label; null for unknown values.
  static CadenceStatus? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw.trim()) return value;
    }
    return null;
  }
}

/// One-tap interaction types (Doc 02 §6.3-1).
enum InteractionType {
  /// In-person visit.
  visit('visit'),

  /// Voice call.
  call('call'),

  /// Digital message.
  message('message'),

  /// Tangible support / gift.
  gift('gift');

  const InteractionType(this.wireValue);

  /// Stable wire label.
  final String wireValue;

  /// Parses a wire label; null for unknown values.
  static InteractionType? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw.trim()) return value;
    }
    return null;
  }
}

/// One relationship contact with decrypted care notes.
class RelativeContact {
  /// Creates a relative contact.
  const RelativeContact({
    required this.id,
    required this.name,
    required this.ring,
    required this.cadenceDays,
    required this.lastContactAt,
    required this.notes,
    required this.communicationStyle,
  });

  /// Primary key.
  final String id;

  /// Display name.
  final String name;

  /// Concentric ring.
  final Ring ring;

  /// Enforced cadence in days.
  final int? cadenceDays;

  /// Most recent logged touch instant.
  final DateTime? lastContactAt;

  /// Decrypted care notes.
  final String? notes;

  /// Preferred communication style.
  final String? communicationStyle;

  /// Cache form.
  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'ring': ring.wireValue,
    'cadence_days': cadenceDays,
    'last_contact_at': lastContactAt?.toUtc().toIso8601String(),
    'notes': notes,
    'communication_style': communicationStyle,
  };

  /// Rehydrates from cache JSON.
  // ignore: sort_constructors_first
  factory RelativeContact.fromJson(Map<String, Object?> json) =>
      RelativeContact(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        ring:
            Ring.tryParse(json['ring'] as String?) ?? Ring.professionalNetwork,
        cadenceDays: (json['cadence_days'] as num?)?.toInt(),
        lastContactAt: _parseInstant(json['last_contact_at'] as String?),
        notes: json['notes'] as String?,
        communicationStyle: json['communication_style'] as String?,
      );
}

DateTime? _parseInstant(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toUtc();
}

/// One cadence-board row: contact + computed status.
class CadenceEntry {
  /// Creates a cadence entry.
  const CadenceEntry({
    required this.contact,
    required this.status,
    required this.daysSinceContact,
    required this.daysOverdue,
  });

  /// The contact.
  final RelativeContact contact;

  /// Computed cadence status.
  final CadenceStatus status;

  /// Whole days since the last logged touch.
  final int? daysSinceContact;

  /// Days past the cadence (0 when not overdue).
  final int daysOverdue;

  /// Cache form.
  Map<String, Object?> toJson() => {
    'relationship': contact.toJson(),
    'status': status.wireValue,
    'days_since_contact': daysSinceContact,
    'days_overdue': daysOverdue,
  };

  /// Rehydrates from cache JSON.
  // ignore: sort_constructors_first
  factory CadenceEntry.fromJson(Map<String, Object?> json) => CadenceEntry(
    contact: RelativeContact.fromJson(
      ((json['relationship'] as Map?) ?? const {}).cast<String, Object?>(),
    ),
    status:
        CadenceStatus.tryParse(json['status'] as String?) ?? CadenceStatus.ok,
    daysSinceContact: (json['days_since_contact'] as num?)?.toInt(),
    daysOverdue: (json['days_overdue'] as num?)?.toInt() ?? 0,
  );
}

/// One logged interaction.
class RelativeInteraction {
  /// Creates an interaction.
  const RelativeInteraction({
    required this.id,
    required this.relationshipId,
    required this.type,
    required this.occurredAt,
    required this.summary,
  });

  /// Primary key.
  final String id;

  /// Owning relationship.
  final String relationshipId;

  /// Interaction type.
  final InteractionType type;

  /// When it happened.
  final DateTime occurredAt;

  /// Optional one-line context.
  final String? summary;
}

/// One Quran/Adhkar tiny-habit preset.
class TinyHabitPreset {
  /// Creates a preset.
  const TinyHabitPreset({
    required this.key,
    required this.titleEn,
    required this.titleAr,
    required this.anchorEvent,
    required this.seedAction,
  });

  /// Stable preset key.
  final String key;

  /// English title.
  final String titleEn;

  /// Arabic title.
  final String titleAr;

  /// Anchor event key.
  final String anchorEvent;

  /// Tiny seed action.
  final String seedAction;

  /// Localized title.
  String titleFor({required bool isArabic}) => isArabic ? titleAr : titleEn;

  /// Cache form.
  Map<String, Object?> toJson() => {
    'key': key,
    'title_en': titleEn,
    'title_ar': titleAr,
    'anchor_event': anchorEvent,
    'seed_action': seedAction,
  };

  /// Rehydrates from cache JSON.
  // ignore: sort_constructors_first
  factory TinyHabitPreset.fromJson(Map<String, Object?> json) =>
      TinyHabitPreset(
        key: json['key'] as String? ?? '',
        titleEn: json['title_en'] as String? ?? '',
        titleAr: json['title_ar'] as String? ?? '',
        anchorEvent: json['anchor_event'] as String? ?? '',
        seedAction: json['seed_action'] as String? ?? '',
      );
}

/// Exact Zakat Lunar Hawl report (Doc 03 §4.3-10).
class ZakatHawlReport {
  /// Creates a report.
  const ZakatHawlReport({
    required this.anchorDate,
    required this.asOf,
    required this.completionDate,
    required this.hawlComplete,
    required this.daysRemaining,
    required this.liquidCash,
    required this.semiLiquid,
    required this.netZakatable,
    required this.nisabEgp,
    required this.zakatDue,
    required this.zakatRate,
  });

  /// User-supplied anchor date `YYYY-MM-DD`.
  final String anchorDate;

  /// Evaluation date `YYYY-MM-DD`.
  final String asOf;

  /// Completion date `YYYY-MM-DD`.
  final String completionDate;

  /// True when the lunar year has completed.
  final bool hawlComplete;

  /// Days remaining until completion (0 once complete).
  final int daysRemaining;

  /// Sum of EGP account balances (decimal string).
  final String liquidCash;

  /// Sum of liquid-tier asset medians (decimal string).
  final String semiLiquid;

  /// Exact zakatable net total (decimal string).
  final String netZakatable;

  /// User-supplied nisab (decimal string).
  final String nisabEgp;

  /// Exact 2.5% due when complete and above nisab (decimal string).
  final String? zakatDue;

  /// Applied rate (decimal string).
  final String zakatRate;

  /// Cache form.
  Map<String, Object?> toJson() => {
    'anchor_date': anchorDate,
    'as_of': asOf,
    'completion_date': completionDate,
    'hawl_complete': hawlComplete,
    'days_remaining': daysRemaining,
    'liquid_cash': liquidCash,
    'semi_liquid': semiLiquid,
    'net_zakatable': netZakatable,
    'nisab_egp': nisabEgp,
    'zakat_due': zakatDue,
    'zakat_rate': zakatRate,
  };

  /// Rehydrates from cache JSON.
  // ignore: sort_constructors_first
  factory ZakatHawlReport.fromJson(Map<String, Object?> json) =>
      ZakatHawlReport(
        anchorDate: json['anchor_date'] as String? ?? '',
        asOf: json['as_of'] as String? ?? '',
        completionDate: json['completion_date'] as String? ?? '',
        hawlComplete: json['hawl_complete'] as bool? ?? false,
        daysRemaining: (json['days_remaining'] as num?)?.toInt() ?? 0,
        liquidCash: json['liquid_cash'] as String? ?? '0',
        semiLiquid: json['semi_liquid'] as String? ?? '0',
        netZakatable: json['net_zakatable'] as String? ?? '0',
        nisabEgp: json['nisab_egp'] as String? ?? '0',
        zakatDue: json['zakat_due'] as String?,
        zakatRate: json['zakat_rate'] as String? ?? '0.025',
      );
}

/// Formats an exact decimal string for display: strips insignificant trailing
/// zeros while keeping at least whole digits (never converts through double).
String formatExactDecimal(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '0';
  final negative = trimmed.startsWith('-');
  final unsigned = negative ? trimmed.substring(1) : trimmed;
  if (!unsigned.contains('.')) return trimmed;
  var whole = unsigned.split('.').first;
  var fraction = unsigned.split('.').last;
  if (whole.isEmpty) whole = '0';
  while (fraction.endsWith('0')) {
    fraction = fraction.substring(0, fraction.length - 1);
  }
  final body = fraction.isEmpty ? whole : '$whole.$fraction';
  return negative ? '-$body' : body;
}
