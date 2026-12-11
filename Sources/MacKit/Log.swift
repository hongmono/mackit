import Foundation
import os

let log = Logger(subsystem: "com.hongmono.mackit", category: "app")

enum LogLocation {
    static var directory: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/MacKit")
    }
    static var traces: URL { directory.appendingPathComponent("traces") }
}
