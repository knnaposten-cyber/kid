import SwiftUI
import WebKit
import MultipeerConnectivity

// Gives the web game its "room" by relaying messages between nearby devices.
let shim = """
window.claude = { use: async function (what) {
  if (what !== 'room') return null;
  return { join: async function (room) {
    const mine = {}, others = {};
    let listener = null;
    const peers = () => {
      const now = Date.now();
      return [{ sameTab: true, presence: mine }].concat(
        Object.values(others).filter(o => now - o.at < 3000)
          .map(o => ({ sameTab: false, presence: o.p })));
    };
    const send = () => window.webkit.messageHandlers.lan.postMessage(JSON.stringify({ room: room, p: mine }));
    window.lanReceive = (id, text) => {
      try {
        const m = JSON.parse(text);
        if (m.room === room) others[id] = { p: m.p, at: Date.now() };
      } catch (e) {}
    };
    const timer = setInterval(() => { send(); if (listener) listener({ peers: peers() }); }, 300);
    return {
      peers: peers,
      presence: patch => { Object.assign(mine, patch); send(); },
      onPeers: fn => { listener = fn; },
      leave: async () => { clearInterval(timer); window.lanReceive = null; }
    };
  } };
} };
"""

final class LAN: NSObject, ObservableObject, WKScriptMessageHandler,
                 MCSessionDelegate, MCNearbyServiceAdvertiserDelegate, MCNearbyServiceBrowserDelegate {
    private let me = MCPeerID(displayName: "P\(Int.random(in: 100000...999999))")
    private lazy var session = MCSession(peer: me, securityIdentity: nil, encryptionPreference: .required)
    private lazy var advertiser = MCNearbyServiceAdvertiser(peer: me, discoveryInfo: nil, serviceType: "dadvsipad")
    private lazy var browser = MCNearbyServiceBrowser(peer: me, serviceType: "dadvsipad")
    weak var web: WKWebView?

    func start() {
        session.delegate = self
        advertiser.delegate = self
        browser.delegate = self
        advertiser.startAdvertisingPeer()
        browser.startBrowsingForPeers()
    }

    // Game -> other devices
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let text = message.body as? String, !session.connectedPeers.isEmpty else { return }
        try? session.send(Data(text.utf8), toPeers: session.connectedPeers, with: .reliable)
    }

    // Other devices -> game
    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        guard let text = String(data: data, encoding: .utf8),
              let args = try? JSONEncoder().encode([peerID.displayName, text]),
              let json = String(data: args, encoding: .utf8) else { return }
        DispatchQueue.main.async {
            self.web?.evaluateJavaScript("window.lanReceive && window.lanReceive.apply(null, \(json))")
        }
    }

    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) {
        // Only one side invites, so the two don't collide
        if me.displayName < peerID.displayName {
            browser.invitePeer(peerID, to: session, withContext: nil, timeout: 15)
        }
    }

    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID,
                    withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        invitationHandler(true, session)
    }

    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {}
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {}
    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

struct GameView: UIViewRepresentable {
    let lan: LAN

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.addUserScript(
            WKUserScript(source: shim, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        config.userContentController.add(lan, name: "lan")
        let web = WKWebView(frame: .zero, configuration: config)
        web.scrollView.isScrollEnabled = false
        lan.web = web
        lan.start()
        let address = "https://knnaposten-cyber.github.io/-Dad-versus-kid/"
        web.load(URLRequest(url: URL(string: address)!, cachePolicy: .reloadIgnoringLocalCacheData))
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct ContentView: View {
    @StateObject private var lan = LAN()

    var body: some View {
        GameView(lan: lan).ignoresSafeArea()
    }
}
