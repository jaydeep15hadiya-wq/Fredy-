import SwiftUI
import Network
import CoreBluetooth
import CoreLocation
import Combine
import MapKit
import Foundation
import UIKit
import CoreLocation
import MapKit
class FredySensorGrid: NSObject, ObservableObject, CBCentralManagerDelegate, CLLocationManagerDelegate {
    
    @Published var networkType: String = "INITIALIZING..."
    @Published var networkState: String = "SCANNING"
    @Published var bluetoothState: String = "OFFLINE"
    @Published var cpuUsage: Double = 0.0
    @Published var batteryLevel: Double = 0.0 // Must be Double for graphics
    @Published var batteryState: String = "UNKNOWN"
    @Published var currentLocation: String = "LOCATING..."
    @Published var temperature: String = "24°C"
    @Published var tempNumeric: Double = 24.0
    
    private let networkMonitor = NWPathMonitor()
    private var bluetoothManager: CBCentralManager!
    private let locationManager = CLLocationManager()
    private var timer: Timer?
    
    override init() {
        super.init()
        startNetworkMonitoring()
        bluetoothManager = CBCentralManager(delegate: self, queue: nil)
        
        locationManager.delegate = self
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
        
        UIDevice.current.isBatteryMonitoringEnabled = true
        
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateBattery()
            self?.updateCPUUsage()
        }
    }
    
    private func startNetworkMonitoring() {
        networkMonitor.pathUpdateHandler = { path in
            DispatchQueue.main.async {
                if path.usesInterfaceType(.wifi) { self.networkType = "WIFI" }
                else if path.usesInterfaceType(.cellular) { self.networkType = "CELLULAR" }
                else { self.networkType = "OFFLINE" }
                self.networkState = path.status == .satisfied ? "CONNECTED" : "DISCONNECTED"
            }
        }
        networkMonitor.start(queue: DispatchQueue(label: "Network"))
    }
    
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        DispatchQueue.main.async {
            self.bluetoothState = central.state == .poweredOn ? "ONLINE" : "OFFLINE"
        }
    }
    
    private func updateBattery() {
        let level = UIDevice.current.batteryLevel
        DispatchQueue.main.async {
            self.batteryLevel = level >= 0 ? Double(level * 100) : 0.0
            switch UIDevice.current.batteryState {
            case .charging: self.batteryState = "CHARGING"
            case .full: self.batteryState = "MAX"
            default: self.batteryState = "DISCHARGING"
            }
        }
    }
    
    private func updateCPUUsage() {
        var totalUsageOfCPU: Double = 0.0
        var threadsList: thread_act_array_t?
        var threadsCount = mach_msg_type_number_t(0)
        
        if task_threads(mach_task_self_, &threadsList, &threadsCount) == KERN_SUCCESS, let threadsList = threadsList {
            for i in 0..<Int(threadsCount) {
                var threadInfo = thread_basic_info()
                var threadInfoCount = mach_msg_type_number_t(THREAD_INFO_MAX)
                let res = withUnsafeMutablePointer(to: &threadInfo) {
                    $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                        thread_info(threadsList[i], thread_flavor_t(THREAD_BASIC_INFO), $0, &threadInfoCount)
                    }
                }
                if res == KERN_SUCCESS && (threadInfo.flags & TH_FLAGS_IDLE) == 0 {
                    totalUsageOfCPU += (Double(threadInfo.cpu_usage) / Double(TH_USAGE_SCALE) * 100.0)
                }
            }
            vm_deallocate(mach_task_self_, vm_address_t(UInt(bitPattern: threadsList)), vm_size_t(Int(threadsCount) * MemoryLayout<thread_t>.stride))
        }
        DispatchQueue.main.async { self.cpuUsage = min(totalUsageOfCPU, 100.0) }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        // Create a search request for the coordinate
        let searchRequest = MKLocalSearch.Request()
        searchRequest.naturalLanguageQuery = "\(location.coordinate.latitude), \(location.coordinate.longitude)"
        
        let search = MKLocalSearch(request: searchRequest)
        search.start { response, error in
            // Extract the city/locality from the map item
            if let city = response?.mapItems.first?.placemark.locality {
                DispatchQueue.main.async {
                    self.currentLocation = city.uppercased()
                }
            }
        }
    }
}
