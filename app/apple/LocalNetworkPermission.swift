import Network
import dnssd

enum LocalNetworkPermission {
  static func check(_ completion: @escaping ([String: Bool]) -> Void) {
    let browser = NWBrowser(for: .bonjour(type: "_adb._tcp", domain: nil), using: .udp)
    var finished = false
    var denied = false
    func finish(_ allowed: Bool?) {
      guard !finished else { return }
      finished = true
      browser.stateUpdateHandler = nil
      browser.cancel()
      completion(allowed.map { ["allowed": $0] } ?? [:])
    }
    browser.stateUpdateHandler = { state in
      switch state {
      case .ready:
        finish(true)
      case .waiting(.dns(let code)) where code == kDNSServiceErr_PolicyDenied:
        // 首次弹出系统授权框时也可能立即收到拒绝，给用户留出选择时间。
        denied = true
      case .failed(.dns(let code)) where code == kDNSServiceErr_PolicyDenied:
        finish(false)
      case .failed:
        finish(nil)
      default:
        break
      }
    }
    browser.start(queue: .main)
    DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
      finish(denied ? false : nil)
    }
  }
}
