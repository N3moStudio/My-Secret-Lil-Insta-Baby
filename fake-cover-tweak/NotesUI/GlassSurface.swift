import SwiftUI
import UIKit

// MARK: - Liquid Glass surface (one shared material, never stacked on itself)
// Translucent chrome: content scrolls underneath, a bright top edge catches
// light, and material weight encodes hierarchy. iOS 26 uses native Liquid
// Glass; iOS 17-25 uses .ultraThinMaterial with a specular stroke and a soft
// shadow. Reduced transparency swaps in an opaque fill.
struct GlassSurface: ViewModifier {
    var shape: AnyShape
    var strong: Bool = false

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        Group {
            if #available(iOS 26.0, *), !reduceTransparency {
                if strong {
                    content.glassEffect(.regular.interactive(), in: shape)
                } else {
                    content.glassEffect(.regular, in: shape)
                }
            } else {
                content
                    .background {
                        if reduceTransparency {
                            shape.fill(Color(uiColor: .secondarySystemBackground))
                        } else {
                            shape.fill(.ultraThinMaterial)
                        }
                    }
                    .overlay {
                        shape
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        .white.opacity(contrast == .increased ? 0.85 : 0.42),
                                        .white.opacity(contrast == .increased ? 0.35 : 0.04)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: contrast == .increased ? 1.5 : 1
                            )
                            .allowsHitTesting(false)
                    }
                    .shadow(color: .black.opacity(reduceTransparency ? 0 : 0.10), radius: 12, y: 4)
            }
        }
    }
}

extension View {
    func glassSurface(_ shape: AnyShape = AnyShape(RoundedRectangle(cornerRadius: 18, style: .continuous)),
                      strong: Bool = false) -> some View {
        modifier(GlassSurface(shape: shape, strong: strong))
    }
}

// MARK: - Motion tokens (Apple's shipped damping / response values)
enum GlassMotion {
    /// Critically damped default - graceful, non-distracting.
    static let standard = Animation.spring(duration: 0.35, bounce: 0)
    /// Momentum-driven gestures only (flick, drag release).
    static let momentum = Animation.spring(duration: 0.30, bounce: 0.2)
    /// iOS-like sheet curve.
    static let sheet = Animation.timingCurve(0.32, 0.72, 0, 1, duration: 0.42)
    /// Instant touch-down press feedback.
    static let press = Animation.easeOut(duration: 0.11)

    /// Apple's exponential-decay momentum projection from Designing Fluid Interfaces.
    static func project(_ velocity: CGFloat, deceleration: CGFloat = 0.998) -> CGFloat {
        (velocity / 1000) * deceleration / (1 - deceleration)
    }

    /// Progressive boundary resistance.
    static func rubberband(_ overshoot: CGFloat, dimension: CGFloat, constant: CGFloat = 0.55) -> CGFloat {
        (overshoot * dimension * constant) / (dimension + constant * abs(overshoot))
    }
}

// MARK: - Press feedback on touch-down (never on release)
struct GlassPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(GlassMotion.press, value: configuration.isPressed)
    }
}

// MARK: - Type scale (34 / 17 / 13 with size-specific tracking)
extension Font {
    static let notesLargeTitle = Font.system(size: 34, weight: .bold)
    static let notesBody = Font.system(size: 17)
    static let notesSmall = Font.system(size: 13)
    static let notesLabel = Font.system(size: 13, weight: .semibold)
}
