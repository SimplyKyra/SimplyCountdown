//
//  CountdownTagView.swift
//  SimplyCountdown
//
//  Her drawing: a small tilted luggage tag with a hole at the top left, holding the
//  name in handwriting, a big number, and a small uppercase unit. Shared by the app
//  and the widgets, so it's plain SwiftUI with no environment dependencies.
//

import SwiftUI

/// Rounded tag with a punched hole near the top-left corner.
nonisolated struct LuggageTagShape: Shape {
    var cornerRadius: CGFloat = 16
    var holeDiameter: CGFloat = 10
    var holeInset: CGFloat = 14

    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect, cornerRadius: cornerRadius, style: .continuous)
        let hole = CGRect(
            x: rect.minX + holeInset,
            y: rect.minY + holeInset,
            width: holeDiameter,
            height: holeDiameter
        )
        path.addEllipse(in: hole)
        return path
    }
}

struct CountdownTagView: View {
    let title: String
    let reading: CountdownReading
    var tilt: Angle = .degrees(-5)
    var numberStyle: Font.TextStyle = .largeTitle

    var body: some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.skHandwritten(.title3))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                // Clear of the hole (inset 14 + 10 wide, inside 22 of padding). Both
                // sides, so the name stays centred.
                .padding(.horizontal, 8)

            if let number = reading.numberText {
                Text(number)
                    .font(.skNumber(numberStyle))
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .contentTransition(.numericText())
            }

            Text(reading.unitText.uppercased())
                .font(reading.numberText == nil ? .skTitle(.title3) : .skUnit(.caption))
                .tracking(reading.numberText == nil ? 0 : 1.5)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
        }
        .foregroundStyle(Color.skIvory)
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
        .frame(minWidth: 120)
        .background {
            LuggageTagShape()
                .fill(Color.skMulberry, style: FillStyle(eoFill: true))
        }
        .rotationEffect(tilt)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: Text {
        if let number = reading.numberText {
            Text("\(title): \(number) \(reading.unitText)")
        } else {
            Text("\(title): \(reading.unitText)")
        }
    }
}

#Preview {
    VStack(spacing: 40) {
        CountdownTagView(title: "Ortho", reading: .count(3, .sleeps))
        CountdownTagView(title: "Beach trip", reading: .count(1, .days))
        CountdownTagView(title: "Ortho", reading: .today)
        CountdownTagView(title: "Ortho", reading: .done)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.skIvory)
}
