import UIKit

/// Retours haptiques centralisés — la sensation « physique » du verre.
enum Haptics {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private static let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let success = UINotificationFeedbackGenerator()
    private static let warningGen = UINotificationFeedbackGenerator()

    static func tap() { light.impactOccurred() }
    static func press() { medium.impactOccurred() }
    static func pop() { rigid.impactOccurred(intensity: 0.8) }
    static func success() { success.notificationOccurred(.success) }
    static func warning() { warningGen.notificationOccurred(.warning) }
}
