import Foundation
import ApptentiveKit

extension Apptentive {
  // Registration starts the targeting request but can finish before it returns.
  // Until then, 7.4.0's placeholder manifest contains only this fallback.
  // A real manifest can be empty or have no matching campaign.
  func engageWhenReady(event: Event, timeoutMs: Int) async throws -> Bool {
    let deadline = ProcessInfo.processInfo.systemUptime + Double(timeoutMs) / 1000
    while ProcessInfo.processInfo.systemUptime < deadline {
      let interactions = await getInteractionList()
      guard interactions.count == 1, interactions.first?.id == "message_center_fallback" else {
        break
      }

      let remaining = deadline - ProcessInfo.processInfo.systemUptime
      guard remaining > 0 else { break }
      try await Task.sleep(nanoseconds: UInt64(min(remaining, 0.05) * 1_000_000_000))
    }

    // An engagement increments metrics even if no dialog appears. Never retry it.
    return try await engage(event: event)
  }
}
