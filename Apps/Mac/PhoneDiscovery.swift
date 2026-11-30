import Foundation
import Combine
import Network
import CoreBluetooth
import Darwin

struct NearbyPhone: Identifiable, Hashable {
    let id: String
    let name: String
}

final class PhoneDiscovery: NSObject, ObservableObject, CBCentralManagerDelegate {
    @Published var phones: [NearbyPhone] = []
    @Published var status = ""
    @Published var needsHelp = false
    @Published var localAddresses = ""
    private var searchTimeout: DispatchWorkItem?
    static func addresses() -> String {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0 else { return "Unavailable" }
        defer { freeifaddrs(list) }
        var item = list
        var result: [String] = []
        while let entry = item {
            defer { item = entry.pointee.ifa_next }
            let name = String(cString: entry.pointee.ifa_name)
            guard name.hasPrefix("en") || name.hasPrefix("bridge"),
                  entry.pointee.ifa_flags & UInt32(IFF_UP) != 0,
                  let address = entry.pointee.ifa_addr,
                  (address.pointee.sa_family == UInt8(AF_INET) || address.pointee.sa_family == UInt8(AF_INET6)) else { continue }
            var buffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(address, socklen_t(address.pointee.sa_len), &buffer, socklen_t(buffer.count), nil, 0, NI_NUMERICHOST) == 0 {
                result.append("\(String(cString: buffer)) (\(name))")
            }
        }
        return result.isEmpty ? "No active local network address" : result.joined(separator: " · ")
    }
    private var browser: NWBrowser?
    private var bluetooth: CBCentralManager?
    private var transport = LinkTransport.usb
    func search(_ transport: LinkTransport) {
        stop(); self.transport = transport; phones = []; needsHelp = false; localAddresses = Self.addresses()
        let timeout = DispatchWorkItem { [weak self] in
            guard let self, self.phones.isEmpty else { return }
            if self.status == "Searching for iPhones…" {
                self.status = "No iPhone found. Check the connection settings on both devices."
            }
            self.needsHelp = true
        }
        searchTimeout = timeout
        if transport != .usb { DispatchQueue.main.asyncAfter(deadline: .now() + 15, execute: timeout) }
        status = "Searching for iPhones…"
        if transport == .wifi {
            let browser = NWBrowser(for: .bonjour(type: WirelessSettings.bonjourService, domain: "local."), using: .tcp)
            self.browser = browser
            browser.stateUpdateHandler = { [weak self, weak browser] state in
                guard let self, self.browser === browser else { return }
                switch state {
                case .waiting(let error), .failed(let error): self.status = "Discovery: \(error.localizedDescription). Allow Local Network access on both devices."
                default: break
                }
            }
            browser.browseResultsChangedHandler = { [weak self, weak browser] results, _ in
                guard let self, self.browser === browser else { return }
                self.phones = results.compactMap { result in
                    if case .service(let name, _, _, _) = result.endpoint { return NearbyPhone(id: "bonjour:" + name, name: name) }
                    return nil
                }.sorted { $0.name < $1.name }
                self.status = self.phones.isEmpty ? "No phones found. Select Wi-Fi on the iPhone and allow Local Network access." : "Select your phone, then enter its six-digit code."
            }
            browser.start(queue: .main)
        } else if transport == .bluetooth {
            bluetooth = CBCentralManager(delegate: self, queue: .main)
        } else { status = "" }
    }
    func stop() {
        searchTimeout?.cancel(); searchTimeout = nil
        status = "Select Search again to find nearby iPhones."
        browser?.cancel(); browser = nil
        bluetooth?.stopScan(); bluetooth?.delegate = nil; bluetooth = nil
    }
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central === bluetooth, transport == .bluetooth else { return }
        if central.state == .poweredOn { central.scanForPeripherals(withServices: [CBUUID(string: WirelessSettings.service)], options: [CBCentralManagerScanOptionAllowDuplicatesKey: true]) }
        else if central.state == .unauthorized { status = "Allow Gamepad Air Bluetooth access in System Settings." }
        else if central.state == .poweredOff { status = "Turn Bluetooth on." }
        else if central.state == .unsupported { status = "Bluetooth Low Energy is unavailable on this Mac." }
        else if central.state == .resetting { status = "Bluetooth is restarting. Wait a moment, then search again." }
    }
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard central === bluetooth else { return }
        let id = "ble:" + peripheral.identifier.uuidString
        // CBPeripheral.name can remain cached after a phone changes its advertising name.
        let advertisedName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let existing = phones.first { $0.id == id }?.name
        let name = advertisedName ?? existing ?? "iPhone"
        let phone = NearbyPhone(id: id, name: name.range(of: "^PocketPad-[0-9A-Fa-f]{4}$", options: .regularExpression) != nil ? "iPhone" : name)
        if let index = phones.firstIndex(where: { $0.id == id }) {
            if phones[index] != phone { phones[index] = phone }
        } else { phones.append(phone) }
        phones.sort { $0.name < $1.name }
        status = "Select the phone name shown on your iPhone."
    }
    deinit { browser?.cancel(); bluetooth?.stopScan() }
}
