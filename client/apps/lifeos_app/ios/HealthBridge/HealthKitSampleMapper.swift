import Foundation
import HealthKit

/// HealthKit <-> Module 3 metric mapping shared by the observer and the
/// sample query (Doc 03 §3.2-1, Doc 07 §3.2-8).
enum HealthKitSampleMapper {
  /// Wire metric keys accepted by `POST /api/v1/integrations/biometrics/ingest`.
  enum Metric {
    static let sleepStageCore = "sleep_stage_core"
    static let sleepStageDeep = "sleep_stage_deep"
    static let sleepStageRem = "sleep_stage_rem"
    static let sleepStageAwake = "sleep_stage_awake"
    static let restingHeartRate = "resting_heart_rate"
    /// HealthKit exposes SDNN only; RMSSD arrives through the custom-ring
    /// webhook, which the ingest vocabulary already accepts as `hrv_rmssd`.
    static let hrvSdnn = "hrv_sdnn"
    static let steps = "steps"
    static let activeEnergy = "active_energy"
    static let workout = "workout"
    static let bodyMass = "body_mass"
    static let spo2 = "spo2"
  }

  /// Source stamped on every HealthKit-derived sample.
  static let source = "apple_healthkit"

  /// Read-only sample types the observer watches.
  static var observedSampleTypes: [HKSampleType] {
    var types: [HKSampleType] = []
    if let sleep = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) {
      types.append(sleep)
    }
    let quantityIdentifiers: [HKQuantityTypeIdentifier] = [
      .restingHeartRate,
      .heartRateVariabilitySDNN,
      .stepCount,
      .activeEnergyBurned,
      .bodyMass,
      .oxygenSaturation,
    ]
    for identifier in quantityIdentifiers {
      if let type = HKObjectType.quantityType(forIdentifier: identifier) {
        types.append(type)
      }
    }
    types.append(HKObjectType.workoutType())
    return types
  }

  /// HealthKit read authorization set for the Module 3 metric vocabulary.
  static var readTypes: Set<HKObjectType> {
    Set(observedSampleTypes)
  }

  /// Maps a sleep-analysis category value to its wire metric.
  ///
  /// Apple exposes Core/Deep/REM/Awake since iOS 16; unspecified sleep falls
  /// back to Core so the readiness baseline still sees total restorative time.
  static func sleepStage(for value: Int) -> String? {
    guard let analysis = HKCategoryValueSleepAnalysis(rawValue: value) else {
      return nil
    }
    switch analysis {
    case .asleepCore, .asleepUnspecified:
      return Metric.sleepStageCore
    case .asleepDeep:
      return Metric.sleepStageDeep
    case .asleepREM:
      return Metric.sleepStageRem
    case .awake:
      return Metric.sleepStageAwake
    case .inBed:
      return nil
    @unknown default:
      return nil
    }
  }

  /// Builds one Pigeon wire map; `value` stays an exact decimal string so the
  /// Dart layer never re-rounds a HealthKit measurement through float JSON.
  static func wireSample(
    clientEventId: String,
    recordedAt: Date,
    metricType: String,
    value: Double,
    unit: String
  ) -> [String: Any?] {
    [
      "clientEventId": clientEventId,
      "recordedAtIso": isoString(recordedAt),
      "metricType": metricType,
      "value": String(format: "%.4f", value),
      "unit": unit,
      "source": source,
    ]
  }

  /// ISO-8601 with milliseconds, the form the Rust edge parses.
  static func isoString(_ date: Date) -> String {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return formatter.string(from: date)
  }

  /// Parses a Dart-supplied ISO-8601 instant (with or without fractions).
  static func date(fromIso iso: String) -> Date? {
    let fractional = ISO8601DateFormatter()
    fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let date = fractional.date(from: iso) {
      return date
    }
    let plain = ISO8601DateFormatter()
    plain.formatOptions = [.withInternetDateTime]
    return plain.date(from: iso)
  }
}
