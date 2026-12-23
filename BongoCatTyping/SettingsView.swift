//
//  SettingsView.swift
//  BongoCatTyping
//

import SwiftUI

/// The cat's size, stored in UserDefaults as a multiple of the original size.
enum CatScale {
    static let key = "catScale"
    static let defaultValue = 1.0
    static let range = 0.5...2.0
    static let originalSize: CGFloat = 200

    /// Side length of the cat in points, limited to the allowed range.
    static func size(for scale: Double) -> CGFloat {
        originalSize * min(max(scale, range.lowerBound), range.upperBound)
    }
}

struct SettingsView: View {
    @AppStorage(CatScale.key) private var scale = CatScale.defaultValue

    var body: some View {
        Form {
            LabeledContent("Size") {
                HStack {
                    Slider(value: $scale, in: CatScale.range, step: 0.1) {
                        Text("Size")
                    } minimumValueLabel: {
                        Text("0.5x")
                    } maximumValueLabel: {
                        Text("2x")
                    }
                    .labelsHidden()
                    Text("\(scale, specifier: "%.1f")x")
                        .monospacedDigit()
                        .frame(width: 40, alignment: .trailing)
                }
            }
        }
        .padding(20)
        .frame(width: 400)
    }
}

#Preview {
    SettingsView()
}
