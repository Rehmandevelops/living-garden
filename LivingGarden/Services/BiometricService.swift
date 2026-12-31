import Foundation
import LocalAuthentication

/// Face ID / Touch ID gate for opening the app.
///
/// Note for integration: the app target needs an
/// `NSFaceIDUsageDescription` entry in Info.plist or Face ID will fail
/// silently on device.
enum BiometricService {

    /// Human name for the biometry this device offers ("Face ID",
    /// "Touch ID", or a generic fallback).
    static var biometryName: String {
        let context = LAContext()
        var error: NSError?
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        switch context.biometryType {
        case .faceID:
            return "Face ID"
        case .touchID:
            return "Touch ID"
        case .opticID:
            return "Optic ID"
        default:
            return "biometrics"
        }
    }

    static func canUseBiometrics() -> Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    /// Prompt the user. Returns true only on a successful match.
    /// Falls back to the device passcode so nobody is locked out of
    /// their own records.
    static func authenticate(reason: String) async -> Bool {
        let context = LAContext()
        context.localizedFallbackTitle = "Use passcode"
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            return false
        }
        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, _ in
                continuation.resume(returning: success)
            }
        }
    }
}
