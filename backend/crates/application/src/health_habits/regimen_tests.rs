//! Behavioural tests for the medication, supplement & lab protocol use cases
//! with in-memory ports (TASK-304A; Doc 07 §4.5 fixtures #33–#36).
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::sync::{Arc, Mutex};

use async_trait::async_trait;
use chrono::{DateTime, Duration, NaiveDate, NaiveTime, TimeZone, Utc};
use lifeos_domain::health_habits::{
    FoodRule, LabResult, Regimen, RegimenLog, RegimenLogStatus, RegimenType, TimingAnchor,
    EDUCATIONAL_DISCLAIMER,
};
use rust_decimal::Decimal;
use uuid::Uuid;

use super::ports::{
    HealthEvent, HealthEventPublisher, LabResultRepository, NewLabResult, NewRegimen,
    NewRegimenLog, RegimenLogInsertOutcome, RegimenLogRepository, RegimenLogWriteOutcome,
    RegimenRepository, StockDecrement, UpdateLabResult, UpdateRegimen,
};
use super::regimen_service::RegimenService;
use super::HealthError;

const USER: Uuid = Uuid::from_u128(101);
const OTHER_USER: Uuid = Uuid::from_u128(102);

fn date() -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, 12, 16).unwrap()
}

fn at(hour: u32, minute: u32) -> DateTime<Utc> {
    Utc.with_ymd_and_hms(2026, 12, 16, hour, minute, 0)
        .single()
        .unwrap()
}

#[derive(Clone, Default)]
struct FakeRegimens {
    rows: Arc<Mutex<Vec<(Uuid, Regimen)>>>,
}

impl FakeRegimens {
    fn insert(&self, user_id: Uuid, regimen: Regimen) {
        self.rows.lock().unwrap().push((user_id, regimen));
    }

    fn get(&self, user_id: Uuid, id: Uuid) -> Option<Regimen> {
        self.rows
            .lock()
            .unwrap()
            .iter()
            .find(|(owner, regimen)| *owner == user_id && regimen.id == id)
            .map(|(_, regimen)| regimen.clone())
    }

    fn backdate(&self, user_id: Uuid, id: Uuid, created_at: DateTime<Utc>) {
        let mut rows = self.rows.lock().unwrap();
        if let Some((_, regimen)) = rows
            .iter_mut()
            .find(|(owner, regimen)| *owner == user_id && regimen.id == id)
        {
            regimen.created_at = created_at;
        }
    }
}

#[async_trait]
impl RegimenRepository for FakeRegimens {
    async fn category_owned(
        &self,
        _user_id: Uuid,
        _category_id: Uuid,
    ) -> Result<bool, HealthError> {
        Ok(true)
    }

    async fn user_timezone(&self, _user_id: Uuid) -> Result<String, HealthError> {
        Ok("UTC".to_owned())
    }

    async fn create(&self, user_id: Uuid, new: &NewRegimen) -> Result<Regimen, HealthError> {
        let regimen = Regimen {
            id: Uuid::new_v4(),
            name: new.name.clone(),
            regimen_type: new.regimen_type,
            active_ingredients: new.active_ingredients.clone(),
            dosage_amount: new.dosage_amount,
            dosage_unit: new.dosage_unit.clone(),
            timing_anchor: new.timing_anchor,
            food_rule: new.food_rule,
            fasted_buffer_min: new.fasted_buffer_min,
            brand_consistency_required: new.brand_consistency_required,
            pills_remaining: new.pills_remaining,
            pack_size: new.pack_size,
            refill_threshold_days: new.refill_threshold_days,
            estimated_pack_cost_egp: new.estimated_pack_cost_egp,
            primary_category_id: new.primary_category_id,
            active: new.active,
            created_at: Utc::now(),
        };
        self.insert(user_id, regimen.clone());
        Ok(regimen)
    }

    async fn list(&self, user_id: Uuid, active_only: bool) -> Result<Vec<Regimen>, HealthError> {
        Ok(self
            .rows
            .lock()
            .unwrap()
            .iter()
            .filter(|(owner, regimen)| *owner == user_id && (!active_only || regimen.active))
            .map(|(_, regimen)| regimen.clone())
            .collect())
    }

    async fn find(&self, user_id: Uuid, regimen_id: Uuid) -> Result<Option<Regimen>, HealthError> {
        Ok(self.get(user_id, regimen_id))
    }

    async fn update(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        changes: &UpdateRegimen,
    ) -> Result<Regimen, HealthError> {
        let mut rows = self.rows.lock().unwrap();
        let entry = rows
            .iter_mut()
            .find(|(owner, regimen)| *owner == user_id && regimen.id == regimen_id)
            .ok_or(HealthError::NotFound("regimen"))?;
        let regimen = &mut entry.1;
        if let Some(name) = &changes.name {
            regimen.name.clone_from(name);
        }
        if let Some(regimen_type) = changes.regimen_type {
            regimen.regimen_type = regimen_type;
        }
        if let Some(ingredients) = &changes.active_ingredients {
            regimen.active_ingredients.clone_from(ingredients);
        }
        if let Some(value) = &changes.dosage_amount {
            regimen.dosage_amount = *value;
        }
        if let Some(value) = &changes.dosage_unit {
            regimen.dosage_unit.clone_from(value);
        }
        if let Some(value) = &changes.timing_anchor {
            regimen.timing_anchor = *value;
        }
        if let Some(value) = &changes.food_rule {
            regimen.food_rule = *value;
        }
        if let Some(value) = &changes.fasted_buffer_min {
            regimen.fasted_buffer_min = *value;
        }
        if let Some(value) = changes.brand_consistency_required {
            regimen.brand_consistency_required = value;
        }
        if let Some(value) = &changes.pills_remaining {
            regimen.pills_remaining = *value;
        }
        if let Some(value) = &changes.pack_size {
            regimen.pack_size = *value;
        }
        if let Some(value) = &changes.refill_threshold_days {
            regimen.refill_threshold_days = *value;
        }
        if let Some(value) = &changes.estimated_pack_cost_egp {
            regimen.estimated_pack_cost_egp = *value;
        }
        if let Some(value) = &changes.primary_category_id {
            regimen.primary_category_id = *value;
        }
        if let Some(value) = changes.active {
            regimen.active = value;
        }
        Ok(regimen.clone())
    }

    async fn deactivate(&self, user_id: Uuid, regimen_id: Uuid) -> Result<bool, HealthError> {
        let mut rows = self.rows.lock().unwrap();
        let Some((_, regimen)) = rows
            .iter_mut()
            .find(|(owner, regimen)| *owner == user_id && regimen.id == regimen_id)
        else {
            return Ok(false);
        };
        regimen.active = false;
        Ok(true)
    }

    async fn decrement_stock(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
    ) -> Result<Option<StockDecrement>, HealthError> {
        let mut rows = self.rows.lock().unwrap();
        let Some((_, regimen)) = rows
            .iter_mut()
            .find(|(owner, regimen)| *owner == user_id && regimen.id == regimen_id)
        else {
            return Ok(None);
        };
        let threshold = regimen.refill_threshold_days.unwrap_or(7).max(0);
        let remaining = regimen.pills_remaining.map(|current| {
            let next = if current > 0 { current - 1 } else { 0 };
            regimen.pills_remaining = Some(next);
            next
        });
        Ok(Some(StockDecrement {
            pills_remaining: remaining,
            refill_threshold_days: threshold,
            refill_due: remaining.is_some_and(|value| value <= threshold),
        }))
    }

    async fn restock(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        pills_added: i16,
    ) -> Result<Option<Regimen>, HealthError> {
        let mut rows = self.rows.lock().unwrap();
        let Some((_, regimen)) = rows
            .iter_mut()
            .find(|(owner, regimen)| *owner == user_id && regimen.id == regimen_id)
        else {
            return Ok(None);
        };
        regimen.pills_remaining = Some(
            regimen
                .pills_remaining
                .unwrap_or(0)
                .saturating_add(pills_added),
        );
        Ok(Some(regimen.clone()))
    }

    async fn list_active_critical_page(
        &self,
        after: Option<Uuid>,
        limit: i64,
    ) -> Result<Vec<(Uuid, Regimen)>, HealthError> {
        let mut items: Vec<(Uuid, Regimen)> = self
            .rows
            .lock()
            .unwrap()
            .iter()
            .filter(|(_, regimen)| {
                regimen.active && regimen.regimen_type == RegimenType::PrescriptionCritical
            })
            .filter(|(_, regimen)| after.is_none_or(|after| regimen.id > after))
            .map(|(owner, regimen)| (*owner, regimen.clone()))
            .collect();
        items.sort_by_key(|(_, regimen)| regimen.id);
        let limit = usize::try_from(limit).unwrap_or(usize::MAX);
        items.truncate(limit);
        Ok(items)
    }
}

#[derive(Clone, Default)]
struct FakeLogs {
    rows: Arc<Mutex<Vec<(Uuid, RegimenLog)>>>,
    regimens: Option<Arc<Mutex<Vec<(Uuid, Regimen)>>>>,
}

impl FakeLogs {
    fn with_regimens(regimens: Arc<Mutex<Vec<(Uuid, Regimen)>>>) -> Self {
        Self {
            rows: Arc::new(Mutex::new(Vec::new())),
            regimens: Some(regimens),
        }
    }
}

#[async_trait]
impl RegimenLogRepository for FakeLogs {
    async fn insert(
        &self,
        user_id: Uuid,
        log: &NewRegimenLog,
    ) -> Result<RegimenLogInsertOutcome, HealthError> {
        Ok(self
            .insert_with_stock(user_id, log, false, &[])
            .await?
            .into_insert())
    }

    async fn find_by_client_event(
        &self,
        user_id: Uuid,
        client_event_id: &str,
    ) -> Result<Option<RegimenLog>, HealthError> {
        Ok(self
            .rows
            .lock()
            .unwrap()
            .iter()
            .find(|(owner, row)| *owner == user_id && row.client_event_id == client_event_id)
            .map(|(_, row)| row.clone()))
    }

    async fn list_for_range(
        &self,
        user_id: Uuid,
        from: DateTime<Utc>,
        to: DateTime<Utc>,
    ) -> Result<Vec<RegimenLog>, HealthError> {
        Ok(self
            .rows
            .lock()
            .unwrap()
            .iter()
            .filter(|(owner, row)| {
                *owner == user_id && row.scheduled_for >= from && row.scheduled_for < to
            })
            .map(|(_, row)| row.clone())
            .collect())
    }

    async fn update_schedule(
        &self,
        user_id: Uuid,
        log_id: Uuid,
        new_scheduled_for: DateTime<Utc>,
    ) -> Result<bool, HealthError> {
        let mut rows = self.rows.lock().unwrap();
        let Some((_, row)) = rows
            .iter_mut()
            .find(|(owner, row)| *owner == user_id && row.id == log_id)
        else {
            return Ok(false);
        };
        row.scheduled_for = new_scheduled_for;
        row.shifted_by_conflict = true;
        Ok(true)
    }

    async fn has_log_in_range(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        from: DateTime<Utc>,
        to: DateTime<Utc>,
    ) -> Result<bool, HealthError> {
        Ok(self.rows.lock().unwrap().iter().any(|(owner, row)| {
            *owner == user_id
                && row.regimen_id == regimen_id
                && row.scheduled_for >= from
                && row.scheduled_for < to
        }))
    }

    async fn insert_with_stock(
        &self,
        user_id: Uuid,
        log: &NewRegimenLog,
        decrement_stock: bool,
        ripple_updates: &[(Uuid, DateTime<Utc>)],
    ) -> Result<RegimenLogWriteOutcome, HealthError> {
        let mut rows = self.rows.lock().unwrap();
        if let Some((_, existing)) = rows
            .iter()
            .find(|(owner, row)| *owner == user_id && row.client_event_id == log.client_event_id)
        {
            return Ok(RegimenLogWriteOutcome {
                persisted: false,
                log: existing.clone(),
                stock: None,
                previous_pills_remaining: None,
            });
        }
        let created = RegimenLog {
            id: Uuid::new_v4(),
            regimen_id: log.regimen_id,
            scheduled_for: log.scheduled_for,
            taken_at: log.taken_at,
            status: log.status,
            shifted_by_conflict: log.shifted_by_conflict,
            notes: log.notes.clone(),
            client_event_id: log.client_event_id.clone(),
        };
        rows.push((user_id, created.clone()));
        let mut stock = None;
        let mut previous_pills_remaining = None;
        if decrement_stock {
            if let Some(regimens) = &self.regimens {
                let mut regimens = regimens.lock().unwrap();
                if let Some((_, regimen)) = regimens
                    .iter_mut()
                    .find(|(owner, regimen)| *owner == user_id && regimen.id == log.regimen_id)
                {
                    let threshold = regimen.refill_threshold_days.unwrap_or(7).max(0);
                    previous_pills_remaining = regimen.pills_remaining;
                    let remaining = regimen.pills_remaining.map(|current| {
                        let next = if current > 0 { current - 1 } else { 0 };
                        regimen.pills_remaining = Some(next);
                        next
                    });
                    stock = Some(StockDecrement {
                        pills_remaining: remaining,
                        refill_threshold_days: threshold,
                        refill_due: remaining.is_some_and(|value| value <= threshold),
                    });
                }
            }
        }
        for (log_id, new_scheduled_for) in ripple_updates {
            if let Some((_, row)) = rows
                .iter_mut()
                .find(|(owner, row)| *owner == user_id && row.id == *log_id)
            {
                row.scheduled_for = *new_scheduled_for;
                row.shifted_by_conflict = true;
            }
        }
        Ok(RegimenLogWriteOutcome {
            persisted: true,
            log: created,
            stock,
            previous_pills_remaining,
        })
    }

    async fn delete(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        log_id: Uuid,
    ) -> Result<bool, HealthError> {
        let mut rows = self.rows.lock().unwrap();
        let before = rows.len();
        rows.retain(|(owner, row)| {
            !(*owner == user_id && row.regimen_id == regimen_id && row.id == log_id)
        });
        Ok(rows.len() != before)
    }
}

trait InsertOutcomeExt {
    fn into_insert(self) -> RegimenLogInsertOutcome;
}

impl InsertOutcomeExt for RegimenLogWriteOutcome {
    fn into_insert(self) -> RegimenLogInsertOutcome {
        RegimenLogInsertOutcome {
            persisted: self.persisted,
            log: self.log,
        }
    }
}

#[derive(Clone, Default)]
struct FakeLabs {
    rows: Arc<Mutex<Vec<(Uuid, LabResult)>>>,
}

#[async_trait]
impl LabResultRepository for FakeLabs {
    async fn create(&self, user_id: Uuid, new: &NewLabResult) -> Result<LabResult, HealthError> {
        let result = LabResult {
            id: Uuid::new_v4(),
            panel_name: new.panel_name.clone(),
            biomarker_key: new.biomarker_key.clone(),
            value: new.value,
            unit: new.unit.clone(),
            ref_low: new.ref_low,
            ref_high: new.ref_high,
            tested_at: new.tested_at,
            next_due_date: new.next_due_date,
            notes: new.notes.clone(),
        };
        self.rows.lock().unwrap().push((user_id, result.clone()));
        Ok(result)
    }

    async fn list(
        &self,
        user_id: Uuid,
        biomarker_key: Option<&str>,
        panel_name: Option<&str>,
    ) -> Result<Vec<LabResult>, HealthError> {
        Ok(self
            .rows
            .lock()
            .unwrap()
            .iter()
            .filter(|(owner, row)| {
                *owner == user_id
                    && biomarker_key.is_none_or(|key| row.biomarker_key == key)
                    && panel_name.is_none_or(|panel| row.panel_name.as_deref() == Some(panel))
            })
            .map(|(_, row)| row.clone())
            .collect())
    }

    async fn find(&self, user_id: Uuid, lab_id: Uuid) -> Result<Option<LabResult>, HealthError> {
        Ok(self
            .rows
            .lock()
            .unwrap()
            .iter()
            .find(|(owner, row)| *owner == user_id && row.id == lab_id)
            .map(|(_, row)| row.clone()))
    }

    async fn update(
        &self,
        user_id: Uuid,
        lab_id: Uuid,
        changes: &UpdateLabResult,
    ) -> Result<LabResult, HealthError> {
        let mut rows = self.rows.lock().unwrap();
        let Some((_, row)) = rows
            .iter_mut()
            .find(|(owner, row)| *owner == user_id && row.id == lab_id)
        else {
            return Err(HealthError::NotFound("lab result"));
        };
        if let Some(value) = &changes.panel_name {
            row.panel_name.clone_from(value);
        }
        if let Some(key) = &changes.biomarker_key {
            row.biomarker_key.clone_from(key);
        }
        if let Some(value) = &changes.value {
            row.value = *value;
        }
        if let Some(value) = &changes.unit {
            row.unit.clone_from(value);
        }
        if let Some(value) = &changes.ref_low {
            row.ref_low = *value;
        }
        if let Some(value) = &changes.ref_high {
            row.ref_high = *value;
        }
        if let Some(value) = &changes.tested_at {
            row.tested_at = *value;
        }
        if let Some(value) = &changes.next_due_date {
            row.next_due_date = *value;
        }
        if let Some(value) = &changes.notes {
            row.notes.clone_from(value);
        }
        Ok(row.clone())
    }

    async fn delete(&self, user_id: Uuid, lab_id: Uuid) -> Result<bool, HealthError> {
        let mut rows = self.rows.lock().unwrap();
        let before = rows.len();
        rows.retain(|(owner, row)| !(*owner == user_id && row.id == lab_id));
        Ok(rows.len() != before)
    }
}

#[derive(Clone, Default)]
struct FakePublisher {
    events: Arc<Mutex<Vec<(Uuid, HealthEvent)>>>,
}

impl FakePublisher {
    fn events_for(&self, user_id: Uuid) -> Vec<HealthEvent> {
        self.events
            .lock()
            .unwrap()
            .iter()
            .filter(|(owner, _)| *owner == user_id)
            .map(|(_, event)| event.clone())
            .collect()
    }
}

#[async_trait]
impl HealthEventPublisher for FakePublisher {
    async fn publish(&self, user_id: Uuid, event: HealthEvent) {
        self.events.lock().unwrap().push((user_id, event));
    }
}

struct Harness {
    service: RegimenService,
    regimens: FakeRegimens,
    logs: FakeLogs,
    labs: FakeLabs,
    publisher: FakePublisher,
}

fn harness() -> Harness {
    let regimens = FakeRegimens::default();
    let logs = FakeLogs::with_regimens(regimens.rows.clone());
    let labs = FakeLabs::default();
    let publisher = FakePublisher::default();
    let service = RegimenService::new(
        Arc::new(regimens.clone()),
        Arc::new(logs.clone()),
        Arc::new(labs.clone()),
        Arc::new(publisher.clone()),
    );
    Harness {
        service,
        regimens,
        logs,
        labs,
        publisher,
    }
}

fn new_t4() -> NewRegimen {
    NewRegimen {
        name: "Levothyroxine 50mcg".to_owned(),
        regimen_type: RegimenType::PrescriptionCritical,
        active_ingredients: vec!["Levothyroxine".to_owned()],
        dosage_amount: Some(Decimal::new(50, 0)),
        dosage_unit: Some("mcg".to_owned()),
        timing_anchor: Some(TimingAnchor::UponWakingFasted),
        food_rule: Some(FoodRule::EmptyStomach),
        fasted_buffer_min: Some(45),
        brand_consistency_required: true,
        pills_remaining: Some(8),
        pack_size: Some(30),
        refill_threshold_days: Some(7),
        estimated_pack_cost_egp: Some(Decimal::new(26500, 2)),
        primary_category_id: None,
        active: true,
    }
}

fn new_multivitamin() -> NewRegimen {
    NewRegimen {
        name: "Limitless Man".to_owned(),
        regimen_type: RegimenType::DailySupplement,
        active_ingredients: vec![
            "calcium".to_owned(),
            "iron".to_owned(),
            "magnesium".to_owned(),
            "zinc".to_owned(),
            "vitamin_d".to_owned(),
        ],
        dosage_amount: None,
        dosage_unit: Some("tablet".to_owned()),
        timing_anchor: Some(TimingAnchor::WithBreakfast),
        food_rule: Some(FoodRule::WithFattyMeal),
        fasted_buffer_min: None,
        brand_consistency_required: false,
        pills_remaining: Some(30),
        pack_size: Some(60),
        refill_threshold_days: Some(7),
        estimated_pack_cost_egp: Some(Decimal::new(45000, 2)),
        primary_category_id: None,
        active: true,
    }
}

fn taken(
    scheduled: DateTime<Utc>,
    taken_at: DateTime<Utc>,
    client_event_id: &str,
) -> NewRegimenLog {
    NewRegimenLog {
        regimen_id: Uuid::nil(),
        scheduled_for: scheduled,
        taken_at: Some(taken_at),
        status: RegimenLogStatus::Taken,
        shifted_by_conflict: false,
        notes: None,
        client_event_id: client_event_id.to_owned(),
    }
}

#[tokio::test]
async fn create_conflicting_regimen_publishes_regimen_interaction_warning_with_proposal() {
    let h = harness();
    let t4 = h.service.create_regimen(USER, new_t4()).await.unwrap();
    assert!(t4.warnings.is_empty());
    let multivitamin = h
        .service
        .create_regimen(USER, new_multivitamin())
        .await
        .unwrap();
    assert_eq!(multivitamin.warnings.len(), 1);
    let warning = &multivitamin.warnings[0];
    assert_eq!(warning.code, "ABSORPTION_CONFLICT");
    assert_eq!(warning.required_gap_minutes, 240);
    assert!(warning.message.contains("ABSORPTION_CONFLICT"));
    assert!(warning.message.contains(EDUCATIONAL_DISCLAIMER));
    assert_eq!(
        multivitamin.proposals[0].proposed_anchor,
        TimingAnchor::WithMainMeal
    );
    let expected_safe = Utc::now()
        .date_naive()
        .and_hms_opt(11, 0, 0)
        .unwrap()
        .and_utc();
    assert_eq!(multivitamin.proposals[0].proposed_time, Some(expected_safe));
    let events = h.publisher.events_for(USER);
    assert!(events.iter().any(|event| matches!(
        event,
        HealthEvent::RegimenInteractionWarning { code, .. } if code == "ABSORPTION_CONFLICT"
    )));
}

#[tokio::test]
async fn taken_fasted_critical_regimen_emits_regimen_taken_with_safe_coffee_meal_at() {
    let h = harness();
    let t4 = h.service.create_regimen(USER, new_t4()).await.unwrap();
    let mut log = taken(at(7, 0), at(7, 0), "evt-t4-on-time");
    log.regimen_id = t4.regimen.id;
    let result = h.service.log_dose(USER, t4.regimen.id, log).await.unwrap();
    assert_eq!(result.log.status, RegimenLogStatus::Taken);
    assert_eq!(result.safe_coffee_meal_at, Some(at(7, 45)));
    let events = h.publisher.events_for(USER);
    let taken_event = events
        .iter()
        .find_map(|event| match event {
            HealthEvent::RegimenTaken {
                safe_coffee_meal_at,
                ..
            } => Some(*safe_coffee_meal_at),
            _ => None,
        })
        .flatten();
    assert_eq!(taken_event, Some(at(7, 45)));
}

#[tokio::test]
async fn log_taken_decrements_stock_and_emits_refill_due_once_at_threshold() {
    let h = harness();
    let t4 = h.service.create_regimen(USER, new_t4()).await.unwrap();
    let mut first = taken(at(7, 0), at(7, 0), "evt-a");
    first.regimen_id = t4.regimen.id;
    let result = h
        .service
        .log_dose(USER, t4.regimen.id, first)
        .await
        .unwrap();
    assert!(result.persisted);
    assert_eq!(result.pills_remaining, Some(7));
    assert!(result.refill_due, "7 <= threshold 7");
    let events = h.publisher.events_for(USER);
    assert_eq!(
        events
            .iter()
            .filter(|event| matches!(event, HealthEvent::RegimenRefillDue { .. }))
            .count(),
        1
    );

    // A second distinct dose below the threshold still decrements but does
    // not re-emit the refill alert (crossing-only semantics).
    let mut second = taken(at(8, 0), at(8, 0), "evt-b");
    second.regimen_id = t4.regimen.id;
    let second_result = h
        .service
        .log_dose(USER, t4.regimen.id, second)
        .await
        .unwrap();
    assert!(second_result.persisted);
    assert_eq!(second_result.pills_remaining, Some(6));
    assert!(second_result.refill_due);
    let events_after_second = h.publisher.events_for(USER);
    assert_eq!(
        events_after_second
            .iter()
            .filter(|event| matches!(event, HealthEvent::RegimenRefillDue { .. }))
            .count(),
        1,
        "refill_due must fire only on the threshold crossing"
    );
    assert_eq!(
        events_after_second
            .iter()
            .filter(|event| matches!(event, HealthEvent::RegimenTaken { .. }))
            .count(),
        2
    );

    // Idempotent replay: same client_event_id, no double decrement, no new events.
    let mut replay = taken(at(7, 0), at(7, 0), "evt-a");
    replay.regimen_id = t4.regimen.id;
    let replayed = h
        .service
        .log_dose(USER, t4.regimen.id, replay)
        .await
        .unwrap();
    assert!(!replayed.persisted);
    assert_eq!(replayed.log.id, result.log.id);
    assert_eq!(
        h.regimens.get(USER, t4.regimen.id).unwrap().pills_remaining,
        Some(6),
        "replay must not decrement twice"
    );
    let events_after = h.publisher.events_for(USER);
    assert_eq!(
        events_after.len(),
        events_after_second.len(),
        "replay emits nothing"
    );
}

#[tokio::test]
async fn late_taken_log_shifts_todays_conflicting_logs_and_sets_shifted_by_conflict() {
    let h = harness();
    let t4 = h.service.create_regimen(USER, new_t4()).await.unwrap();
    let multi = h
        .service
        .create_regimen(USER, new_multivitamin())
        .await
        .unwrap();

    // Pre-existing planned log for Limitless Man at 13:00 today.
    let planned = NewRegimenLog {
        regimen_id: multi.regimen.id,
        scheduled_for: at(13, 0),
        taken_at: None,
        status: RegimenLogStatus::Skipped,
        shifted_by_conflict: false,
        notes: Some("planned".to_owned()),
        client_event_id: "evt-multi-planned".to_owned(),
    };
    h.logs.insert(USER, &planned).await.unwrap();

    // Late T4 at 10:30 (scheduled 07:00).
    let mut late = taken(at(7, 0), at(10, 30), "evt-t4-late");
    late.regimen_id = t4.regimen.id;
    let result = h.service.log_dose(USER, t4.regimen.id, late).await.unwrap();
    assert_eq!(result.log.status, RegimenLogStatus::Late);
    assert_eq!(result.ripple_shifts.len(), 1);
    assert_eq!(result.ripple_shifts[0].regimen_id, multi.regimen.id);
    assert_eq!(result.ripple_shifts[0].new_scheduled_for, at(14, 30));

    let logs = h
        .logs
        .list_for_range(USER, at(0, 0), at(23, 59))
        .await
        .unwrap();
    let shifted = logs
        .iter()
        .find(|log| log.client_event_id == "evt-multi-planned")
        .unwrap();
    assert_eq!(shifted.scheduled_for, at(14, 30));
    assert!(shifted.shifted_by_conflict);

    // Logging the multivitamin tied to 13:00 after the late T4 also records the
    // shift on the new row.
    let mut multi_log = taken(at(13, 0), at(14, 30), "evt-multi-taken");
    multi_log.regimen_id = multi.regimen.id;
    let logged = h
        .service
        .log_dose(USER, multi.regimen.id, multi_log)
        .await
        .unwrap();
    assert_eq!(logged.log.scheduled_for, at(14, 30));
    assert!(logged.log.shifted_by_conflict);
    assert_eq!(
        logged.log.status,
        RegimenLogStatus::Taken,
        "a dose taken at its engine-adjusted safe time is on time, not late"
    );
}

#[tokio::test]
async fn daily_scan_marks_past_window_critical_doses_missed_and_emits_once() {
    let h = harness();
    let t4 = h.service.create_regimen(USER, new_t4()).await.unwrap();
    h.regimens.backdate(
        USER,
        t4.regimen.id,
        NaiveDate::from_ymd_opt(2026, 12, 1)
            .unwrap()
            .and_time(NaiveTime::MIN)
            .and_utc(),
    );
    let _supplement = h
        .service
        .create_regimen(USER, new_multivitamin())
        .await
        .unwrap();

    let signed = h.service.run_daily_regimen_scan(date()).await.unwrap();
    assert_eq!(signed, 1, "only the prescription-critical regimen misses");
    let yesterday_start = NaiveDate::from_ymd_opt(2026, 12, 15)
        .unwrap()
        .and_time(NaiveTime::MIN)
        .and_utc();
    let logs = h
        .logs
        .list_for_range(USER, yesterday_start, yesterday_start + Duration::days(1))
        .await
        .unwrap();
    let missed: Vec<&RegimenLog> = logs
        .iter()
        .filter(|log| log.status == RegimenLogStatus::Missed)
        .collect();
    assert_eq!(missed.len(), 1);
    assert_eq!(missed[0].regimen_id, t4.regimen.id);
    let events = h.publisher.events_for(USER);
    assert_eq!(
        events
            .iter()
            .filter(|event| matches!(event, HealthEvent::RegimenMissedCritical { .. }))
            .count(),
        1
    );

    // Second scan is a durable no-op.
    assert_eq!(h.service.run_daily_regimen_scan(date()).await.unwrap(), 0);
}

#[tokio::test]
async fn ramadan_mode_activation_rewrites_active_anchors_to_fasting_template() {
    let h = harness();
    let t4 = h.service.create_regimen(USER, new_t4()).await.unwrap();
    let multi = h
        .service
        .create_regimen(USER, new_multivitamin())
        .await
        .unwrap();

    // 2026-03-01 is Ramadan in the tabular Hijri calendar (prayer schedule test).
    let ramadan = NaiveDate::from_ymd_opt(2026, 3, 1).unwrap();
    let result = h.service.ramadan_mode(USER, ramadan, true).await.unwrap();
    assert!(result.is_ramadan);
    let t4_adaptation = result
        .adaptations
        .iter()
        .find(|item| item.regimen_id == t4.regimen.id)
        .unwrap();
    assert_eq!(t4_adaptation.adapted_anchor, TimingAnchor::PreSuhoorFasted);
    let multi_adaptation = result
        .adaptations
        .iter()
        .find(|item| item.regimen_id == multi.regimen.id)
        .unwrap();
    assert_eq!(
        multi_adaptation.adapted_anchor,
        TimingAnchor::PostIftarBedtime
    );
    assert_eq!(
        h.regimens.get(USER, t4.regimen.id).unwrap().timing_anchor,
        Some(TimingAnchor::PreSuhoorFasted)
    );

    let not_ramadan = NaiveDate::from_ymd_opt(2026, 12, 12).unwrap();
    assert!(h
        .service
        .ramadan_mode(USER, not_ramadan, false)
        .await
        .is_err());
}

#[tokio::test]
async fn lab_summary_markdown_includes_biomarkers_reference_bands_and_disclaimer() {
    let h = harness();
    let created = h
        .service
        .create_lab_result(
            USER,
            NewLabResult {
                panel_name: Some("Thyroid Panel".to_owned()),
                biomarker_key: "TSH".to_owned(),
                value: Some(Decimal::new(25, 1)),
                unit: Some("mIU/L".to_owned()),
                ref_low: Some(Decimal::new(4, 1)),
                ref_high: Some(Decimal::new(40, 1)),
                tested_at: Some(at(8, 0)),
                next_due_date: Some(NaiveDate::from_ymd_opt(2027, 3, 1).unwrap()),
                notes: Some("Morning fasting sample".to_owned()),
            },
        )
        .await
        .unwrap();
    assert_eq!(created.biomarker_key, "tsh");
    let summary = h.service.lab_summary_markdown(USER).await.unwrap();
    assert!(summary.contains("tsh"), "{summary}");
    assert!(summary.contains("0.4 – 4"), "{summary}");
    assert!(summary.contains("2027-03-01"), "{summary}");
    assert!(summary.contains(EDUCATIONAL_DISCLAIMER), "{summary}");
    assert!(summary.contains("Morning fasting sample"), "{summary}");
}

#[tokio::test]
async fn regimen_tenancy_is_enforced_across_users() {
    let h = harness();
    let t4 = h.service.create_regimen(USER, new_t4()).await.unwrap();
    let other_list = h.service.list_regimens(OTHER_USER, false).await.unwrap();
    assert!(other_list.is_empty());
    assert!(matches!(
        h.service.get_regimen(OTHER_USER, t4.regimen.id).await,
        Err(HealthError::NotFound(_))
    ));
    let mut other_log = taken(at(7, 0), at(7, 0), "evt-other");
    other_log.regimen_id = t4.regimen.id;
    assert!(matches!(
        h.service
            .log_dose(OTHER_USER, t4.regimen.id, other_log)
            .await,
        Err(HealthError::NotFound(_))
    ));
    // Labs are tenanted too.
    h.service
        .create_lab_result(
            USER,
            NewLabResult {
                panel_name: None,
                biomarker_key: "ferritin".to_owned(),
                value: Some(Decimal::new(80, 0)),
                unit: None,
                ref_low: None,
                ref_high: None,
                tested_at: None,
                next_due_date: None,
                notes: None,
            },
        )
        .await
        .unwrap();
    assert!(h
        .service
        .list_lab_results(OTHER_USER, None, None)
        .await
        .unwrap()
        .is_empty());
    assert!(h.labs.list(USER, None, None).await.unwrap().len() == 1);
    let _ = NaiveTime::MIN;
}

#[tokio::test]
async fn daily_scan_skips_regimen_created_after_scanned_day() {
    let h = harness();
    let t4 = h.service.create_regimen(USER, new_t4()).await.unwrap();
    // created_at defaults to now (after yesterday's end) -> no false miss.
    assert_eq!(h.service.run_daily_regimen_scan(date()).await.unwrap(), 0);
    assert!(h
        .logs
        .list_for_range(USER, at(0, 0), at(0, 0) + Duration::days(1))
        .await
        .unwrap()
        .is_empty());
    let _ = t4;
}

#[tokio::test]
async fn update_regimen_rejects_negative_inventory_and_cost() {
    let h = harness();
    let t4 = h.service.create_regimen(USER, new_t4()).await.unwrap();
    for changes in [
        UpdateRegimen {
            pills_remaining: Some(Some(-1)),
            ..UpdateRegimen::default()
        },
        UpdateRegimen {
            pack_size: Some(Some(-1)),
            ..UpdateRegimen::default()
        },
        UpdateRegimen {
            refill_threshold_days: Some(Some(-3)),
            ..UpdateRegimen::default()
        },
        UpdateRegimen {
            estimated_pack_cost_egp: Some(Some(Decimal::new(-10, 0))),
            ..UpdateRegimen::default()
        },
        UpdateRegimen {
            dosage_amount: Some(Some(Decimal::new(-50, 0))),
            ..UpdateRegimen::default()
        },
    ] {
        assert!(
            matches!(
                h.service
                    .update_regimen(USER, t4.regimen.id, &changes)
                    .await,
                Err(HealthError::Validation(_))
            ),
            "update must reject {changes:?}"
        );
    }
    let ok = h
        .service
        .update_regimen(
            USER,
            t4.regimen.id,
            &UpdateRegimen {
                pills_remaining: Some(Some(20)),
                ..UpdateRegimen::default()
            },
        )
        .await
        .unwrap();
    assert_eq!(ok.regimen.pills_remaining, Some(20));
}

#[tokio::test]
async fn day_stack_detects_conflict_against_actual_late_t4_time() {
    let h = harness();
    let t4 = h.service.create_regimen(USER, new_t4()).await.unwrap();
    let mut multi_input = new_multivitamin();
    multi_input.timing_anchor = Some(TimingAnchor::WithMainMeal);
    let multi = h.service.create_regimen(USER, multi_input).await.unwrap();

    let mut late = taken(at(7, 0), at(10, 30), "evt-t4-late");
    late.regimen_id = t4.regimen.id;
    h.service.log_dose(USER, t4.regimen.id, late).await.unwrap();

    let stack = h.service.day_stack(USER, date()).await.unwrap();
    let conflict = stack
        .conflicts
        .iter()
        .find(|conflict| conflict.conflicting_regimen_id == multi.regimen.id)
        .expect("mineral at 13:00 vs late T4 at 10:30 is an ABSORPTION_CONFLICT");
    assert_eq!(conflict.safe_from, at(14, 30));
    let proposal = stack
        .proposals
        .iter()
        .find(|proposal| proposal.regimen_id == multi.regimen.id)
        .expect("lunch proposal after 14:30");
    assert_eq!(proposal.proposed_time, Some(at(14, 30)));
    assert_eq!(stack.ripple_shifts.len(), 1);
    assert_eq!(stack.ripple_shifts[0].new_scheduled_for, at(14, 30));
}

#[tokio::test]
async fn labs_update_and_delete_roundtrip() {
    let h = harness();
    let created = h
        .service
        .create_lab_result(
            USER,
            NewLabResult {
                panel_name: Some("Thyroid Panel".to_owned()),
                biomarker_key: "TSH".to_owned(),
                value: Some(Decimal::new(25, 1)),
                unit: Some("mIU/L".to_owned()),
                ref_low: Some(Decimal::new(4, 1)),
                ref_high: Some(Decimal::new(40, 1)),
                tested_at: Some(at(8, 0)),
                next_due_date: None,
                notes: None,
            },
        )
        .await
        .unwrap();
    assert_eq!(
        h.service.get_lab_result(USER, created.id).await.unwrap().id,
        created.id
    );
    assert!(matches!(
        h.service.get_lab_result(OTHER_USER, created.id).await,
        Err(HealthError::NotFound(_))
    ));
    // Invalid merged range rejected.
    assert!(matches!(
        h.service
            .update_lab_result(
                USER,
                created.id,
                &UpdateLabResult {
                    ref_low: Some(Some(Decimal::new(50, 1))),
                    ..UpdateLabResult::default()
                }
            )
            .await,
        Err(HealthError::Validation(_))
    ));
    let updated = h
        .service
        .update_lab_result(
            USER,
            created.id,
            &UpdateLabResult {
                value: Some(Some(Decimal::new(30, 1))),
                notes: Some(Some("  repeat in 3 months  ".to_owned())),
                ..UpdateLabResult::default()
            },
        )
        .await
        .unwrap();
    assert_eq!(updated.value, Some(Decimal::new(30, 1)));
    assert_eq!(updated.notes.as_deref(), Some("repeat in 3 months"));
    assert!(matches!(
        h.service.delete_lab_result(OTHER_USER, created.id).await,
        Err(HealthError::NotFound(_))
    ));
    h.service.delete_lab_result(USER, created.id).await.unwrap();
    assert!(matches!(
        h.service.get_lab_result(USER, created.id).await,
        Err(HealthError::NotFound(_))
    ));
}

#[tokio::test]
async fn delete_log_removes_log_tenantly() {
    let h = harness();
    let t4 = h.service.create_regimen(USER, new_t4()).await.unwrap();
    let mut log = taken(at(7, 0), at(7, 0), "evt-del");
    log.regimen_id = t4.regimen.id;
    let logged = h.service.log_dose(USER, t4.regimen.id, log).await.unwrap();
    assert!(matches!(
        h.service
            .delete_log(OTHER_USER, t4.regimen.id, logged.log.id)
            .await,
        Err(HealthError::NotFound(_))
    ));
    h.service
        .delete_log(USER, t4.regimen.id, logged.log.id)
        .await
        .unwrap();
    assert!(h.service.list_logs(USER, date()).await.unwrap().is_empty());
}
