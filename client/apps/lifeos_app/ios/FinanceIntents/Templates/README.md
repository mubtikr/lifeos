# Finance capture shortcut templates (TASK-204A, T-P5-07)

Six downloadable shortcut template configurations for the Egyptian finance
sources in Doc 03 §4.2 Channel 2:

| File | Source |
|---|---|
| `banque_misr.json` | Banque Misr bank SMS alerts |
| `cib.json` | CIB card / account SMS alerts |
| `nbe.json` | National Bank of Egypt (NBE) SMS alerts |
| `qnb.json` | QNB Alahli bank SMS alerts (T-P5-07) |
| `instapay.json` | InstaPay transfer notifications |
| `vodafone_cash.json` | Vodafone Cash wallet notifications |

Each configuration is bundled into the Runner app bundle, exported through
`FinanceCaptureService.exportShortcutTemplateUrl(type)` and shared through the
native iOS share sheet via `FinanceCaptureService.shareShortcutTemplate(type)`
in the guided setup wizard (TASK-204B / T-P5-07 / T-W2-04, Doc 01 §9.2).

## What the configuration drives

1. **Personal Automation — SMS**: Shortcuts → Automation → "Message received",
   sender filter set to the institution's `sender_ids`, Run Immediately, action
   **Capture Bank SMS** (`CaptureBankSmsIntent`) with `Message Text` wired to the
   message content and `Sender` wired to the sender.
2. **Personal Automation — Apple Pay**: action **Capture Wallet Transaction**
   (`CaptureWalletTransactionIntent`) with Merchant, Amount (exact decimal
   string), Currency (ISO-4217, default EGP), Card Identifier and Timestamp.

The intent posts verbatim to `POST /api/v1/finance/capture` with a
deterministic `Idempotency-Key`, queues offline in the App Group SQLite queue
(`finance_capture_queue.sqlite`), and posts the 1-tap Confirm/Edit review
notification when Laya returns `route = review` (`triage_status =
pending_review`).
