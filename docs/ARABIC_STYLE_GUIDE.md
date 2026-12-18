# LifeOS — Arabic Style Guide & Glossary

**Status:** Proposed — pending founder sign-off (T-P6-01). This file is the single
source of truth for Arabic and English product copy, terminology, formatting and
localization review. It resolves conflicts between the chapter audits in
`SCREEN_RESEARCH.md` (Chapters 2 §6.1, 4 §7.1, 7 §8.6) and `RESEARCH.md` §4.6
into one canonical decision per concept. Until the founder records sign-off in
the task/PR, treat this document as the binding review baseline and do not
reintroduce an "Avoid" term.

Related documents:

- Migration architecture and helper APIs: [LOCALIZATION_MIGRATION.md](LOCALIZATION_MIGRATION.md)
- Per-screen verification evidence: [L10N_VERIFICATION.md](L10N_VERIFICATION.md)
- Authoring workflow: [AGENTS.md](../AGENTS.md)

## 1. Voice and tone

LifeOS is a **wise, curious, confident companion** — calm, specific and honest.
It never scolds, dramatises or hides what happened.

| Principle | Do | Avoid |
| --- | --- | --- |
| Voice | Wise, curious, confident; Modern Standard Arabic (MSA) with everyday Egyptian-friendly vocabulary where it is standard | Colloquial sentence fragments, literal calques, jargon |
| Tone | Calm and direct; acknowledge the moment without drama | Alarmist red copy, blame, false promises |
| Structure | Action/outcome first, then context; one idea per sentence | Noun piles, passive chains, "تم/سيتم" stacks |
| Address | Neutral second person (`يمكنك`, `لديك`); direct imperative for buttons (`أضف`, `احذف`) | Gendered adjectives/pronouns when avoidable |
| Numbers | Short sentences; put numbers in context (`خلال 3 أيام`) | Abbreviations (`س`, `د`, `h`, `m`, `دقيقة` dropped) |
| Honesty | Say what actually happened and what happens next | Promising behaviour the app does not perform |

**Titles:** under 20 words, concrete, no final full stop unless a sentence.
**Body:** sentence case, full stop for complete sentences, no exclamation marks.

## 2. Canonical glossary (single source)

The "Avoid" column is enforced by the localization quality gate unless a row is
explicitly allowlisted with an owning wave task. Canonical terms apply to ARB,
feature string files, native strings, semantics labels and notifications.

### 2.1 Core product concepts

| Concept | Canonical Arabic | Notes / avoid |
| --- | --- | --- |
| LifeOS (brand) | **LifeOS** | Never transliterate or translate; keep in Latin script. |
| Highlight / Today's Highlight | **إنجاز اليوم** (short: **الإنجاز**) | Resolves Ch4 vs Ch7: Ch7 wins. Avoid **مهمة اليوم** (reserved for actual ClickUp tasks), **المهمة**. |
| Laser Mode | **وضع الليزر** | Also use **ابدأ وضع الليزر** / **أوقف الليزر مؤقتًا**. Avoid **وضع التركيز**, **جلسة تركيز** for this feature. |
| Focus (metric/pillar) | **التركيز** | Distinct from Laser Mode. |
| Grace / Sick Mode | **وضع التسامح** | Avoid **وضع الراحة والتعافي**, **وضع الراحة**. |
| Drift | **تشتّت** | Unified spelling with shadda; avoid **تشتت**. |
| Drift Interceptor (banner) | **حاجب التشتّت** | Avoid literal "Drift Interceptor". |
| Focus Shield | **درع التركيز** | Channel heading: **هل تحتاج إلى تجاوز الحماية؟**; action **تجاوز الحماية**. |
| Pillars | **المحور / المحاور** | Resolves mixed محور/ركيزة to **المحور** for compact UI; avoid **الركيزة/الركائز** (wave tasks align onboarding, memory, war room). |
| Finance (module/pillar/screen) | **المال** | Resolves Ch2 §6.1 vs Ch7 §8.6: Ch2 wins because the shipped module name, Pulse card and onboarding pillar already use **المال**. Use **المالية** only as an adjective (`الحالة المالية`, `المعاملات المالية`); never as the standalone module label. |
| Business | **الأعمال** | Avoid **العمل** when meaning the pillar/module. |
| Career | **المسار المهني** | Avoid **المسار والدخل**. |
| Knowledge Library | **مكتبة المعرفة** | Avoid **المكتبة المعرفية**, **مكتبتك المعرفية**. |
| Growth (pillar) | **النمو** | Avoid **المعرفة** (collides with Knowledge Library). |
| Health & Habits | **الصحة والعادات** | — |
| Deen & Relations | **الدين وصلة الرحم** | Avoid **الدين والصلة**, **الصلة**. |
| Zakat | **الزكاة**; hawl **حَوْل الزكاة** (with fatha on ح) | Avoid **حول الزكاة** (reads "about Zakat") and **اكتمل حولك**. |
| Prayer anchors / prayer times | **مواقيت الصلاة** (label **مواقيت الصلاة**; individual anchors continue to use the prayer names) | Avoid **مراسل الصلاة**, **مراسي الصلاة**, **مرتكزات الصلاة**, **محطات الصلاة** as the canonical label (Ch4/Ch7 resolved to **مواقيت الصلاة**; task brief accepted محطات/مواقيت). |
| Pulse (tab/feature) | **النبض** | Tab label; the hub heading remains **وحدات الحياة**. |
| Pulse hub heading | **وحدات الحياة** | — |
| Horizon / Temporal Horizon | **أفق اليوم** (tab: **الأفق**) | Avoid **الأفق الزمني**, **المدى الزمني**. |
| Deen & Relations module subtitle | **الصلاة والأذكار والتواصل الأسري** | — |
| War Room / Strategy War Room | **غرفة الاستراتيجية** | Avoid **غرفة الحرب**. Weekly ritual: **المراجعة الأسبوعية**. |
| Briefing | **ملخص اليوم** | Avoid literal "briefing" or **إحاطة** unless context requires it. |
| Future Self | **مستقبلك** | Avoid **ذاتك المستقبلية** in user-facing titles (wave tasks align ARB). |
| North Star | **بوصلتك** (full: **بوصلة وجهتك**) | Avoid **النجم المرشد**. |
| Anti-Vision | **المستقبل الذي لا تريده** | Attribution form: **من مستقبلك الذي لا تريده**. Avoid **الرؤية المضادة**, **الرؤية السلبية**. |
| Value Search | **قبل أن تشتري** | Avoid **البحث عن القيمة**, **عائد الاستحواذ**. |
| Coach | **المرشد** (possessive UI: **مرشدك**) | Avoid **مرشد ذاتك المستقبلية**, **مدرّبك** unless founder renames. |
| Supervisor | **المشرف** | Schedule proposals: **مقترحات الجدولة**; queue: **قائمة جدولة المشرف**. |
| Laya (AI System 1) | **لايا** | Keep name; first use: **مساعدك لايا**. |
| Memory / facts | **الذاكرة / الحقيقة** | — |
| Memory Filmstrip | **ذكريات الأسبوع** | Avoid literal **شريط الذاكرة**. |
| Monthly / Weekly review | **مراجعة الشهر / مراجعة أسبوعك** | Avoid **مراجعة الحياة الأسبوعية**. |
| Rituals | **مراسم الصباح / مراسم المساء** (if used consistently); close day action **أغلق اليوم** | — |
| Quick Capture | **إضافة سريعة** | Resolves Ch2/Ch4 vs Ch7: avoid literal **التقاط سريع** (calque). In Finance use **تسجيل** for capture verbs. |
| Capture (finance verb) | **سجّل / تسجيل** | Avoid **التقاط** in finance contexts. |
| Memory Anchor / memory moment | **ذكرى اليوم** / **لحظة ذكرى** | Avoid **لحظة الذاكرة** calque where natural alternatives exist. |

### 2.2 Finance vocabulary

| Concept | Canonical Arabic | Notes / avoid |
| --- | --- | --- |
| Intent buckets | **فئات الإنفاق** (singular **فئة الإنفاق**; one bucket: **فئة**) | Avoid **سلال النية**, **سلة النية**, **تصنيف النية**. |
| Intent bucket names | **احتياجات أساسية** · **استثمار في العمل** · **تطوير ذاتي** · **صدقة ودعم العائلة** · **ترفيه ورغبات** · **تحويل بين حساباتك** · **دَين قابل للاسترداد** (or **مستحقات لك**) | Resolve variants per Ch2 §6.1; avoid **نمط حياة ورغبات**, **مبلغ مستحق** without direction. |
| Runway | **مدة تغطية المصاريف** | Avoid **المدرج**, **مدرج الأعمال**, **استمرارية الأعمال** as the label. |
| Cashflow | **الدخل والمصروفات الشهرية** (or **دخل الشهر ومصروفه**) | Avoid **التدفق الشهري** alone. |
| Wallet | **المحفظة / المحافظ** | Types: **نقدي**, **حساب بنكي**, **محفظة إلكترونية**; avoid **محفظة موبايل**, **بنك**. |
| Transaction | **عملية / عمليات** | Expense = **مصروف**; avoid **العملية** ambiguity in statuses. |
| Needs Review | **بحاجة إلى تصنيف** (triage) / **غير محددة** (missing wallet) | Avoid **يحتاج مراجعة** for both. |
| Open Finance | **افتح قسم المال** | Verb + object; avoid **افتح المال**. |
| Guided Shortcuts | **تطبيق الاختصارات (iOS)** on first mention; then **الاختصارات** | Avoid raw English action names (`Capture Wallet Transaction`, `Capture Bank SMS`) without approved Arabic labels. |

### 2.3 Actions and controls

| English | Canonical Arabic | Notes / avoid |
| --- | --- | --- |
| Retry | **أعد المحاولة** | Button verb + object; avoid noun **إعادة المحاولة**, **حاول مجددًا**. |
| Try again (prose) | **جرّب مرة أخرى** (or **حاول مرة أخرى** consistently per screen) | Do not mix with button label. |
| Cancel | **إلغاء** | Avoid **ليس الآن** for cancel/destructive confirmation; deferral uses **لاحقًا** only when genuinely deferrable. |
| Done | **تم** (status/confirmation) or **أكمل** (dialog action) | Choose by context; avoid bare **تم** passive sentences. |
| Close | **إغلاق** | — |
| Add | **أضف** | Verb; pair with object (**أضف إلى المكتبة**). |
| Save | **احفظ** / **حفظنا** (success) | Avoid passive **تم الحفظ**. |
| Delete / Forget | **احذف** / **انسَ** | Destructive account action: **احذف الحساب نهائياً**; avoid noun-only **حذف** buttons and **ليس الآن** in delete dialogs. |
| Sign out (device) | **سجّل الخروج** (action) | Status: **خرج من الحساب** / **غير نشط**; avoid noun **تسجيل الخروج**, **تم تسجيل الخروج**. |
| Export | **صدّر بياناتك** (action) / **تصدير بياناتك** (title) | Avoid **نزّل** for export; success: **حفظنا نسخة بياناتك في {path}**. |
| Lock Highlight | **ثبّت إنجاز اليوم** / **التثبيت** | Avoid **أغلق** / **إغلاق** for locking an Highlight. |
| Close day | **أغلق اليوم** | — |
| Lock app (biometrics) | **قفل التطبيق** | Avoid platform-only wording on other platforms. |
| Back | **عودة** | Avoid **رجوع** as navigation label/tooltip. |
| Approve | **موافقة** (compact) / **موافقة وإضافة إلى التقويم** (primary) | — |
| Shift time | **تغيير الوقت** / **نقل** (compact) | — |
| Dismiss | **تجاهل** | — |
| Rebalance | **أعد ترتيب يومي** / **إعادة ترتيب اليوم بنقرة واحدة** | — |

## 3. Copy patterns

### 3.1 Errors

Every error explains **what happened** and **what to do next**, without blame,
raw status codes, raw English `detail`, or vague openers.

- Open with **تعذّر …** (`تعذّر تحميل …`, `تعذّر حفظ …`, `تعذّر إرسال …`) or a
  specific active sentence (`لم نتمكن من …` only where `تعذّر` is unnatural).
- Then the calm consequence / next step: `تقويمك لم يتغيّر — حاول مرة أخرى.`
- Do not open with **فشل**, **خطأ**, **حدث خطأ ما**, or a raw HTTP status.
- Active voice for success and recovery: `حفظنا نسختك.` not `تم حفظ النسخة.`
- Never show English server `detail` in Arabic UI; map `ProblemDetails.code`
  (+ structured fields) via localized copy (see §7).

**Canonical examples**

| Context | Copy |
| --- | --- |
| Generic screen failure | **تعذّر تحميل هذه الشاشة.** تحقّق من اتصالك ثم أعد المحاولة. |
| Pairing failure | **انتهت صلاحية الرمز على الأرجح.** اطلب رمزًا جديدًا. |
| Export success | **حفظنا نسخة بياناتك في {path}.** (isolate `{path}` with LRI/PDI) |
| Sign out device confirm | **هل تريد تسجيل الخروج من هذا الجهاز؟** `سنسجّل خروج «{deviceName}»…` |
| Sign out device success | **خرج {deviceName} من حسابك.** |
| Account deletion confirm | **احذف الحساب نهائياً** — body explains permanence; cancel = **إلغاء**. |
| Empty timeline | **لا توجد فترات على الخط الزمني بعد.** |
| Empty filmstrip error | **تعذّر تحميل أسبوعك.** |

### 3.2 Empty states

- Open with a welcoming or neutral statement (avoid `لا يوجد …` / `لا … بعد`
  unless factual). Title + one line of guidance + one clear primary CTA.
- Example: **ستظهر اشتراكاتك هنا** + **نكتشفها من معاملاتك المالية، أو سجّلها
  يدويًا الآن.**
- Do not dead-end users into unreachable onboarding; point to an in-place action.

### 3.3 Success and confirmations

- Confirm the outcome and the next value/step: **أضفنا ذكراك إلى ذكريات هذا
  الأسبوع.** · **خرج {deviceName} من حسابك.**
- Confirmation dialogs ask a direct question and state consequences; destructive
  primary repeats the verb + object (`احذف الحساب نهائياً`), cancel is **إلغاء**.
- No false promises: do not say something syncs, cancels or submits when the app
  does not perform that action.

### 3.4 Buttons

Verb + object (direct imperative), sentence case, no trailing punctuation.
Compact chips may use a short noun/verb only when space-bound (e.g. **موافقة**),
but primary CTAs state the object (`احذف الحساب نهائياً`, `أضف إلى المكتبة`,
`أعد المحاولة`). Never use a noun alone when a verb+object fits.

## 4. Script, punctuation and bidi

- Use Arabic punctuation: `،` (comma), `؛` (semicolon), `؟` (question mark),
  `«…»` for quotes, `–` for ranges, `—` for parenthetical dashes, `…` for
  ellipsis. Do not use ASCII `,` or `?` in Arabic prose; do not add a space
  before punctuation.
- Keep Latin-script tokens isolated when they sit inside Arabic sentences:
  emails, paths, URLs, clock ranges, codes, IDs, amounts. Use the shared helpers
  in `lib/core/l10n/l10n_bidi.dart` (`ltrIsolate`, `rtlIsolate`, `autoIsolate`),
  which wrap with Unicode isolates U+2066/U+2067/U+2068 … U+2069.
- Clock ranges in RTL use `start–end` in an LTR isolate
  (`\u2066HH:mm–HH:mm\u2069`).
- Mixed numbers with signs/units (`+9%`, `4 / 5`, `1,234.50 EGP`) are isolated
  or wrapped in an explicit `Directionality(textDirection: TextDirection.ltr)`
  tabular readout.
- Do not force `TextDirection.ltr` on whole Arabic labels; custom painters must
  read `Directionality.of(context)` and `MediaQuery.textScalerOf(context)`.

## 5. Numbers, dates, time and currency

### 5.1 Digits

- **Canonical digit policy: Western digits `0–9`** in both English and Arabic,
  with `,` thousands grouping and `.` decimals (`1,234.50`).
- Use `intl` with locale `'ar'` (not `ar_EG`, which switches to Arabic-Indic
  digits). Never mix Arabic-Indic and Western digits in one surface.
- Arabic-Indic digits may only appear where user input/legacy content itself
  contains them; normalize before formatting when possible.

### 5.2 Currency and amounts

- Never concatenate currency codes inline (`'${amount} ${currency}'`). Use the
  shared formatter (`LifeOsFormats.currency`).
- Tabular metadata uses the ISO code (`EGP`, `USD`) or localized symbol
  consistently per surface: Arabic convention **`1,234.50 ج.م`** (or
  **`1,234.50 EGP`** in dense tables). Do not show `EGP 1,234.50` in Arabic prose.
- Signed amounts isolate the sign and digits (`+1,234.50` / `−250.00`) in LTR.
- Use `NumberFormat`/`DateFormat` with the active locale; no manual padding for
  dates or currency.

### 5.3 Dates and times

- Dates use localized names: **12 ديسمبر 2026**, **الخميس، 16 أبريل**; relative
  labels **اليوم، أمس، غدًا**. Never expose raw ISO `YYYY-MM-DD` in UI.
- Times: **5:30 م** / **8:30 ص**; dense 24-hour metadata may use `16:15` inside
  an LTR isolate. Ranges use `–`: **5:30 م – 6:30 م** (isolated as needed).
- Durations use ICU plurals (e.g. **6 ساعات و20 دقيقة**); avoid `6h 20m`, `20m`,
  `د`, `س`, `h`, `m` abbreviations in Arabic UI.

### 5.4 ICU plurals and selects

Arabic cardinal plural categories are mandatory for every counted noun:

| Category | When | Example (دقيقة) |
| --- | --- | --- |
| `zero` | 0 | `0 دقيقة` |
| `one` | 1 | `دقيقة واحدة` |
| `two` | 2 | `دقيقتان` |
| `few` | 3–10 | `3 دقائق` |
| `many` | 11–99 | `11 دقيقة` |
| `other` | 100+ / non-integer | `100 دقيقة` |

English uses `one` / `other` (plus `=0` where the zero label is special). Every
counted string uses ICU `plural` in ARB — no manual `$count` concatenation and
no ternary singular/plural branches. Use ICU `select` for enum/branching copy
when a value has more than two localized forms.

## 6. Gender-neutral phrasing

- Prefer neutral constructions: **يمكنك**, **لديك**, **سجّلنا**, **سنرسل**,
  **جرّب**, **أكمل**, or nominal sentences; avoid gendered adjectives/pronouns
  (`جاهز/جاهزة`, `مشغول/مشغولة`) when addressing the user.
- Use imperative verb forms (standard MSA) for actions, not gendered nouns.
- For people/relatives, use the relationship label (`القريب`, `فرد العائلة`)
  and avoid possessive pronouns that imply gender where possible.
- When a sentence needs a subject pronoun, prefer `أنت` only if unavoidable;
  otherwise restructure as passive-free nominal or first-person plural.

## 7. Structured server localization contract

Client UI must render **codes + structured fields**, never raw English
`ProblemDetails.detail` in Arabic (except legacy `invalid_request` detail when
no structured mapping exists, preserved until backend T-API-01/03/04 lands).

- RFC 7807 envelope: `{type, title, status, detail, instance, code, fields?}`.
- Supported/expected codes: `invalid_credentials`, `email_taken`,
  `rate_limited`, `pairing_expired`, `invalid_token`, `token_expired`,
  `token_reuse`, `invalid_request`, `over_constraint`.
- Structured fields (T-API-01/03/04):
  - `invalid_request`: `fields: {field: "email" | "password", reason: "invalid_email" | "password_too_short" | ...}`. Never rely on English detail regex.
  - `over_constraint`: `fields: {requested_hours, available_hours, deficit_hours}` (numbers), replacing the English `detail` regex in onboarding.
  - Doctor summary / unlock criteria / enums / statuses / dates: server returns
    stable codes or ISO dates; client maps to localized strings and formats dates
    locally (`LifeOsFormats.date`).
- Request language: backend accepts `Accept-Language: ar|en` and/or `?lang=ar`;
  client support starts in `lifeosRequestOptions(locale: ...)`. Persisted locale
  is the source of truth; coordinate exact query/header contract with T-API.
- Do not display server `enum` wire values (`in_progress`, `book`) or raw ISO
  dates; map them through local tables (see migration doc).

## 8. Forbidden patterns

| Forbidden pattern | Why | Use instead |
| --- | --- | --- |
| Opening with **فشل** (`فشل …`) | Blames/negative; skill bans | **تعذّر …** + next step |
| Vague **حدث خطأ ما** / bare **خطأ** opener | No cause or recovery | Specific **تعذّر …** sentence |
| Passive **تم …** / **سيتم …** / **يتم …** | Indirect, bureaucratic | Active voice: `حفظنا…`, `سنسجّل…`, `يُحفظ` only if unavoidable (prefer active) |
| `تم` / `سيتم` as the main verb of success/error | Mechanical, hides actor | State outcome + next value |
| Literal calques: **سلات/سلال النية**, **المدرج**, **الرؤية المضادة**, **البحث عن القيمة**, **النجم المرشد**, **الدين والصلة**, **مراسل/مراسي الصلاة**, **على بعد نقرتين**, **قابلة للفوز**, **لنبدأ الحفر**, **قاطعنا شيء ما**, **ألغِ ووفّر**, **عائد الاستحواذ**, **استخدامك للحياة** | Unnatural MSA/English syntax | Canonical glossary terms + natural Arabic |
| Abbreviations `س`, `د`, `m`, `h` for units | Ambiguous, especially mixed bidi | Full ICU plural units |
| Raw English UI/action names (e.g. `Capture Wallet Transaction`) | Untranslated leak | Approved Arabic label; brand tokens only in §9 |
| Raw ISO dates, raw enums, raw server `detail` in Arabic UI | Technical leak | Localized formatter / code map |
| **انقر هنا** / bare **اضغط** | Skill bans generic links | Action verb + object |
| False promises (`ألغِ ووفّر`, sync when unsupported) | Breaks trust | Truthful guidance + next step |

## 9. Allowed Latin tokens (brand/technical allowlist)

The hardcoded-English scanner permits only these Latin tokens/patterns in
Arabic UI; everything else must be localized:

- **Brands/products:** LifeOS, Mac, macOS, iPhone, iPad, iOS, Android, Windows,
  Apple, Apple Health, HealthKit, Apple Watch, Face ID, Touch ID, Siri,
  Shortcuts, Google, Google Calendar, ClickUp, Coursera, Brave, Chrome, Safari,
  Arc, Laya/لايا, CIB, MCP, NFC, QR, ISBN, URL, JSON, SMS, HRV, EGP, USD.
- **Physical keys/shortcuts:** `⌘⇧Space`, `⌘K`, `Esc`, `Enter`, `⌘`, `⇧`, `⌥`,
  `⌃`.
- **File names/extensions:** `.json`, `lifeos-export-…json`, data paths.
- **Technical values in dedicated technical contexts:** currency ISO codes in
  tabular metadata, email addresses, URLs, ISBN/QR payloads, code identifiers in
  developer-only surfaces (never user-facing Arabic prose).
- Brand tokens still get bidi isolation when embedded in an Arabic sentence.
- Do not translate app display name **LifeOS**; Android/iOS/macOS app labels stay
  **LifeOS** unless the founder decides a transliteration.

## 10. Screen fix examples (from chapter tables)

These are binding examples; wave agents apply the full chapter tables.

| Screen / key | Before (avoid) | After (canonical) |
| --- | --- | --- |
| Today Highlight / `todayHighlight` | مهمة اليوم | **إنجاز اليوم** |
| Laser CTA | ابدأ وضع التركيز / بدء الليزر | **ابدأ وضع الليزر** |
| Grace setting | وضع الراحة والتعافي | **وضع التسامح** |
| Knowledge tab / card | المكتبة المعرفية | **مكتبة المعرفة** |
| Deen & Relations | الدين والصلة | **الدين وصلة الرحم** |
| Prayer anchors | مراسل الصلاة / مراسي الصلاة / مرتكزات الصلاة | **مواقيت الصلاة** |
| Horizon title | الأفق الزمني | **أفق اليوم** |
| Horizon empty highlight | مهمة اليوم | **إنجاز اليوم** |
| Horizon timeline empty | لا توجد كتل على الخط الزمني بعد. | **لا توجد فترات على الخط الزمني بعد.** |
| Settings Grace title | وضع الراحة والتعافي | **وضع التسامح** |
| Settings biometric | قفل التطبيق ببصمة الوجه / اللمس (platform-specific) | **قفل التطبيق بالبصمة** (English: Face ID / Touch ID App Lock) |
| Settings export | تصدير كل البيانات / نزّل نسخة JSON | **صدّر بياناتك** / **حفظنا نسخة بياناتك في {path}** |
| Export done | تم حفظ التصدير في {path} | **حفظنا نسخة بياناتك في {path}** (path isolated) |
| Revoke device action | إلغاء الوصول / إلغاء الربط | **سجّل الخروج** (confirm: **هل تريد تسجيل الخروج من هذا الجهاز؟**) |
| Revoked snack | تم تسجيل خروج {deviceName}. | **خرج {deviceName} من حسابك.** |
| Pairing failed | فشل الربط. ربما انتهت صلاحية الرمز. | **انتهت صلاحية الرمز على الأرجح.** اطلب رمزًا جديدًا. |
| Confirm pairing | سيتم تسجيل الدخول لجهاز «{deviceName}»… | **سنسجّل دخول «{deviceName}» إلى حسابك في LifeOS.** |
| Sign-in subtitle | ادخل إلى قمرة القيادة اليومية الهادئة. | **سجّل الدخول إلى مساحة يومك الهادئة.** |
| Delete account confirm | ليس الآن / حذف | **احذف الحساب نهائياً** / **إلغاء** |
| Generic error | حدث خطأ ما. / فشل التحميل | **تعذّر تحميل هذه الشاشة.** تحقّق من اتصالك ثم أعد المحاولة. |
| Filmstrip error | لم يُحمّل الأسبوع. | **تعذّر تحميل أسبوعك.** |
| Evening done | تم إنهاء اليوم. | **أتممت يومك.** |
| Empty onboarding / deficit | — | ICU plural copy in T-P6-04 table |
| Quick capture coming soon | قريبًا | **يتوفّر مع إطلاق وحدته** |
| Retry | إعادة المحاولة / حاول مجددًا | **أعد المحاولة** |
| Zakat | حول الزكاة / اكتمل حولك | **حَوْل الزكاة** / **اكتمل حَوْل الزكاة** |
| Anti-Vision | الرؤية المضادة | **المستقبل الذي لا تريده** |
| North Star | النجم المرشد | **بوصلتك** |
| Value Search error | تعذر إكمال البحث عن القيمة. | **تعذّر إكمال البحث.** |
| Intent buckets | سلال النية | **فئات الإنفاق** |
| Runway | المدرج / مدرج الأعمال | **مدة تغطية المصاريف** |
| Finance card | المالية | **المال** |
| Export path snackbar | تم حفظ التصدير في {path} | **حفظنا نسخة بياناتك في {path}** with `ltrIsolate(path)` |
| Number/date | تستحق خلال 3 س / 2026-12-12 | **تستحق خلال 3 ساعات** / **12 ديسمبر 2026** |

## 11. Authoring and review workflow

1. **Copy changes:** prefer ARB keys (`lib/l10n/app_en.arb`, `app_ar.arb`)
   with semantic names, `@key` descriptions and placeholder metadata. See
   [LOCALIZATION_MIGRATION.md](LOCALIZATION_MIGRATION.md) for the migration
   pattern for the remaining feature-local `*_strings.dart` files.
2. **Feature strings wrappers:** new/migrated strings live in ARB; feature
   classes become thin compatibility wrappers over `AppLocalizations` (no dead
   `_t(en, ar)` pairs). Legacy files must be migrated by their wave task; do not
   add new `_t` pairs.
3. **Placeholders/ICU:** ALWAYS use ICU `plural`/`select` for counts; Arabic
   must cover `zero/one/two/few/many/other`. Format numbers/dates/currency with
   `LifeOsFormats`; isolate Latin runs with `lib/core/l10n/l10n_bidi.dart`.
4. **Quality gates (CI):** run from `client/apps/lifeos_app`:
   ```bash
   flutter gen-l10n
   flutter test test/l10n_parity_test.dart test/l10n_quality_test.dart \
     test/l10n_format_test.dart test/rtl_direction_test.dart
   dart run tool/l10n_scanner.dart
   ```
   `melos run test` also runs these tests. The scanner and quality tests fail on
   new banned patterns, untranslated/identical strings, missing placeholders,
   missing ICU plurals for count keys, or unapproved English UI literals.
5. **Allowlists:** every allowlist entry must name the exact key/string, a reason
   and the owning wave task (T-P6-04…T-P6-10). Do not add entries without a task
   reference; wave tasks remove their entries after rewriting.
6. **Golden/device review:** visible copy or RTL direction changes require
   updating the affected six-variant goldens (`--update-goldens` only after
   review) and device verification (Android Genymotion → iOS → macOS per Doc 09
   Guard 2). Record evidence in [L10N_VERIFICATION.md](L10N_VERIFICATION.md).
7. **Founder sign-off:** record approval (date, approver, PR/task link) in this
   file's header when obtained; until then mark status as Proposed and do not
   claim final approval.
