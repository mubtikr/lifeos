//! Server-side catalog of the iOS Shortcuts finance templates (TASK-502
//! T-P5-05). Mirrors the five templates shipped in
//! `client/apps/lifeos_app/ios/FinanceIntents/Templates` and adds the QNB
//! template required by Doc 03 §4.2 / Doc 07 §3.1-41.

/// Static metadata for one shareable Shortcut template.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ShortcutTemplate {
    /// Stable template key (JSON `type`).
    pub template_type: &'static str,
    /// Institution display name.
    pub institution: &'static str,
    /// English display name.
    pub display_name_en: &'static str,
    /// Arabic display name.
    pub display_name_ar: &'static str,
    /// SMS sender ids the automation filters on.
    pub sender_ids: &'static [&'static str],
    /// English trigger keywords.
    pub trigger_keywords_en: &'static [&'static str],
    /// Arabic trigger keywords.
    pub trigger_keywords_ar: &'static [&'static str],
    /// Supported ISO-4217 currencies.
    pub currencies: &'static [&'static str],
    /// Client artifact path for the installable `.shortcut` template.
    pub artifact_ref: &'static str,
    /// Optional hosted install URL (none until artifacts are published).
    pub install_url: Option<&'static str>,
}

/// Every allowlisted template, sorted by key.
pub const SHORTCUT_TEMPLATES: &[ShortcutTemplate] = &[
    ShortcutTemplate {
        template_type: "banque_misr",
        institution: "Banque Misr",
        display_name_en: "Banque Misr",
        display_name_ar: "بنك مصر",
        sender_ids: &["BanqueMisr", "BMisr"],
        trigger_keywords_en: &["debited", "credited", "card", "available balance"],
        trigger_keywords_ar: &["تم خصم", "تم ايداع", "بطاقتك", "الرصيد المتاح"],
        currencies: &["EGP", "USD"],
        artifact_ref: "ios/FinanceIntents/Templates/banque_misr.json",
        install_url: None,
    },
    ShortcutTemplate {
        template_type: "cib",
        institution: "Commercial International Bank",
        display_name_en: "CIB",
        display_name_ar: "البنك التجاري الدولي",
        sender_ids: &["CIB", "CIBEgypt"],
        trigger_keywords_en: &["Your CIB card", "was used for", "purchase"],
        trigger_keywords_ar: &["البنك التجاري الدولي", "بطاقة CIB", "تم خصم"],
        currencies: &["EGP", "USD"],
        artifact_ref: "ios/FinanceIntents/Templates/cib.json",
        install_url: None,
    },
    ShortcutTemplate {
        template_type: "instapay",
        institution: "InstaPay",
        display_name_en: "InstaPay",
        display_name_ar: "انستاباي",
        sender_ids: &["InstaPay"],
        trigger_keywords_en: &["InstaPay", "transferred", "Ref"],
        trigger_keywords_ar: &["انستاباي", "تم تحويل", "تم ايداع", "مبلغ"],
        currencies: &["EGP"],
        artifact_ref: "ios/FinanceIntents/Templates/instapay.json",
        install_url: None,
    },
    ShortcutTemplate {
        template_type: "nbe",
        institution: "National Bank of Egypt",
        display_name_en: "NBE",
        display_name_ar: "البنك الأهلي المصري",
        sender_ids: &["NBE", "NBEgypt"],
        trigger_keywords_en: &["debited", "credited", "account", "balance"],
        trigger_keywords_ar: &["تم سحب", "تم خصم", "البنك الاهلي المصري", "حسابكم"],
        currencies: &["EGP", "USD"],
        artifact_ref: "ios/FinanceIntents/Templates/nbe.json",
        install_url: None,
    },
    ShortcutTemplate {
        template_type: "qnb",
        institution: "QNB Alahli",
        display_name_en: "QNB Alahli",
        display_name_ar: "بنك QNB الأهلي",
        sender_ids: &["QNB", "QNBAhli", "QNBAlahli"],
        trigger_keywords_en: &["QNB", "debited", "credited", "purchase", "withdrawal"],
        trigger_keywords_ar: &["QNB", "بنك QNB", "تم خصم", "تم سحب", "شراء"],
        currencies: &["EGP", "USD"],
        artifact_ref: "ios/FinanceIntents/Templates/qnb.json",
        install_url: None,
    },
    ShortcutTemplate {
        template_type: "vodafone_cash",
        institution: "Vodafone Cash",
        display_name_en: "Vodafone Cash",
        display_name_ar: "فودافون كاش",
        sender_ids: &["VodafoneCash", "VF-Cash"],
        trigger_keywords_en: &["Vodafone Cash", "balance"],
        trigger_keywords_ar: &["فودافون كاش", "تم تحويل", "تم ايداع", "رصيدك الحالي"],
        currencies: &["EGP"],
        artifact_ref: "ios/FinanceIntents/Templates/vodafone_cash.json",
        install_url: None,
    },
];

/// Returns the allowlisted template matching `template_type`.
#[must_use]
pub fn find_template(template_type: &str) -> Option<&'static ShortcutTemplate> {
    SHORTCUT_TEMPLATES
        .iter()
        .find(|template| template.template_type == template_type)
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::path::PathBuf;

    use serde_json::Value;

    use super::*;

    fn client_templates_dir() -> PathBuf {
        PathBuf::from(env!("CARGO_MANIFEST_DIR"))
            .join("../../../client/apps/lifeos_app/ios/FinanceIntents/Templates")
    }

    fn strings(value: &Value, key: &str) -> Vec<String> {
        value[key]
            .as_array()
            .unwrap()
            .iter()
            .map(|entry| entry.as_str().unwrap().to_owned())
            .collect()
    }

    #[test]
    fn templates_match_the_shipped_client_json_files() {
        let dir = client_templates_dir();
        let mut entries: Vec<String> = std::fs::read_dir(&dir)
            .unwrap()
            .filter_map(|entry| entry.ok())
            .filter_map(|entry| entry.file_name().into_string().ok())
            .filter(|name| name.ends_with(".json"))
            .collect();
        entries.sort();
        assert_eq!(entries.len(), 6, "six shipped templates: {entries:?}");
        for name in entries {
            let raw = std::fs::read_to_string(dir.join(&name)).unwrap();
            let json: Value = serde_json::from_str(&raw).unwrap();
            let template_type = json["type"].as_str().unwrap();
            let catalog = find_template(template_type)
                .unwrap_or_else(|| panic!("catalog missing {template_type}"));
            assert_eq!(catalog.institution, json["institution"].as_str().unwrap());
            assert_eq!(
                catalog.display_name_en,
                json["display_name_en"].as_str().unwrap()
            );
            assert_eq!(
                catalog.display_name_ar,
                json["display_name_ar"].as_str().unwrap()
            );
            assert_eq!(catalog.sender_ids, strings(&json, "sender_ids"));
            assert_eq!(
                catalog.trigger_keywords_en,
                strings(&json, "trigger_keywords_en")
            );
            assert_eq!(
                catalog.trigger_keywords_ar,
                strings(&json, "trigger_keywords_ar")
            );
            assert_eq!(catalog.currencies, strings(&json, "currencies"));
            assert_eq!(
                catalog.artifact_ref,
                format!("ios/FinanceIntents/Templates/{name}")
            );
        }
    }

    #[test]
    fn qnb_is_allowlisted_and_unknown_types_are_rejected() {
        let qnb = find_template("qnb").unwrap();
        assert_eq!(qnb.display_name_en, "QNB Alahli");
        assert!(!qnb.display_name_ar.is_empty());
        assert!(qnb.sender_ids.contains(&"QNB"));
        assert!(qnb.artifact_ref.ends_with("qnb.json"));
        assert!(find_template("bogus_bank").is_none());
    }
}
