import Foundation

public enum TabDirection: String, Equatable, Codable {
    case left, right
}

public enum TouchPhase: String, Equatable, Codable {
    case touching, ended, cancelled
}

public struct TouchSample: Equatable {
    public var id: Int
    public var device: Int
    public var x: Double
    public var y: Double
    public var phase: TouchPhase
    public var timestamp: Double

    public init(id: Int, device: Int, x: Double, y: Double, phase: TouchPhase, timestamp: Double) {
        self.id = id
        self.device = device
        self.x = x
        self.y = y
        self.phase = phase
        self.timestamp = timestamp
    }
}
