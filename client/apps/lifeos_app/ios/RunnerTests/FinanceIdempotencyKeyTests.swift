import Foundation
import Testing
@testable import Runner

struct FinanceIdempotencyKeyTests {
  @Test func arabicInstaPayFixtureKeyIsDeterministicAndUuidFormatted() throws {
    let first = FinanceIdempotencyKey.make(
      sourceKind: "sms",
      identity: "InstaPay",
      material: FinanceFixtures.arabicInstaPaySms,
      occurredAt: FinanceFixtures.fixedDate
    )
    let second = FinanceIdempotencyKey.make(
      sourceKind: "sms",
      identity: "InstaPay",
      material: FinanceFixtures.arabicInstaPaySms,
      occurredAt: FinanceFixtures.fixedDate
    )
    #expect(first == second)
    #expect(first.range(of: #"^[0-9a-f]{8}-[0-9a-f]{4}-5[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$"#, options: .regularExpression) != nil)
  }

  @Test func subSecondJitterAndWhitespaceDoNotChangeTheKey() {
    let base = FinanceFixtures.fixedDate
    let early = FinanceIdempotencyKey.make(
      sourceKind: "sms",
      identity: " InstaPay ",
      material: FinanceFixtures.arabicInstaPaySms,
      occurredAt: base.addingTimeInterval(0.1)
    )
    let late = FinanceIdempotencyKey.make(
      sourceKind: "sms",
      identity: "InstaPay",
      material: FinanceFixtures.arabicInstaPaySms,
      occurredAt: base.addingTimeInterval(0.9)
    )
    #expect(early == late)
  }

  @Test func distinctEventsProduceDistinctKeys() {
    let base = FinanceFixtures.fixedDate
    let text = FinanceFixtures.arabicInstaPaySms
    let key = FinanceIdempotencyKey.make(sourceKind: "sms", identity: "InstaPay", material: text, occurredAt: base)
    let otherSender = FinanceIdempotencyKey.make(sourceKind: "sms", identity: "CIB", material: text, occurredAt: base)
    let otherText = FinanceIdempotencyKey.make(sourceKind: "sms", identity: "InstaPay", material: "\(text) 2", occurredAt: base)
    let otherSecond = FinanceIdempotencyKey.make(sourceKind: "sms", identity: "InstaPay", material: text, occurredAt: base.addingTimeInterval(1))
    let otherSource = FinanceIdempotencyKey.make(sourceKind: "structured", identity: "InstaPay", material: text, occurredAt: base)
    #expect(Set([key, otherSender, otherText, otherSecond, otherSource]).count == 5)
  }

  @Test func untimedSmsKeyIsStableAcrossInvocationsAndDistinctFromTimed() {
    let untimed = FinanceIdempotencyKey.make(
      sourceKind: "sms",
      identity: "InstaPay",
      material: FinanceFixtures.arabicInstaPaySms,
      occurredAt: nil
    )
    let untimedAgain = FinanceIdempotencyKey.make(
      sourceKind: "sms",
      identity: "InstaPay",
      material: FinanceFixtures.arabicInstaPaySms,
      occurredAt: nil
    )
    let timed = FinanceIdempotencyKey.make(
      sourceKind: "sms",
      identity: "InstaPay",
      material: FinanceFixtures.arabicInstaPaySms,
      occurredAt: FinanceFixtures.fixedDate
    )
    #expect(untimed == untimedAgain)
    #expect(untimed != timed)
  }

  @Test func eventIdempotencyKeyMatchesCanonicalTuple() {
    let event = FinanceCaptureEvent(
      kind: .bankSms,
      occurredAtIso: FinanceCaptureDate.iso(FinanceFixtures.fixedDate),
      rawText: FinanceFixtures.arabicInstaPaySms,
      sender: "InstaPay",
      merchant: nil,
      amount: nil,
      currency: nil,
      cardIdentifier: nil
    )
    let expected = FinanceIdempotencyKey.make(
      sourceKind: "sms",
      identity: "InstaPay",
      material: FinanceFixtures.arabicInstaPaySms,
      occurredAt: FinanceFixtures.fixedDate
    )
    #expect(event.idempotencyKey == expected)
  }

  @Test func smsRequestBodyCarriesVerbatimRawTextOnly() throws {
    let event = FinanceCaptureEvent(
      kind: .bankSms,
      occurredAtIso: FinanceCaptureDate.iso(FinanceFixtures.fixedDate),
      rawText: FinanceFixtures.arabicInstaPaySms,
      sender: "InstaPay",
      merchant: nil,
      amount: nil,
      currency: nil,
      cardIdentifier: nil
    )
    let dictionary = try jsonDictionary(event.requestBody())
    let source = try #require(dictionary["source"] as? [String: Any])
    #expect(source["source_kind"] as? String == "sms")
    #expect(source["raw_text"] as? String == FinanceFixtures.arabicInstaPaySms)
    #expect(source["sender"] == nil)
    #expect(source.count == 2, "Sender metadata must never be injected into raw_text or the wire body")
  }

  @Test func walletRequestBodyIsStructuredDebitWithDecimalStringAmount() throws {
    let event = FinanceCaptureEvent(
      kind: .walletTransaction,
      occurredAtIso: FinanceCaptureDate.iso(FinanceFixtures.fixedDate),
      rawText: nil,
      sender: nil,
      merchant: "Zayed Coffee",
      amount: "185.00",
      currency: "egp",
      cardIdentifier: "4821"
    )
    let dictionary = try jsonDictionary(event.requestBody())
    let source = try #require(dictionary["source"] as? [String: Any])
    #expect(source["source_kind"] as? String == "structured")
    #expect(source["direction"] as? String == "debit")
    #expect(source["amount"] as? String == "185.00")
    #expect(source["currency"] as? String == "EGP")
    #expect(source["merchant"] as? String == "Zayed Coffee")
    #expect(source["card_identifier"] == nil)
  }

  @Test func amountNormalizerKeepsDecimalStringsAndRejectsInvalidInput() {
    #expect(FinanceAmountNormalizer.normalize(" 1,240.75 ") == "1240.75")
    #expect(FinanceAmountNormalizer.normalize("185.00") == "185.00")
    #expect(FinanceAmountNormalizer.normalize("185") == "185")
    #expect(FinanceAmountNormalizer.normalize("0") == nil)
    #expect(FinanceAmountNormalizer.normalize("-5") == nil)
    #expect(FinanceAmountNormalizer.normalize("abc") == nil)
    #expect(FinanceAmountNormalizer.normalize("10.12345") == nil)
    #expect(FinanceAmountNormalizer.normalize("") == nil)
  }
}
