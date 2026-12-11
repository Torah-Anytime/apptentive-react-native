import Foundation
import ApptentiveKit

@objc(ApptentiveModule) class ApptentiveModule: RCTEventEmitter {

  // Register the Apptentive iOS SDK
  @objc(register:resolver:rejecter:)
  func register(_ configuration: Dictionary<String,Any>, resolver resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    guard let distributionName = configuration["distributionName"] as? String,
          let distributionVersion = configuration["distributionVersion"] as? String
    else {
      return reject("Apptentive Error", "Internal error: missing distribution information", nil)
    }

    // SDK 7 uses OSLog filtering. Continue validating the existing configuration field.
    if let logLevel = configuration["logLevel"] as? String, RNLogLevel(rawValue: logLevel) == nil {
      return reject("Apptentive Error", "Unrecognized log level value “\(logLevel)”", nil)
    }

    guard let apptentiveKey = configuration["apptentiveKey"] as? String,
          let apptentiveSignature = configuration["apptentiveSignature"] as? String
    else {
      return reject("Apptentive Error", "Missing key or signature", nil)
    }

    DispatchQueue.main.async {
      let apptentive = Apptentive.shared
      apptentive.distributionName = distributionName
      apptentive.distributionVersion = distributionVersion
      // Keep the bridge’s existing theme when registering with SDK 7.
      apptentive.theme = .apptentive

      apptentive.register(with: .init(key: apptentiveKey, signature: apptentiveSignature), completion: { result in
        switch result {
        case .success:
          resolve(true)
        case .failure(let error):
          reject("Apptentive Error", "Could not register Apptentive", error)
        }
      })
    }
  }

  // Engage an event by an event name string
  @objc(engage:resolver:rejecter:)
  func engage(_ event: String, resolver resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    DispatchQueue.main.async {
      Apptentive.shared.engage(event: Event(name: event), completion: { (result) -> Void in
        switch result {
        case .success(let launchedInteraction):
          resolve(launchedInteraction)
        case .failure(let error):
          reject("Apptentive Error", "Error engaging event \(event)", error)
        }
      })
    }
  }

  @objc(engageWhenReady:timeoutMs:resolver:rejecter:)
  func engageWhenReady(_ event: String, timeoutMs: Int, resolver resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
    Task { @MainActor in
      do {
        let shown = try await Apptentive.shared.engageWhenReady(event: Event(name: event), timeoutMs: timeoutMs)
        resolve(shown)
      } catch {
        reject("Apptentive Error", "Error engaging event \(event)", error)
      }
    }
  }

  // Show the Apptentive Message Center
  @objc(showMessageCenter:rejecter:)
  func showMessageCenter(_ resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    DispatchQueue.main.async {
      Apptentive.shared.presentMessageCenter(from: nil, completion: { (result) -> Void in
        switch result {
        case .success(let launchedMessageCenter):
          resolve(launchedMessageCenter)
        case .failure(let error):
          reject("Apptentive Error", "Error presenting Message Center.", error)
        }
      })
    }
  }

  // Set person name
  @objc(setPersonName:resolver:rejecter:)
  func setPersonName(_ name: String, resolver resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    DispatchQueue.main.async {
      Apptentive.shared.personName = name
      resolve(true)
    }
  }

  // Get person name, empty string is there is none
  @objc(getPersonName:rejecter:)
  func getPersonName(_ resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    DispatchQueue.main.async {
      resolve(Apptentive.shared.personName ?? "")
    }
  }

  // Set person email
  @objc(setPersonEmail:resolver:rejecter:)
  func setPersonEmail(_ email: String, resolver resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    DispatchQueue.main.async {
      Apptentive.shared.personEmailAddress = email
      resolve(true)
    }
  }

  // Get person email, empty string is there is none
  @objc(getPersonEmail:rejecter:)
  func getPersonEmail(_ resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    DispatchQueue.main.async {
      resolve(Apptentive.shared.personEmailAddress ?? "")
    }
  }

  // Add person custom data based on key string and value of type bool, number, or string
  @objc(addCustomPersonData:value:resolver:rejecter:)
  func addCustomPersonData(_ key: String, value: Any, resolver resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    DispatchQueue.main.async {
      if let value_number = value as? NSNumber, CFGetTypeID(value_number) == CFBooleanGetTypeID() {
        Apptentive.shared.personCustomData[key] = value_number as? Bool
      }
      else if let value_int = value as? Int {
        Apptentive.shared.personCustomData[key] = value_int
      }
      else if let value_double = value as? Double {
        Apptentive.shared.personCustomData[key] = value_double
      }
      else if let value_float = value as? Float {
        Apptentive.shared.personCustomData[key] = value_float
      }
      else if let value_str = value as? String {
        Apptentive.shared.personCustomData[key] = value_str
      } else {
        let dataType = type(of: value)
        reject("Apptentive Error","Invalid type of person custom data: \(dataType)", nil)
        return
      }
      resolve(true)
    }
  }

  // Remove person custom data based on key string
  @objc(removeCustomPersonData:resolver:rejecter:)
  func removeCustomPersonData(_ key: String, resolver resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    DispatchQueue.main.async {
      Apptentive.shared.personCustomData[key] = nil
      resolve(true)
    }
  }

  // Add device custom data based on key string and value of type bool, number, or string
  @objc(addCustomDeviceData:value:resolver:rejecter:)
  func addCustomDeviceData(_ key: String, value: Any, resolver resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    DispatchQueue.main.async {
      if let value_number = value as? NSNumber, CFGetTypeID(value_number) == CFBooleanGetTypeID() {
        Apptentive.shared.deviceCustomData[key] = value_number as? Bool
      }
      else if let value_int = value as? Int {
        Apptentive.shared.deviceCustomData[key] = value_int
      }
      else if let value_double = value as? Double {
        Apptentive.shared.deviceCustomData[key] = value_double
      }
      else if let value_float = value as? Float {
        Apptentive.shared.deviceCustomData[key] = value_float
      }
      else if let value_str = value as? String {
        Apptentive.shared.deviceCustomData[key] = value_str
      } else {
        let dataType = type(of: value)
        reject("Apptentive Error","Invalid type of device custom data: \(dataType)", nil)
        return
      }
      resolve(true)
    }
  }

  // Remove device custom data based on key string
  @objc(removeCustomDeviceData:resolver:rejecter:)
  func removeCustomDeviceData(_ key: String, resolver resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    DispatchQueue.main.async {
      Apptentive.shared.deviceCustomData[key] = nil
      resolve(true)
    }
  }

  // Check if an event name will launch an interaction
  @objc(canShowInteraction:resolver:rejecter:)
  func canShowInteraction(_ event: String, resolver resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    DispatchQueue.main.async {
      Apptentive.shared.canShowInteraction(event: Event(name: event), completion: { (result) -> Void in
        switch result {
        case .success(let canShowInteraction):
          resolve(canShowInteraction)
        case .failure(let error):
          reject("Apptentive Error", "Error checking if event \(event) can launch an Apptentive interaction.", error)
        }
      })
    }
  }

  // Check if Message Center can be shown
  // Not implemented in iOS
  @objc(canShowMessageCenter:rejecter:)
  func canShowMessageCenter(_ resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    // Not Implemented
    resolve(true)
  }

  // Get unread message count in Message Center
  @objc(getUnreadMessageCount:rejecter:)
  func getUnreadMessageCount(_ resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) -> Void {
    DispatchQueue.main.async {
      resolve(Apptentive.shared.unreadMessageCount)
    }
  }

  // MARK: - Events

  struct EventName {
    static let unreadMessageCountChanged = "onUnreadMessageCountChanged"
  }

  private var observation: NSKeyValueObservation?

  override func constantsToExport() -> [AnyHashable : Any]! {
    ["unreadMessageCountChangedEvent": "onUnreadMessageCountChanged"]
  }

  override func supportedEvents() -> [String]! {
    return [EventName.unreadMessageCountChanged]
  }

  override func startObserving() {
    DispatchQueue.main.async {
      self.observation = Apptentive.shared.observe(\.unreadMessageCount, options: [.old, .new]) { [weak self] _, change in
        if let count = change.newValue, change.oldValue != count {
          self?.sendEvent(withName: EventName.unreadMessageCountChanged, body: ["count": count])
        }
      }
    }
  }

  override func stopObserving() {
    DispatchQueue.main.async {
      self.observation?.invalidate()
      self.observation = nil
    }
  }

  // MARK: - Misc

  // Avoid RN Module warning
  @objc override static func requiresMainQueueSetup() -> Bool { return true }

  private enum RNLogLevel: String {
    case verbose
    case debug
    case info
    case warn
    case error
    case crit
  }
}
