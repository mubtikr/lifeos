import Foundation
import HealthKit

/// Swift host behind the Pigeon `BiometricHealthService` contract
/// (Doc 07 §3.2-8, Doc 03 §3.2-1).
///
/// Registers one HKObserverQuery per Module 3 sample type, enables background
/// delivery, and pulls normalised samples on demand so the Dart layer owns
/// upload scheduling and the Rust edge owns idempotency.
final class BiometricHealthServiceHost: BiometricHealthService {
  private let store = HKHealthStore()
  private var observers: [HKObserverQuery] = []

  func requestPermissions() async throws -> Bool {
    guard HKHealthStore.isHealthDataAvailable() else {
      return false
    }
    try await store.requestAuthorization(
      toShare: [],
      read: HealthKitSampleMapper.readTypes
    )
    return true
  }

  func enableBackgroundObserver() async throws -> Bool {
    guard HKHealthStore.isHealthDataAvailable() else {
      return false
    }
    if !observers.isEmpty {
      return true
    }
    for type in HealthKitSampleMapper.observedSampleTypes {
      let query = HKObserverQuery(sampleType: type, predicate: nil) {
        _, completion, error in
        // The observer only wakes the OS grant; Dart pulls the samples through
        // fetchRecentSamples so one code path owns mapping and dedup keys.
        if error != nil {
          completion()
          return
        }
        completion()
      }
      observers.append(query)
      store.execute(query)
      try await enableBackgroundDelivery(for: type)
    }
    return true
  }

  func fetchRecentSamples(sinceIso: String) async throws -> [[String: Any?]] {
    guard HKHealthStore.isHealthDataAvailable() else {
      return []
    }
    guard let since = HealthKitSampleMapper.date(fromIso: sinceIso) else {
      throw PigeonError(
        code: "bad_timestamp",
        message: "sinceIso must be an ISO-8601 instant",
        details: nil
      )
    }
    let predicate = HKQuery.predicateForSamples(
      withStart: since,
      end: nil,
      options: .strictStartDate
    )
    var samples: [[String: Any?]] = []
    samples += try await quantitySamples(
      .restingHeartRate,
      metric: HealthKitSampleMapper.Metric.restingHeartRate,
      unit: HKUnit.count().unitDivided(by: HKUnit.minute()),
      unitLabel: "bpm",
      scale: 1,
      predicate: predicate
    )
    samples += try await quantitySamples(
      .heartRateVariabilitySDNN,
      metric: HealthKitSampleMapper.Metric.hrvSdnn,
      unit: HKUnit.secondUnit(with: .milli),
      unitLabel: "ms",
      scale: 1,
      predicate: predicate
    )
    samples += try await quantitySamples(
      .stepCount,
      metric: HealthKitSampleMapper.Metric.steps,
      unit: HKUnit.count(),
      unitLabel: "count",
      scale: 1,
      predicate: predicate
    )
    samples += try await quantitySamples(
      .activeEnergyBurned,
      metric: HealthKitSampleMapper.Metric.activeEnergy,
      unit: HKUnit.kilocalorie(),
      unitLabel: "kcal",
      scale: 1,
      predicate: predicate
    )
    samples += try await quantitySamples(
      .bodyMass,
      metric: HealthKitSampleMapper.Metric.bodyMass,
      unit: HKUnit.gramUnit(with: .kilo),
      unitLabel: "kg",
      scale: 1,
      predicate: predicate
    )
    samples += try await quantitySamples(
      .oxygenSaturation,
      metric: HealthKitSampleMapper.Metric.spo2,
      unit: HKUnit.percent(),
      unitLabel: "%",
      scale: 100,
      predicate: predicate
    )
    samples += try await sleepSamples(predicate: predicate)
    samples += try await workouts(predicate: predicate)
    return samples.sorted {
      let left = $0["recordedAtIso"] as? String ?? ""
      let right = $1["recordedAtIso"] as? String ?? ""
      return left > right
    }
  }

  // MARK: - Queries

  private func enableBackgroundDelivery(for type: HKSampleType) async throws {
    try await withCheckedThrowingContinuation {
      (continuation: CheckedContinuation<Void, Error>) in
      store.enableBackgroundDelivery(for: type, frequency: .immediate) {
        success, error in
        if let error {
          continuation.resume(throwing: error)
          return
        }
        if success {
          continuation.resume()
        } else {
          continuation.resume(
            throwing: PigeonError(
              code: "background_delivery_failed",
              message: "HealthKit refused background delivery for \(type.identifier)",
              details: nil
            )
          )
        }
      }
    }
  }

  private func quantitySamples(
    _ identifier: HKQuantityTypeIdentifier,
    metric: String,
    unit: HKUnit,
    unitLabel: String,
    scale: Double,
    predicate: NSPredicate
  ) async throws -> [[String: Any?]] {
    guard let type = HKObjectType.quantityType(forIdentifier: identifier) else {
      return []
    }
    return try await withCheckedThrowingContinuation {
      (continuation: CheckedContinuation<[[String: Any?]], Error>) in
      let query = HKSampleQuery(
        sampleType: type,
        predicate: predicate,
        limit: HKObjectQueryNoLimit,
        sortDescriptors: [
          NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
        ]
      ) { _, results, error in
        if let error {
          continuation.resume(throwing: error)
          return
        }
        let samples = (results as? [HKQuantitySample] ?? []).map { sample in
          HealthKitSampleMapper.wireSample(
            clientEventId: sample.uuid.uuidString,
            recordedAt: sample.startDate,
            metricType: metric,
            value: sample.quantity.doubleValue(for: unit) * scale,
            unit: unitLabel
          )
        }
        continuation.resume(returning: samples)
      }
      store.execute(query)
    }
  }

  private func sleepSamples(predicate: NSPredicate) async throws -> [[String: Any?]] {
    guard
      let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)
    else {
      return []
    }
    return try await withCheckedThrowingContinuation {
      (continuation: CheckedContinuation<[[String: Any?]], Error>) in
      let query = HKSampleQuery(
        sampleType: type,
        predicate: predicate,
        limit: HKObjectQueryNoLimit,
        sortDescriptors: [
          NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
        ]
      ) { _, results, error in
        if let error {
          continuation.resume(throwing: error)
          return
        }
        let samples = (results as? [HKCategorySample] ?? []).compactMap { sample -> [String: Any?]? in
          guard let metric = HealthKitSampleMapper.sleepStage(for: sample.value)
          else {
            return nil
          }
          let hours = sample.endDate.timeIntervalSince(sample.startDate) / 3_600
          return HealthKitSampleMapper.wireSample(
            clientEventId: sample.uuid.uuidString,
            recordedAt: sample.startDate,
            metricType: metric,
            value: hours,
            unit: "h"
          )
        }
        continuation.resume(returning: samples)
      }
      store.execute(query)
    }
  }

  private func workouts(predicate: NSPredicate) async throws -> [[String: Any?]] {
    try await withCheckedThrowingContinuation {
      (continuation: CheckedContinuation<[[String: Any?]], Error>) in
      let query = HKSampleQuery(
        sampleType: HKObjectType.workoutType(),
        predicate: predicate,
        limit: HKObjectQueryNoLimit,
        sortDescriptors: [
          NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
        ]
      ) { _, results, error in
        if let error {
          continuation.resume(throwing: error)
          return
        }
        let samples = (results as? [HKWorkout] ?? []).map { workout in
          HealthKitSampleMapper.wireSample(
            clientEventId: workout.uuid.uuidString,
            recordedAt: workout.startDate,
            metricType: HealthKitSampleMapper.Metric.workout,
            value: workout.duration / 60,
            unit: "min"
          )
        }
        continuation.resume(returning: samples)
      }
      store.execute(query)
    }
  }
}
