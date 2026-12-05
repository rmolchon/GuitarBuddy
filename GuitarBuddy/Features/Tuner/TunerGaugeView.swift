import SwiftUI

/// An analog-style tuner gauge: a needle sweeping across an arc between the detected
/// note's chromatic neighbors, with a colored band marking the in-tune zone.
struct TunerGaugeView: View {
    let noteLabel: String
    let previousNeighborLabel: String
    let nextNeighborLabel: String
    let cents: Double?

    private static let centsRange: ClosedRange<Double> = -50...50
    /// Needle travel (from vertical) at the edge of `centsRange`.
    static let sweepDegrees: Double = 65
    /// Cents offsets at which the needle/readout change colour; shared with `TunerView`.
    static let inTuneCents: Double = 5
    static let closeCents: Double = 20

    /// The coloured band is derived from the same cents-to-angle mapping as the needle, so a
    /// needle that turns green is always inside the green band (and likewise orange).
    static var greenBandHalfSweepDegrees: Double { needleAngleDegrees(forCents: inTuneCents) }
    static var orangeBandHalfSweepDegrees: Double { needleAngleDegrees(forCents: closeCents) }

    static func needleAngleDegrees(forCents cents: Double) -> Double {
        let clamped = min(max(cents, centsRange.lowerBound), centsRange.upperBound)
        return (clamped / centsRange.upperBound) * sweepDegrees
    }

    var body: some View {
        GeometryReader { geometry in
            let radius = min(geometry.size.width / 2, geometry.size.height - 24)
            let center = CGPoint(x: geometry.size.width / 2, y: radius)

            ZStack {
                guideArc(center: center, radius: radius)
                colorBand(center: center, radius: radius)
                neighborLabel(previousNeighborLabel, angle: -Self.sweepDegrees, center: center, radius: radius)
                neighborLabel(nextNeighborLabel, angle: Self.sweepDegrees, center: center, radius: radius)
                topLabel(center: center, radius: radius)
                needle(center: center, radius: radius)
                pivot(center: center)
            }
        }
        .frame(height: 160)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tuner")
        .accessibilityValue(Self.accessibilityDescription(noteLabel: noteLabel, cents: cents))
    }

    private func guideArc(center: CGPoint, radius: CGFloat) -> some View {
        arcPath(center: center, radius: radius, fromDegrees: -Self.sweepDegrees, toDegrees: Self.sweepDegrees)
            .stroke(Color.secondary.opacity(0.35), style: StrokeStyle(lineWidth: 2, lineCap: .round))
    }

    private func colorBand(center: CGPoint, radius: CGFloat) -> some View {
        let green = Self.greenBandHalfSweepDegrees
        let orange = Self.orangeBandHalfSweepDegrees
        let full = Self.sweepDegrees
        return ZStack {
            bandSegment(-full, -orange, .red, center: center, radius: radius)
            bandSegment(orange, full, .red, center: center, radius: radius)
            bandSegment(-orange, -green, .orange, center: center, radius: radius)
            bandSegment(green, orange, .orange, center: center, radius: radius)
            bandSegment(-green, green, .green, center: center, radius: radius)
        }
    }

    private func bandSegment(_ from: Double, _ to: Double, _ color: Color, center: CGPoint, radius: CGFloat) -> some View {
        arcPath(center: center, radius: radius, fromDegrees: from, toDegrees: to)
            .stroke(color, style: StrokeStyle(lineWidth: 6, lineCap: .butt))
    }

    private func arcPath(center: CGPoint, radius: CGFloat, fromDegrees: Double, toDegrees: Double) -> Path {
        Path { path in
            path.addArc(
                center: center,
                radius: radius,
                startAngle: gaugeAngle(fromDegrees),
                endAngle: gaugeAngle(toDegrees),
                clockwise: false
            )
        }
    }

    private func neighborLabel(_ label: String, angle: Double, center: CGPoint, radius: CGFloat) -> some View {
        Text(label)
            .font(.caption)
            .foregroundStyle(.secondary)
            .position(point(angleDegrees: angle, radius: radius + 16, center: center))
    }

    private func topLabel(center: CGPoint, radius: CGFloat) -> some View {
        Text(noteLabel)
            .font(.headline)
            .foregroundStyle(needleColor)
            .position(point(angleDegrees: 0, radius: radius - 28, center: center))
    }

    private func needle(center: CGPoint, radius: CGFloat) -> some View {
        Path { path in
            path.move(to: center)
            path.addLine(to: point(angleDegrees: needleAngleDegrees, radius: radius - 10, center: center))
        }
        .stroke(needleColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
        .animation(.easeOut(duration: 0.15), value: needleAngleDegrees)
    }

    private func pivot(center: CGPoint) -> some View {
        Circle()
            .fill(needleColor)
            .frame(width: 14, height: 14)
            .position(center)
    }

    private var needleAngleDegrees: Double {
        guard let cents else { return 0 }
        return Self.needleAngleDegrees(forCents: cents)
    }

    private var needleColor: Color {
        Self.tuningColor(forCents: cents)
    }

    static func isInTune(cents: Double?) -> Bool {
        guard let cents else { return false }
        return abs(cents) < inTuneCents
    }

    /// VoiceOver reading of the gauge, so the in-tune state isn't conveyed by colour alone.
    static func accessibilityDescription(noteLabel: String, cents: Double?) -> String {
        guard let cents else { return "No note detected" }
        if isInTune(cents: cents) { return "\(noteLabel), in tune" }
        let rounded = Int(abs(cents).rounded())
        return "\(noteLabel), \(rounded) cents \(cents > 0 ? "sharp" : "flat")"
    }

    /// Maps a cents offset to the same green/orange/red tiers the gauge uses, so the big
    /// readout label below the gauge can match the needle's color.
    static func tuningColor(forCents cents: Double?, greenThreshold: Double = inTuneCents, orangeThreshold: Double = closeCents) -> Color {
        guard let cents else { return .secondary }
        switch abs(cents) {
        case ..<greenThreshold: return .green
        case ..<orangeThreshold: return .orange
        default: return .red
        }
    }

    /// Converts an angle measured clockwise from the gauge's vertical (12 o'clock = 0°)
    /// into SwiftUI's `Path.addArc` angle, which is measured from the 3 o'clock position.
    private func gaugeAngle(_ degreesFromVertical: Double) -> Angle {
        .degrees(degreesFromVertical - 90)
    }

    private func point(angleDegrees: Double, radius: CGFloat, center: CGPoint) -> CGPoint {
        let radians = CGFloat(angleDegrees * .pi / 180)
        return CGPoint(x: center.x + radius * sin(radians), y: center.y - radius * cos(radians))
    }
}

#Preview {
    VStack(spacing: 32) {
        TunerGaugeView(noteLabel: "A2", previousNeighborLabel: "G#2", nextNeighborLabel: "A#2", cents: 2)
        TunerGaugeView(noteLabel: "A2", previousNeighborLabel: "G#2", nextNeighborLabel: "A#2", cents: -35)
        TunerGaugeView(noteLabel: "—", previousNeighborLabel: "", nextNeighborLabel: "", cents: nil)
    }
    .padding()
}
