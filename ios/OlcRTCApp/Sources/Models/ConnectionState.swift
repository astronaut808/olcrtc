//
//  ConnectionState.swift
//  Models
//
//  Represents the connection state of the OlcRTC tunnel.
//

import Foundation

/// Connection status enumeration
public enum ConnectionStatus: String, CaseIterable {
    case disconnected = "Disconnected"
    case connecting = "Connecting..."
    case connected = "Connected"
    case error = "Error"
    case stopping = "Stopping..."
    
    public var color: String {
        switch self {
        case .disconnected: return "red"
        case .connecting: return "orange"
        case .connected: return "green"
        case .error: return "red"
        case .stopping: return "gray"
        }
    }
}

/// Configuration model parsed from olcrtc:// URI
public struct OlcConfig: Equatable {
    public let carrier: String
    public let transport: String
    public let roomID: String
    public let encryptionKey: String
    public let clientID: String
    public let mimo: String?
    public let transportParams: [String: String]
    
    public init(
        carrier: String,
        transport: String,
        roomID: String,
        encryptionKey: String,
        clientID: String,
        mimo: String? = nil,
        transportParams: [String: String] = [:]
    ) {
        self.carrier = carrier
        self.transport = transport
        self.roomID = roomID
        self.encryptionKey = encryptionKey
        self.clientID = clientID
        self.mimo = mimo
        self.transportParams = transportParams
    }
}

/// Statistics for the current connection
public struct ConnectionStats {
    public let uptime: TimeInterval
    public let bytesSent: Int64
    public let bytesReceived: Int64
    public let latencyMs: Int64
    
    public init(
        uptime: TimeInterval = 0,
        bytesSent: Int64 = 0,
        bytesReceived: Int64 = 0,
        latencyMs: Int64 = 0
    ) {
        self.uptime = uptime
        self.bytesSent = bytesSent
        self.bytesReceived = bytesReceived
        self.latencyMs = latencyMs
    }
}
