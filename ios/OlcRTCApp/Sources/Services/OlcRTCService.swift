//
//  OlcRTCService.swift
//  Services
//
//  Service for interacting with the OlcRTC Go framework.
//

import Foundation
import Combine

/// Main service class for OlcRTC client operations
public class OlcRTCService: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published public private(set) var isRunning = false
    @Published public private(set) var status: ConnectionStatus = .disconnected
    @Published public private(set) var logs: [String] = []
    @Published public private(set) var errorMessage: String?
    @Published public private(set) var currentConfig: OlcConfig?
    
    // MARK: - Private Properties
    
    private var logWriter: LogWriterImpl?
    private let defaultSocksPort: Int32 = 10808
    private let connectionTimeoutMs: Int32 = 10000
    
    // MARK: - Initialization
    
    public init() {
        setupLogging()
        initializeProviders()
    }
    
    deinit {
        stop()
    }
    
    // MARK: - Public Methods
    
    /// Initialize the OlcRTC providers (carriers, links, transports)
    public func initializeProviders() {
        MobileSetProviders()
        addLog("Providers initialized")
    }
    
    /// Start connection using olcrtc:// URI
    public func startFromURI(_ uri: String) throws {
        let result = URIParser.parse(uri)
        
        switch result {
        case .success(let config):
            try start(config: config)
        case .failure(let error):
            throw error
        }
    }
    
    /// Start connection with explicit configuration
    public func start(config: OlcConfig) throws {
        guard !isRunning else {
            throw NSError(domain: "OlcRTC", code: 1, userInfo: [NSLocalizedDescriptionKey: "Already running"])
        }
        
        currentConfig = config
        status = .connecting
        errorMessage = nil
        
        addLog("Starting connection to \(config.carrier)/\(config.transport)")
        addLog("Room ID: \(config.roomID)")
        addLog("Client ID: \(config.clientID)")
        
        do {
            try MobileStart(
                carrierName: config.carrier,
                roomID: config.roomID,
                clientID: config.clientID,
                keyHex: config.encryptionKey,
                socksPort: defaultSocksPort,
                socksUser: "",
                socksPass: ""
            )
            
            isRunning = true
            
            // Wait for connection in background
            Task {
                await waitForConnection()
            }
        } catch {
            status = .error
            errorMessage = error.localizedDescription
            isRunning = false
            addLog("Start failed: \(error.localizedDescription)")
            throw error
        }
    }
    
    /// Start connection with individual parameters
    public func start(
        carrier: String,
        transport: String = "vp8channel",
        roomID: String,
        clientID: String,
        keyHex: String,
        socksPort: Int32 = 10808
    ) throws {
        let config = OlcConfig(
            carrier: carrier,
            transport: transport,
            roomID: roomID,
            encryptionKey: keyHex,
            clientID: clientID
        )
        try start(config: config)
    }
    
    /// Stop the connection
    public func stop() {
        guard isRunning else { return }
        
        status = .stopping
        addLog("Stopping connection...")
        
        MobileStop()
        
        isRunning = false
        status = .disconnected
        currentConfig = nil
        errorMessage = nil
        
        addLog("Connection stopped")
    }
    
    /// Check connection quality without starting a full connection
    public func check(
        carrier: String,
        transport: String,
        roomID: String,
        clientID: String,
        keyHex: String,
        timeoutMs: Int32 = 8000
    ) -> Int64 {
        do {
            let elapsed = try MobileCheck(
                carrierName: carrier,
                transportName: transport,
                roomID: roomID,
                clientID: clientID,
                keyHex: keyHex,
                socksPort: defaultSocksPort,
                timeoutMillis: timeoutMs,
                vp8FPS: 60,
                vp8BatchSize: 8
            )
            addLog("Check completed in \(elapsed)ms")
            return elapsed
        } catch {
            addLog("Check failed: \(error.localizedDescription)")
            return -1
        }
    }
    
    /// Ping test through the tunnel
    public func ping(
        carrier: String,
        transport: String,
        roomID: String,
        clientID: String,
        keyHex: String,
        pingURL: String = "https://www.google.com/generate_204",
        timeoutMs: Int32 = 10000
    ) -> Int64 {
        do {
            let latency = try MobilePing(
                carrierName: carrier,
                transportName: transport,
                roomID: roomID,
                clientID: clientID,
                keyHex: keyHex,
                socksPort: defaultSocksPort,
                timeoutMillis: timeoutMs,
                pingURL: pingURL,
                vp8FPS: 60,
                vp8BatchSize: 8
            )
            addLog("Ping completed: \(latency)ms")
            return latency
        } catch {
            addLog("Ping failed: \(error.localizedDescription)")
            return -1
        }
    }
    
    /// Configure transport type
    public func setTransport(_ transport: String) {
        MobileSetTransport(transport)
        addLog("Transport set to: \(transport)")
    }
    
    /// Configure DNS server
    public func setDNS(_ dnsServer: String) {
        MobileSetDNS(dnsServer)
        addLog("DNS server set to: \(dnsServer)")
    }
    
    /// Enable/disable debug logging
    public func setDebug(_ enabled: Bool) {
        MobileSetDebug(enabled)
        addLog("Debug mode: \(enabled ? "enabled" : "disabled")")
    }
    
    /// Get library version
    public func getVersion() -> String {
        return MobileVersion()
    }
    
    // MARK: - Logging
    
    public func clearLogs() {
        DispatchQueue.main.async {
            self.logs.removeAll()
        }
    }
    
    private func addLog(_ message: String) {
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        let logEntry = "[\(timestamp)] \(message)"
        
        DispatchQueue.main.async {
            self.logs.append(logEntry)
            // Keep last 500 logs
            if self.logs.count > 500 {
                self.logs.removeFirst(self.logs.count - 500)
            }
        }
    }
    
    private func setupLogging() {
        logWriter = LogWriterImpl { [weak self] message in
            self?.addLog(message)
        }
        MobileSetLogWriter(logWriter)
    }
    
    // MARK: - Private Helpers
    
    private func waitForConnection() async {
        do {
            try MobileWaitReady(timeoutMillis: connectionTimeoutMs)
            await MainActor.run {
                self.status = .connected
                self.addLog("Connection established successfully")
            }
        } catch {
            await MainActor.run {
                self.status = .error
                self.errorMessage = error.localizedDescription
                self.isRunning = false
                self.addLog("Connection failed: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - LogWriter Implementation

/// Bridge class to implement Go's LogWriter interface
public class LogWriterImpl: NSObject, LogWriter {
    private let handler: (String) -> Void
    
    public init(handler: @escaping (String) -> Void) {
        self.handler = handler
    }
    
    public func writeLog(msg: String) {
        handler(msg)
    }
}
