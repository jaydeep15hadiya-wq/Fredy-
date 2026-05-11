import SwiftUI
import _SwiftData_SwiftUI
import Combine
import AVFoundation

// MARK: - Main View
struct FredyIntroView: View {
        @Environment(\.modelContext) private var modelContext
        
        // Fetching the new Data Models
        @Query(filter: #Predicate<LifeAdminTask> { $0.isCompleted == false }, sort: \LifeAdminTask.dueDate) var pendingTasks: [LifeAdminTask]
        @Query var redlineProjects: [ContentProject]
        @Query var finances: [FinanceLog]

    // Connects to your backend sensor files
    @StateObject private var systemMonitor = SystemMonitor()
    @StateObject private var sensors = FredySensorGrid()
    @StateObject var Fredy = FredyManager()
    
    @StateObject private var aiAssistant = AIAssistantManager()
    let neonCyan = Color(red: 0.0, green: 1.0, blue: 1.0)
    
    var body: some View {
        ZStack {
            // 1. THE BACKGROUND
            Color(red: 0.01, green: 0.02, blue: 0.04)
                .edgesIgnoringSafeArea(.all)
            
            RadialGradient(gradient: Gradient(colors: [neonCyan.opacity(0.15), .clear]),
                           center: .center, startRadius: 50, endRadius: 600)
            .edgesIgnoringSafeArea(.all)
            
            HUDGridView()
                .opacity(0.15)
                .edgesIgnoringSafeArea(.all)
            
            // 2. THE FOREGROUND
            VStack {
                // Your existing horizontal layout for the HUD
                HStack(spacing: 40) {
                    
                    // Left Data Modules (1-5)
                    VStack(alignment: .leading, spacing: 12) {
                        DataModuleView(id: 1, title: "NETWORK STATUS", content: sensors.networkType, type: .status)
                        DataModuleView(id: 2, title: "BLUETOOTH", content: sensors.bluetoothState, type: .status)
                        DataModuleView(
                            id: 3,
                            title: "CORE PROCESSOR",
                            content: String(format: "LOAD: %.1f%%", sensors.cpuUsage),
                            type: .barChart,
                            rawValue: sensors.cpuUsage
                        )
                        DataModuleView(
                            id: 4,
                            title: "POWER CELL",
                            content: "\(Int(sensors.batteryLevel))%",
                            type: .status,
                            rawValue: sensors.batteryLevel
                        )
                    }
                    .frame(width: 160)
                    
                    // Center UI Element
                    HUDCenterCore()
                        .frame(width: 280, height: 280)
                    
                    // Right Data Modules (6-10)
                    VStack(alignment: .trailing, spacing: 12) {
                        DataModuleView(id: 5, title: "ENVIRONMENT", content: sensors.temperature, type: .status)
                        
                        // NEW: Content Pipeline Status
                        let activeProjects = redlineProjects.filter { $0.status != "Published" }.count
                        DataModuleView(id: 6, title: "REDLINE PIPELINE",
                                       content: "ACTIVE RENDERS: \(activeProjects)\nALL SYSTEMS NOMINAL",
                                       type: .list)
                        
                        // NEW: Life Admin Directives
                        let topTask = pendingTasks.first?.title ?? "NO PENDING TASIVES"
                        DataModuleView(id: 7, title: "DIRECTIVES",
                                       content: "PRIORITY ALPHA:\n\(topTask)",
                                       type: .status)
                        
                        // NEW: Finance Tracker
                        let spent = finances.reduce(0) { $0 + $1.amount }
                        DataModuleView(id: 8, title: "RESOURCE ALLOCATION",
                                       content: "LOGGED: \(spent) INR\nSTATUS: STABLE",
                                       type: .status)
                    }
                    .frame(width: 160)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                
                Spacer() // This pushes the new voice UI down to the bottom
                
                VStack(spacing: 5) {
                    // Inject the aiAssistant into the Wave View
                    WaveGraphicView(aiAssistant: aiAssistant)
                }
            }
        }
        .onAppear {
            // Unlocks the iOS battery sensor so Fredy can read it
            UIDevice.current.isBatteryMonitoringEnabled = true
            
            // Feed initial database context to the AI's memory
            aiAssistant.currentSystemContext = buildSystemContext()
            
            // THE EXECUTION ENGINE: Listen for commands from the AI and save to database
            aiAssistant.onCommandParsed = { action, params in
                if action == "log_finance" && params.count >= 2 {
                    let amount = Double(params[0].replacingOccurrences(of: ",", with: "")) ?? 0.0
                    let merchant = params[1]
                    let newLog = FinanceLog(amount: amount, merchant: merchant, category: "Auto-Logged")
                    modelContext.insert(newLog)
                }
                else if action == "add_task" && params.count >= 2 {
                    let title = params[0]
                    let category = params[1]
                    // Defaults to due in 24 hours
                    let newTask = LifeAdminTask(title: title, dueDate: Date().addingTimeInterval(86400), category: category)
                    modelContext.insert(newTask)
                }
                else if action == "add_project" && params.count >= 2 {
                    let title = params[0]
                    let status = params[1]
                    // Defaults to target date 7 days from now
                    let newProject = ContentProject(title: title, status: status, targetDate: Date().addingTimeInterval(604800))
                    modelContext.insert(newProject)
                }
                
                // Immediately update the AI's memory so it knows about the new data!
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    aiAssistant.currentSystemContext = buildSystemContext()
                }
            }
        }
    }
    // Helper logic to generate a hacker-style real-time calendar string
    func getCalendarData() -> String {
        let date = Date()
        let cal = Calendar.current
        let year = cal.component(.year, from: date)
        let month = cal.component(.month, from: date)
        let dayOfYear = cal.ordinality(of: .day, in: .year, for: date) ?? 0
        
        return String(format: "YR: %04d | MO: %02d\nDAY OF YR: %03d", year, month, dayOfYear)
    }
    // Compiles database into a string for Gemini
        func buildSystemContext() -> String {
            let taskCount = pendingTasks.count
            let activeVideos = redlineProjects.filter { $0.status != "Published" }.count
            
            // Calculate total spent
            let totalSpent = finances.reduce(0) { $0 + $1.amount }
            
            return "The user has \(taskCount) pending university tasks. Redline Visuals has \(activeVideos) active projects in the pipeline. Total expenses logged: \(totalSpent) INR."
        }
    
    // MARK: - Central core HUD element
    struct HUDCenterCore: View {
        let neonCyan = Color(red: 0.0, green: 1.0, blue: 1.0)
        let deepBg = Color(red: 0.0, green: 0.05, blue: 0.1)
        
        @StateObject private var systemMonitor = SystemMonitor()
        @State private var rotationDegree = 0.0
        @State private var innerRotation = 0.0
        
        var body: some View {
            ZStack {
                
                Circle()
                    .stroke(neonCyan.opacity(0.1), lineWidth: 1)
                
                Circle()
                    .fill(RadialGradient(gradient: Gradient(colors: [neonCyan.opacity(0.15), Color.clear]), center: .center, startRadius: 40, endRadius: 130))
                
                Circle()
                    .stroke(neonCyan, lineWidth: 0.5)
                    .scaleEffect(0.9)
                
                Group {
                    Circle()
                        .stroke(neonCyan, style: StrokeStyle(lineWidth: 1, dash: [10, 5]))
                        .scaleEffect(0.75)
                        .rotationEffect(.degrees(innerRotation))
                    
                    ForEach(0..<60, id: \.self) { tick in
                        Rectangle()
                            .fill(neonCyan)
                            .frame(width: (tick % 5 == 0) ? 2 : 1, height: (tick % 5 == 0) ? 10 : 5)
                            .offset(y: -130)
                            .rotationEffect(.degrees(Double(tick) * 6))
                            .opacity((tick % 5 == 0) ? 0.6 : 0.3)
                    }
                    .rotationEffect(.degrees(rotationDegree))
                }
                
                Group {
                    Circle()
                        .stroke(neonCyan.opacity(0.8), lineWidth: 10)
                        .scaleEffect(0.65)
                        .glow(color: neonCyan, radius: 10)
                    
                    SegmentedCircleView()
                        .rotationEffect(.degrees(innerRotation * 1.5))
                    
                    Circle()
                        .stroke(neonCyan, lineWidth: 2)
                        .scaleEffect(0.42)
                    
                    Circle()
                        .fill(deepBg)
                        .scaleEffect(0.40)
                    
                    Text("FREDY")
                        .font(.system(size: 35, weight: .bold, design: .monospaced))
                        .foregroundColor(neonCyan)
                        .glow(color: neonCyan, radius: 4)
                }
            }
            .onAppear {
                withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
                    rotationDegree = 360
                }
                withAnimation(.linear(duration: 15).repeatForever(autoreverses: false)) {
                    innerRotation = -360
                }
            }
        }
    }
    
}
    // MARK: - Segmented Circle
    struct SegmentedCircleView: View {
        let segments = 6
        let strokeWidth: CGFloat = 8
        let neonCyan = Color(red: 0.0, green: 1.0, blue: 1.0)
        
        var body: some View {
            ZStack {
                ForEach(0..<segments, id: \.self) { i in
                    let fraction = 1.0 / Double(segments)
                    let start = fraction * Double(i) + 0.02
                    let end = fraction * Double(i + 1) - 0.02
                    
                    Group {
                        Circle()
                            .trim(from: start, to: end)
                            .stroke(neonCyan, lineWidth: 2)
                            .frame(width: 150, height: 150)
                        
                        Circle()
                            .trim(from: start + 0.005, to: end - 0.005)
                            .stroke(neonCyan.opacity(0.4), lineWidth: strokeWidth)
                            .frame(width: 134, height: 134)
                    }
                }
            }
            .rotationEffect(.degrees(-90))
        }
    }
    
    // MARK: - Data Modules
    enum ModuleType {
        case status, barChart, lineChart, list, folder, sphere
    }
    
    struct DataModuleView: View {
        let id: Int
        let title: String
        let content: String
        let type: ModuleType
        var rawValue: Double = 0
        let neonCyan = Color(red: 0.0, green: 1.0, blue: 1.0)
        
        var body: some View {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(String(format: "%02d", id))
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundColor(.black)
                        .padding(.horizontal, 4)
                        .background(neonCyan)
                        .cornerRadius(2)
                    
                    Text(title)
                        .font(.system(size: 11, weight: .regular, design: .monospaced))
                        .foregroundColor(neonCyan.opacity(0.9))
                    Spacer()
                }
                
                HStack(alignment: .top, spacing: 6) {
                    Text(content)
                        .font(.system(size: 10, weight: .light, design: .monospaced))
                        .foregroundColor(neonCyan.opacity(0.7))
                    Spacer()
                    
                    // --- GRAPHICS ENGINE ---
                    Group {
                        if id == 1 {
                            Image(systemName: "antenna.radiowaves.left.and.right")
                                .symbolEffect(.variableColor, isActive: !content.lowercased().contains("offline"))
                        }
                        else if id == 2 {
                            Image(systemName: "wave.3.right")
                                .symbolEffect(.pulse, isActive: content.lowercased().contains("on"))
                        }
                        else if id == 3 { MiniBarChart(value: rawValue) } // Now 100% Real
                        else if id == 4 {
                            // Real-time dynamic battery icon
                            Image(systemName: getBatteryIcon(for: rawValue))
                                .foregroundColor(rawValue <= 20 ? .red : neonCyan)
                                .symbolEffect(.pulse, isActive: rawValue <= 10)
                        }
                        else if id == 5 { Image(systemName: "cloud.sun.fill") }
                        else if id == 7 { Image(systemName: "calendar.circle") }
                        else {
                            switch type {
                            case .barChart: MiniBarChart(value: rawValue)
                            case .lineChart: MiniLineChart()
                            default: MiniStatusIcon()
                            }
                        }
                    }
                    .font(.system(size: 18))
                    .foregroundColor(neonCyan)
                    .frame(width: 40, height: 30) // <-- The typo was here!
                }
            }
            .padding(6)
            .background(Color.black.opacity(0.4))
            .overlay(Rectangle().stroke(neonCyan.opacity(0.3), lineWidth: 0.5))
        }
        
        // Helper logic to pick the correct battery SF Symbol
        func getBatteryIcon(for level: Double) -> String {
            if level <= 10 { return "battery.0" }
            else if level <= 35 { return "battery.25" }
            else if level <= 65 { return "battery.50" }
            else if level <= 90 { return "battery.75" }
            else { return "battery.100" }
        }
    }
    // MARK: - Mini Visual Components
    struct MiniStatusIcon: View {
        let neonCyan = Color(red: 0.0, green: 1.0, blue: 1.0)
        @State private var isBlinking = false
        let timer = Timer.publish(every: 0.6, on: .main, in: .common).autoconnect()
        
        var body: some View {
            ZStack {
                Circle()
                    .stroke(neonCyan, lineWidth: 1)
                    .frame(width: 20, height: 20)
                Circle()
                    .fill(neonCyan)
                    .frame(width: 6, height: 6)
                    .opacity(isBlinking ? 0.2 : 1.0)
            }
            .onReceive(timer) { _ in
                withAnimation(.easeInOut(duration: 0.3)) {
                    isBlinking.toggle()
                }
            }
        }
    }
    
    struct MiniGlowSphere: View {
        let neonCyan = Color(red: 0.0, green: 1.0, blue: 1.0)
        @State private var scale: CGFloat = 0.7
        @State private var opacity: Double = 0.5
        
        var body: some View {
            ZStack {
                Circle()
                    .stroke(neonCyan.opacity(0.5), lineWidth: 0.5)
                    .frame(width: 20, height: 20)
                Circle()
                    .fill(RadialGradient(gradient: Gradient(colors: [neonCyan, Color.clear]), center: .center, startRadius: 1, endRadius: 8))
                    .frame(width: 16, height: 16)
                    .scaleEffect(scale)
                    .opacity(opacity)
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                    scale = 1.1
                    opacity = 1.0
                }
            }
        }
    }
    
    struct MiniBarChart: View {
        let value: Double // Represents 0 to 100 percentage
        let neonCyan = Color(red: 0.0, green: 1.0, blue: 1.0)
        
        var body: some View {
            HStack(alignment: .bottom, spacing: 2) {
                // Divides the 100% CPU value smoothly across 5 bars
                ForEach(0..<5, id: \.self) { i in
                    let barMax = 20.0 // Each bar represents 20% of CPU
                    let currentBarThreshold = Double(i) * barMax
                    
                    // Calculate how tall this specific bar should be based on real CPU
                    let barHeight = value > currentBarThreshold ?
                    min(15.0, ((value - currentBarThreshold) / barMax) * 15.0) : 3.0
                    
                    Rectangle()
                        .fill(neonCyan)
                        .frame(width: 3, height: max(3.0, CGFloat(barHeight)))
                }
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: value)
        }
    }
    
    struct MiniLineChart: View {
        let neonCyan = Color(red: 0.0, green: 1.0, blue: 1.0)
        @State private var points: [CGFloat] = [15, 5, 20, 10, 18]
        let timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()
        
        var body: some View {
            Path { path in
                path.move(to: CGPoint(x: 0, y: points[0]))
                path.addLine(to: CGPoint(x: 10, y: points[1]))
                path.addLine(to: CGPoint(x: 20, y: points[2]))
                path.addLine(to: CGPoint(x: 30, y: points[3]))
                path.addLine(to: CGPoint(x: 40, y: points[4]))
            }
            .stroke(neonCyan, lineWidth: 1)
            .onReceive(timer) { _ in
                withAnimation(.easeInOut(duration: 0.5)) {
                    points = (0..<5).map { _ in CGFloat.random(in: 2...22) }
                }
            }
        }
    }
    
    struct MiniDiagnosticList: View {
        let neonCyan = Color(red: 0.0, green: 1.0, blue: 1.0)
        var body: some View {
            VStack(alignment: .leading, spacing: 3) {
                ForEach(0..<3, id: \.self) { i in
                    HStack(spacing: 3) {
                        Circle()
                            .fill(neonCyan)
                            .frame(width: 4, height: 4)
                        Rectangle()
                            .fill(neonCyan.opacity(0.5))
                            .frame(width: 25, height: 2)
                    }
                }
            }
        }
    }
    
    struct HUDGridView: View {
        let neonCyan = Color(red: 0.0, green: 1.0, blue: 1.0)
        var body: some View {
            GeometryReader { geometry in
                Path { path in
                    let step: CGFloat = 30
                    for x in stride(from: 0, to: geometry.size.width, by: step) {
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: geometry.size.height))
                    }
                    for y in stride(from: 0, to: geometry.size.height, by: step) {
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: geometry.size.width, y: y))
                    }
                }
                .stroke(neonCyan, lineWidth: 0.3)
            }
        }
    }
    
    extension View {
        func glow(color: Color = .red, radius: CGFloat = 20) -> some View {
            self
                .shadow(color: color, radius: radius / 3)
                .shadow(color: color, radius: radius / 3)
                .shadow(color: color, radius: radius / 3)
        }
    }
    
    // MARK: - Animated Wave View
    struct WaveGraphicView: View {
        // Replace the old mic manager with the new integrated AI manager
        @ObservedObject var aiAssistant: AIAssistantManager
        let neonCyan = Color(red: 0.0, green: 1.0, blue: 1.0)
        
        var body: some View {
            TimelineView(.animation) { timeline in
                let now = timeline.date.timeIntervalSinceReferenceDate
                let phaseOffset = CGFloat(now.truncatingRemainder(dividingBy: 2 * .pi) * 3)
                
                // Pull the level directly from the AI manager
                let level = aiAssistant.audioLevel
                
                ZStack {
                    
                    // Layer 1
                    WaveShape(amplitude: 0.1 + (level * 0.6), frequency: 1.5, phase: phaseOffset)
                        .fill(Color(red: 0.1, green: 0.5, blue: 1.0).opacity(0.7))
                        .blendMode(.screen)
                    
                    // Layer 2
                    WaveShape(amplitude: 0.15 + (level * 0.8), frequency: 1.2, phase: phaseOffset + 1.5)
                        .fill(Color(red: 0.2, green: 0.3, blue: 1.0).opacity(0.8))
                        .blendMode(.screen)
                    
                    // Layer 3
                    WaveShape(amplitude: 0.05 + (level * 0.55), frequency: 2.2, phase: phaseOffset + 2.5)
                        .fill(Color(red: 0.9, green: 0.1, blue: 0.4).opacity(0.8))
                        .blendMode(.screen)
                    
                    // Layer 4
                    WaveShape(amplitude: 0.1 + (level * 0.45), frequency: 1.8, phase: phaseOffset + 3.8)
                        .fill(Color(red: 0.2, green: 0.8, blue: 0.6).opacity(0.7))
                        .blendMode(.screen)
                    
                    // Layer 5 (Core)
                    WaveShape(amplitude: 0.05 + (level * 0.35), frequency: 1.0, phase: phaseOffset + 0.5)
                        .fill(Color.white.opacity(0.9))
                        .blendMode(.screen)
                }
                .frame(width: 650, height: 80)
            }
        }
    }
    
    // MARK: - Wave Shape
    struct WaveShape: Shape {
        var amplitude: CGFloat; var frequency: CGFloat; var phase: CGFloat
        var animatableData: AnimatablePair<CGFloat, CGFloat> {
            get { AnimatablePair(amplitude, phase) }
            set { amplitude = newValue.first; phase = newValue.second }
        }
        func path(in rect: CGRect) -> Path {
            var path = Path()
            let width = rect.width; let height = rect.height; let midY = height / 2.0; let range: CGFloat = 6.0
            path.move(to: CGPoint(x: 0, y: midY))
            for x in stride(from: 0.0, through: width, by: 1.0) {
                let mappedX = (x / width) * range - (range / 2.0)
                let envelope = exp(-pow(mappedX, 2))
                let y = amplitude * envelope * sin(frequency * mappedX * .pi + phase)
                path.addLine(to: CGPoint(x: x, y: midY - y * (height / 2)))
            }
            for x in stride(from: width, through: 0.0, by: -1.0) {
                let mappedX = (x / width) * range - (range / 2.0)
                let envelope = exp(-pow(mappedX, 2))
                let y = amplitude * envelope * sin(frequency * mappedX * .pi + phase)
                path.addLine(to: CGPoint(x: x, y: midY + y * (height / 2)))
            }
            path.closeSubpath()
            return path // Added 'return' to fix the compiler error here
        }
    }
    
    // MARK: - Audio Manager
    // MARK: - Preview
    struct SciFiHUDView_Previews: PreviewProvider {
        static var previews: some View {
            FredyIntroView()
                .previewInterfaceOrientation(.landscapeRight)
        }
    }
