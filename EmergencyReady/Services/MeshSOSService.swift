import Foundation
import MultipeerConnectivity
import FirebaseFirestore
import Combine



class MeshSOSService: NSObject, ObservableObject {

    private let serviceType = "er-mesh-sos"

    private let myPeerID: MCPeerID
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?
    private var session: MCSession?

    @Published var isAdvertising = false
    @Published var isScanning = false
    @Published var detectedBeacons: [MeshSOSBeacon] = []
    @Published var myActiveBeacon: MeshSOSBeacon?
    @Published var connectedPeersCount: Int = 0


    private var db: Firestore { Firestore.firestore() }
    private var firestoreListener: ListenerRegistration?
    private var currentUserId: String?
    private var currentUserName: String?


    private let sharedBeaconsKey = "EmergencyReady_Shared_Mesh_Beacons_V2"

    override init() {
        self.myPeerID = MCPeerID(displayName: UIDevice.current.name)
        super.init()
    }


    func isMyBeacon(_ beacon: MeshSOSBeacon) -> Bool {
        if let uid = currentUserId, !uid.isEmpty, beacon.senderUserId == uid {
            return true
        }
        if let name = currentUserName, !name.isEmpty,
           beacon.senderName.trimmingCharacters(in: .whitespaces).lowercased() == name.trimmingCharacters(in: .whitespaces).lowercased() {
            return true
        }
        return false
    }


    func loadState(userId: String?, userName: String?) {
        self.currentUserId = userId
        self.currentUserName = userName

        let allActive = loadPersistedBeacons()


        if let own = allActive.first(where: { isMyBeacon($0) }) {
            self.myActiveBeacon = own
            self.isAdvertising = true
        } else {
            self.myActiveBeacon = nil
            self.isAdvertising = false
        }


        let others = allActive.filter { !isMyBeacon($0) }
        self.detectedBeacons = others.sorted(by: { $0.timestamp > $1.timestamp })
    }


    func startBroadcasting(senderName: String, status: String, note: String, userId: String?) {
        let cleanName = senderName.trimmingCharacters(in: .whitespaces).isEmpty ? "User" : senderName.trimmingCharacters(in: .whitespaces)
        self.currentUserId = userId
        self.currentUserName = cleanName

        let beacon = MeshSOSBeacon(
            id: UUID().uuidString,
            senderName: cleanName,
            senderUserId: userId ?? "",
            emergencyStatus: status,
            note: note,
            timestamp: Date()
        )
        self.myActiveBeacon = beacon
        self.isAdvertising = true


        var all = loadPersistedBeacons()

        all.removeAll { isMyBeacon($0) }
        all.append(beacon)
        savePersistedBeacons(all)


        if session == nil {
            session = MCSession(peer: myPeerID, securityIdentity: nil, encryptionPreference: .none)
            session?.delegate = self
        }

        let discoveryInfo: [String: String] = [
            "id": beacon.id,
            "name": String(beacon.senderName.prefix(30)),
            "uid": String(beacon.senderUserId.prefix(30)),
            "stat": String(beacon.emergencyStatus.prefix(30)),
            "time": String(beacon.timestamp.timeIntervalSince1970)
        ]

        advertiser?.stopAdvertisingPeer()
        advertiser = MCNearbyServiceAdvertiser(peer: myPeerID, discoveryInfo: discoveryInfo, serviceType: serviceType)
        advertiser?.delegate = self
        advertiser?.startAdvertisingPeer()

        broadcastBeaconPayload(beacon)


        publishBeaconToFirestore(beacon)
    }

    func stopBroadcasting() {
        guard let beacon = myActiveBeacon else { return }


        var all = loadPersistedBeacons()
        all.removeAll { $0.id == beacon.id || isMyBeacon($0) }
        savePersistedBeacons(all)


        removeBeaconFromFirestore(beacon.id)

        advertiser?.stopAdvertisingPeer()
        advertiser = nil
        isAdvertising = false
        myActiveBeacon = nil
    }


    func startScanning(currentUserId: String?, currentUserName: String?) {
        self.currentUserId = currentUserId
        self.currentUserName = currentUserName


        loadState(userId: currentUserId, userName: currentUserName)

        if session == nil {
            session = MCSession(peer: myPeerID, securityIdentity: nil, encryptionPreference: .none)
            session?.delegate = self
        }

        browser?.stopBrowsingForPeers()
        browser = MCNearbyServiceBrowser(peer: myPeerID, serviceType: serviceType)
        browser?.delegate = self
        browser?.startBrowsingForPeers()
        isScanning = true


        startFirestoreListener()
    }

    func stopScanning() {
        browser?.stopBrowsingForPeers()
        browser = nil
        isScanning = false
        stopFirestoreListener()
    }

    func clearDetections() {
        detectedBeacons.removeAll()
    }



    func reset() {
        advertiser?.stopAdvertisingPeer()
        advertiser = nil
        browser?.stopBrowsingForPeers()
        browser = nil
        isAdvertising = false
        isScanning = false
        myActiveBeacon = nil
        detectedBeacons.removeAll()
        session?.disconnect()
        session = nil
        connectedPeersCount = 0
        currentUserId = nil
        currentUserName = nil
        stopFirestoreListener()
    }


    private func loadPersistedBeacons() -> [MeshSOSBeacon] {
        guard let data = UserDefaults.standard.data(forKey: sharedBeaconsKey),
              let list = try? JSONDecoder().decode([MeshSOSBeacon].self, from: data) else {
            return []
        }
        return list
    }

    private func savePersistedBeacons(_ beacons: [MeshSOSBeacon]) {
        if let data = try? JSONEncoder().encode(beacons) {
            UserDefaults.standard.set(data, forKey: sharedBeaconsKey)
        }
    }

    private func broadcastBeaconPayload(_ beacon: MeshSOSBeacon) {
        guard let session = session, !session.connectedPeers.isEmpty else { return }
        do {
            let data = try JSONEncoder().encode(beacon)
            try session.send(data, toPeers: session.connectedPeers, with: .reliable)
        } catch {
            print("MeshSOSService: Failed to send beacon payload: \(error)")
        }
    }



    private func publishBeaconToFirestore(_ beacon: MeshSOSBeacon) {
        let data: [String: Any] = [
            "id": beacon.id,
            "senderName": beacon.senderName,
            "senderUserId": beacon.senderUserId,
            "emergencyStatus": beacon.emergencyStatus,
            "note": beacon.note,
            "timestamp": beacon.timestamp.timeIntervalSince1970
        ]
        db.collection("mesh_beacons").document(beacon.id).setData(data) { error in
            if let error = error {
                print("MeshSOSService: Firestore publish notice: \(error.localizedDescription)")
            }
        }
    }

    private func removeBeaconFromFirestore(_ beaconId: String) {
        db.collection("mesh_beacons").document(beaconId).delete { error in
            if let error = error {
                print("MeshSOSService: Firestore delete notice: \(error.localizedDescription)")
            }
        }
    }

    private func startFirestoreListener() {
        stopFirestoreListener()

        firestoreListener = db.collection("mesh_beacons")
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                if let error = error {
                    print("MeshSOSService: Firestore listen error: \(error.localizedDescription)")
                    return
                }
                guard let documents = snapshot?.documents else { return }

                DispatchQueue.main.async {
                    var cloudBeacons: [MeshSOSBeacon] = []
                    for doc in documents {
                        let d = doc.data()
                        guard let id = d["id"] as? String,
                              let name = d["senderName"] as? String,
                              let senderId = d["senderUserId"] as? String,
                              let status = d["emergencyStatus"] as? String else { continue }

                        let note = d["note"] as? String ?? ""
                        let time = d["timestamp"] as? Double ?? Date().timeIntervalSince1970

                        let beacon = MeshSOSBeacon(
                            id: id,
                            senderName: name,
                            senderUserId: senderId,
                            emergencyStatus: status,
                            note: note,
                            timestamp: Date(timeIntervalSince1970: time)
                        )
                        cloudBeacons.append(beacon)
                    }


                    var all = self.loadPersistedBeacons()
                    for cb in cloudBeacons {
                        if let idx = all.firstIndex(where: { $0.id == cb.id }) {
                            all[idx] = cb
                        } else {
                            all.append(cb)
                        }
                    }
                    self.savePersistedBeacons(all)


                    let others = all.filter { !self.isMyBeacon($0) }
                    self.detectedBeacons = others.sorted(by: { $0.timestamp > $1.timestamp })
                }
            }
    }

    private func stopFirestoreListener() {
        firestoreListener?.remove()
        firestoreListener = nil
    }
}


extension MeshSOSService: MCNearbyServiceAdvertiserDelegate {
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        invitationHandler(true, self.session)
    }

    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {
        print("MeshSOSService: Failed to start advertising: \(error.localizedDescription)")
        DispatchQueue.main.async {
            self.isAdvertising = false
        }
    }
}


extension MeshSOSService: MCNearbyServiceBrowserDelegate {
    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String : String]?) {
        DispatchQueue.main.async {
            if let info = info,
               let id = info["id"],
               let name = info["name"],
               let status = info["stat"] {
                let uid = info["uid"] ?? ""
                let time = Double(info["time"] ?? "") ?? Date().timeIntervalSince1970
                let beacon = MeshSOSBeacon(
                    id: id,
                    senderName: name,
                    senderUserId: uid,
                    emergencyStatus: status,
                    note: "",
                    timestamp: Date(timeIntervalSince1970: time)
                )

                if !self.isMyBeacon(beacon) {
                    if let index = self.detectedBeacons.firstIndex(where: { $0.id == beacon.id || $0.senderName == beacon.senderName }) {
                        self.detectedBeacons[index] = beacon
                    } else {
                        self.detectedBeacons.insert(beacon, at: 0)
                    }
                }
            }

            if let session = self.session {
                browser.invitePeer(peerID, to: session, withContext: nil, timeout: 10)
            }
        }
    }

    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {}

    func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        print("MeshSOSService: Failed to start browsing: \(error.localizedDescription)")
        DispatchQueue.main.async {
            self.isScanning = false
        }
    }
}


extension MeshSOSService: MCSessionDelegate {
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        DispatchQueue.main.async {
            self.connectedPeersCount = session.connectedPeers.count
            if state == .connected, let myBeacon = self.myActiveBeacon {
                self.broadcastBeaconPayload(myBeacon)
            }
        }
    }

    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        DispatchQueue.main.async {
            do {
                let beacon = try JSONDecoder().decode(MeshSOSBeacon.self, from: data)
                if !self.isMyBeacon(beacon) {
                    if let index = self.detectedBeacons.firstIndex(where: { $0.id == beacon.id || $0.senderName == beacon.senderName }) {
                        self.detectedBeacons[index] = beacon
                    } else {
                        self.detectedBeacons.insert(beacon, at: 0)
                    }
                }
            } catch {
                print("MeshSOSService: Could not decode beacon: \(error)")
            }
        }
    }

    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}
