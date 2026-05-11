import SwiftUI

// Paste this at the top of ModuleGraphics.swift
struct CPUBarGraph: View {
    let load: Double
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.1))
                Capsule()
                    .fill(LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * CGFloat(load / 100))
                    .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.6), value: load)
            }
        }
        .frame(height: 6)
    }
}

struct NetworkVisual: View {
    @State private var pulse = false
    var body: some View {
        Image(systemName: "antenna.radiowaves.left.and.right")
            .font(.system(size: 14))
            .symbolEffect(.variableColor.iterative, options: .repeating)
            .foregroundColor(.cyan)
    }
}
