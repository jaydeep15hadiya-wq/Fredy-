import Foundation
import Combine
import CoreLocation

class SystemMonitor: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var currentTime = "--:--:--"
    @Published var currentDay = "LOADING..."
    @Published var currentDate = "00-00-0000"
    @Published var ramUsage = "0.0 GB"
    @Published var freeRam = "0.0 GB"
    @Published var storageUsed = "0 GB"
    @Published var storageFree = "0 GB"
    @Published var storagePercent = "0%"
    @Published var locationName = "SEARCHING..."
    @Published var latitude = "0.00"
    @Published var longitude = "0.00"

    private var timer: AnyCancellable?
    private let locationManager = CLLocationManager()

    override init() {
        super.init()
        setupLocation()
        startHeartbeat()
    }

    func startHeartbeat() {
        timer = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.refreshData()
            }
    }

    private func refreshData() {
        let now = Date()
        let formatter = DateFormatter()
        
        // Time format
            formatter.dateFormat = "HH:mm:ss"
            currentTime = formatter.string(from: now)
            
            // Day format
            formatter.dateFormat = "EEEE"
            currentDay = formatter.string(from: now).uppercased()
            
            // DATE FORMAT (Updated to dd-mm-yyyy)
            formatter.dateFormat = "dd-MM-yyyy"
            currentDate = formatter.string(from: now)
        

        // Mock RAM for UI - Actual RAM requires complex Mach calls
        ramUsage = "12.4 GB"
        freeRam = "3.6 GB"

        if let attr = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
           let total = attr[.systemSize] as? Int64,
           let free = attr[.systemFreeSize] as? Int64 {
            storageUsed = "\( (total - free) / 1_000_000_000 ) GB"
            storageFree = "\( free / 1_000_000_000 ) GB"
            let pct = Double(total - free) / Double(total) * 100
            storagePercent = String(format: "%.0f%%", pct)
        }
    }

    func setupLocation() {
        locationManager.delegate = self
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let loc = locations.last {
            latitude = String(format: "%.2f", loc.coordinate.latitude)
            longitude = String(format: "%.2f", loc.coordinate.longitude)
            locationName = "LOCATED"
        }
    }
}
