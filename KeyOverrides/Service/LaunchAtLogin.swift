import ServiceManagement

enum LaunchAtLogin {
    static var status: SMAppService.Status { SMAppService.mainApp.status }

    static func set(_ enabled: Bool) throws {
        switch (enabled, status) {
        case (true, .enabled), (true, .requiresApproval): return
        case (true, _): try SMAppService.mainApp.register()
        case (false, .enabled), (false, .requiresApproval): try SMAppService.mainApp.unregister()
        case (false, _): return
        }
    }
}
