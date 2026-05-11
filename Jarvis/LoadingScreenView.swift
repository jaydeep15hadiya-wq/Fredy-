import SwiftUI

// MARK: - J.A.R.V.I.S. Complex Rotating Loading Screen (Horizontal View)
struct LoadingScreenView: View {
    @State private var isAnimating = false
    @State private var innerRotation: Double = 0
    @State private var segmentedRotation: Double = 0
    @State private var loadingProgress: CGFloat = 0.0

    // MARK: - Configuration Colors
    let jNeonCyan = Color(red: 0.0, green: 212.0 / 255.0, blue: 255.0 / 255.0)
    let jGoldAccent = Color(red: 255.0 / 255.0, green: 215.0 / 255.0, blue: 0.0 / 255.0)
    let deepSpaceBg = Color(red: 1.0 / 255.0, green: 10.0 / 255.0, blue: 20.0 / 255.0)

    // Layout configuration (based on landscape aspect)
    let coreSize: CGFloat = 300 // Main core diameter

    var body: some View {
        ZStack {
            // 1. Opaque background
            deepSpaceBg
                .ignoresSafeArea()

            // 2. The entire HUD assembly, forced to maintain its aspect ratio
            VStack(spacing: 25) {
                // --- Part A: The Rotating Core Assembly (Replica of Image) ---
                ZStack {
                    // Base blueprint grid (very faint)
                    Circle()
                        .strokeBorder(Color.white.opacity(0.04), lineWidth: 1)
                        .frame(width: coreSize * 1.1, height: coreSize * 1.1)

                    // STATIC Elements (The basic structure from the image)
                    StaticHUDBase(color: jNeonCyan, size: coreSize)

                    // DYNAMIC (ROTATING) Elements

                    // 1. Clockwise Complex Ring (Segmented & ticks)
                    SegmentedClockwiseRing(color: jNeonCyan, size: coreSize * 0.9)
                        .rotationEffect(.degrees(segmentedRotation))

                    // 2. Counter-Clockwise Inner Ring (Gold Accent & thin core)
                    ThinInnerCounterRing(baseColor: jNeonCyan, accentColor: jNeonCyan, size: coreSize * 0.0)
                        .rotationEffect(.degrees(innerRotation))

                    // 3. Central Text "J.A.R.V.I.S."
                    Text("FREDY")
                        .font(.system(size: coreSize * 0.09, weight: .bold, design: .monospaced))
                        .foregroundColor(jNeonCyan)
                        .tracking(3) // Kerning (space between letters)
                        .shadow(color: jNeonCyan, radius: 4)

                }
                .aspectRatio(1, contentMode: .fit) // Keep core circular

                // --- Part B: The Loading Bar Assembly (Bottom) ---
                VStack(spacing: 8) {
                    HStack {
                        Text("SYSTEM INITIALIZING...")
                            .font(.caption2.monospaced())
                            .foregroundColor(jNeonCyan.opacity(0.8))
                        Spacer()
                        Text("\(Int(loadingProgress * 100))%")
                            .font(.caption2.monospaced())
                            .foregroundColor(jNeonCyan)
                    }
                    .frame(width: coreSize * 1.1)

                    // The Actual Loading Bar
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            // Track
                            RoundedRectangle(cornerRadius: 2)
                                .fill(jNeonCyan.opacity(0.1))
                            // Progress
                            RoundedRectangle(cornerRadius: 2)
                                .fill(jNeonCyan)
                                .frame(width: geo.size.width * loadingProgress)
                                .glow(color: jNeonCyan, radius: 5)
                        }
                    }
                    .frame(width: coreSize * 1.1, height: 6)
                }
                .opacity(isAnimating ? 1.0 : 0.0) // Fade in bar

            }
            .aspectRatio(16/9, contentMode: .fit) // Maintain horizontal integrity
            .padding(40) // Allow peripheral text from image (mocked below)
            .overlay(
                ImagePeripheralMock(color: jNeonCyan)
            )

        }
        .onAppear {
            startComplexAnimations()
        }
    }

    private func startComplexAnimations() {
        if isAnimating { return }
        isAnimating = true

        // 1. Faster CLOCKWISE Rotation (Segmented ring)
        withAnimation(Animation.linear(duration: 8).repeatForever(autoreverses: false)) {
            segmentedRotation = 360
        }

        // 2. Slower COUNTER-CLOCKWISE Rotation (Gold accented inner core)
        withAnimation(Animation.linear(duration: 20).repeatForever(autoreverses: false)) {
            innerRotation = -360
        }

        // 3. Loading Bar Progress Simulation (3.5 seconds)
        withAnimation(.easeInOut(duration: 3.5)) {
            loadingProgress = 1.0
        }
    }
}

// MARK: - Core HUDShape Components (Static Base)
struct StaticHUDBase: View {
    let color: Color
    let size: CGFloat
    var body: some View {
        ZStack {
            // Faint outermost tick marks
            TicRing(count: 80, size: size * 1.1).foregroundColor(color.opacity(0.1))
            // Thick segment ring base
            Circle().strokeBorder(color.opacity(0.15), lineWidth: 8).frame(width: size, height: size)
            // Center ring structure (where text sits)
            Circle().stroke(color.opacity(0.4), lineWidth: 2).frame(width: size * 0.45, height: size * 0.45)
            // Blueprint core structure
            BlueprintCore(color: color.opacity(0.2)).frame(width: size * 0.6, height: size * 0.6)
        }
    }
}

struct BlueprintCore: View {
    let color: Color
    var body: some View {
        ZStack {
            Rectangle().fill(color).frame(width: 1)
            Rectangle().fill(color).frame(height: 1)
            Circle().stroke(color, lineWidth: 1)
            Rectangle().stroke(color, lineWidth: 1).frame(width: 50, height: 50)
            Image(systemName: "dot.circle.and.hand.point.up.left.fill").font(.system(size: 10)).foregroundColor(color)
        }
    }
}

// MARK: - Rotating Ring (Clockwise)
struct SegmentedClockwiseRing: View {
    let color: Color
    let size: CGFloat
    var body: some View {
        ZStack {
            // Main thicker ticks
            TicRing(count: 36, size: size, thickness: 1.5, lengthPercent: 0.1).foregroundColor(color)
            // Blueprint overlay
            Circle().stroke(color, lineWidth: 1).frame(width: size * 1.02, height: size * 1.02)
        }
    }
}

// MARK: - Rotating Inner Ring (Counter-Clockwise, Gold Accent)
struct ThinInnerCounterRing: View {
    let baseColor: Color
    let accentColor: Color
    let size: CGFloat
    var body: some View {
        ZStack {
            // Main structure (replicates the segmented parts of the inner ring in the image)
            InnerSegmentedBlueprint(color: baseColor).frame(width: size, height: size)

            // The iconic GOLD ARC segment (bottom-left)
            ArcSegment(from: 140, to: 220).stroke(accentColor, style: StrokeStyle(lineWidth: 12, lineCap: .round)).frame(width: size * 0.95, height: size * 0.95).glow(color: accentColor, radius: 5)
        }
    }
}

struct InnerSegmentedBlueprint: View {
    let color: Color
    var body: some View {
        ZStack {
            Circle().stroke(color, lineWidth: 1)
            ForEach(0..<12) { i in
                Rectangle().fill(color).frame(width: 1, height: 10).offset(y: -70).rotationEffect(.degrees(Double(i) * 30))
            }
        }
    }
}

// MARK: - Generic Shapes and Mocks

struct TicRing: View {
    var count: Int
    var size: CGFloat
    var thickness: CGFloat = 1.0
    var lengthPercent: CGFloat = 0.05
    var body: some View {
        GeometryReader { geo in
            ForEach(0..<count, id: \.self) { i in
                Rectangle()
                    .frame(width: thickness, height: geo.size.height * lengthPercent)
                    .offset(y: -geo.size.height * 0.45)
                    .rotationEffect(.degrees(Double(i) * (360.0 / Double(count))))
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
        }
        .frame(width: size, height: size)
    }
}

struct ArcSegment: Shape {
    var from: Double
    var to: Double
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addArc(center: CGPoint(x: rect.midX, y: rect.midY), radius: rect.width / 2, startAngle: .degrees(from), endAngle: .degrees(to), clockwise: false)
        return path
    }
}

// Mock of top/bottom corner text from image
struct ImagePeripheralMock: View {
    let color: Color
    var body: some View {
        Group {
            Text("RESTRICTED ACCESS\nCLEARANCE LEVEL: J7")
                .font(.system(size: 8, design: .monospaced))
                .foregroundColor(color.opacity(0.3))
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            Text("H1-0 // S-MODE")
                .font(.system(size: 8, design: .monospaced))
                .foregroundColor(color.opacity(0.3))
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
    }
}

// MARK: - Preview
struct LoadingScreenView_Previews: PreviewProvider {
    static var previews: some View {
        LoadingScreenView()
            .previewInterfaceOrientation(.landscapeLeft) // Horizontal orientation preview
    }
}
