//
//  ContentView.swift
//  Views
//
//  Main user interface for OlcRTC iOS app.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var service = OlcRTCService()
    @State private var configText = ""
    @State private var showingLogs = false
    @State private var showingSettings = false
    @State private var showErrorAlert = false
    @State private var debugMode = false
    
    var body: some View {
        NavigationView {
            Form {
                // Connection Section
                Section(header: Text("Connection")) {
                    TextField("Paste olcrtc:// URI", text: $configText)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .keyboardType(.URL)
                    
                    HStack {
                        Button(action: connectFromURI) {
                            HStack {
                                Image(systemName: service.isRunning ? "stop.circle.fill" : "play.circle.fill")
                                    .font(.title2)
                                Text(service.isRunning ? "Disconnect" : "Connect")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(service.isRunning ? .red : .green)
                        .disabled(configText.isEmpty && !service.isRunning)
                    }
                    .padding(.vertical, 4)
                    
                    if !service.isRunning {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Example URI:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("olcrtc://telemost?vp8channel@room123#abcd...1234%client1$RU")
                                .font(.caption2)
                                .foregroundColor(.blue)
                                .lineLimit(1)
                        }
                    }
                }
                
                // Status Section
                Section(header: Text("Status")) {
                    HStack {
                        Text("Status:")
                        Spacer()
                        HStack {
                            Circle()
                                .fill(Color(service.status.color))
                                .frame(width: 12, height: 12)
                            Text(service.status.rawValue)
                                .foregroundColor(.primary)
                        }
                    }
                    
                    if let config = service.currentConfig {
                        HStack {
                            Text("Carrier:")
                            Spacer()
                            Text(config.carrier)
                                .foregroundColor(.secondary)
                        }
                        
                        HStack {
                            Text("Transport:")
                            Spacer()
                            Text(config.transport)
                                .foregroundColor(.secondary)
                        }
                        
                        HStack {
                            Text("Client ID:")
                            Spacer()
                            Text(config.clientID)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }
                    
                    if let error = service.errorMessage {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            Text(error)
                                .foregroundColor(.red)
                                .font(.caption)
                        }
                    }
                }
                
                // Actions Section
                Section {
                    Button(action: { showingLogs = true }) {
                        HStack {
                            Image(systemName: "list.bullet.rectangle")
                            Text("View Logs (\(service.logs.count))")
                        }
                    }
                    
                    Button(action: testConnection) {
                        HStack {
                            Image(systemName: "antenna.radiowaves.left.and.right")
                            Text("Quick Check")
                        }
                    }
                    .disabled(service.isRunning || configText.isEmpty)
                    
                    Toggle("Debug Mode", isOn: $debugMode)
                        .onChange(of: debugMode) { newValue in
                            service.setDebug(newValue)
                        }
                }
                
                // Info Section
                Section(header: Text("About")) {
                    HStack {
                        Text("Version:")
                        Spacer()
                        Text(service.getVersion())
                            .foregroundColor(.secondary)
                    }
                    
                    Link("Documentation", destination: URL(string: "https://github.com/openlibrecommunity/olcrtc")!)
                    Link("Telegram Support", destination: URL(string: "https://t.me/openlibrecommunity")!)
                }
            }
            .navigationTitle("OlcRTC")
            .alert("Error", isPresented: $showErrorAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(service.errorMessage ?? "Unknown error")
            }
            .sheet(isPresented: $showingLogs) {
                LogView(service: service)
            }
        }
    }
    
    private func connectFromURI() {
        do {
            if service.isRunning {
                service.stop()
            } else {
                try service.startFromURI(configText)
            }
        } catch {
            showErrorAlert = true
        }
    }
    
    private func testConnection() {
        guard let config = try? URIParser.parse(configText).get() else {
            showErrorAlert = true
            return
        }
        
        Task {
            let result = service.check(
                carrier: config.carrier,
                transport: config.transport,
                roomID: config.roomID,
                clientID: config.clientID,
                keyHex: config.encryptionKey
            )
            
            if result > 0 {
                await MainActor.run {
                    service.addLog("✓ Check passed: \(result)ms")
                }
            } else {
                await MainActor.run {
                    service.addLog("✗ Check failed")
                    showErrorAlert = true
                }
            }
        }
    }
}

// MARK: - Log View

struct LogView: View {
    @ObservedObject var service: OlcRTCService
    @Environment(\.dismiss) var dismiss
    @State private var autoScroll = true
    
    var body: some View {
        NavigationView {
            VStack {
                if service.logs.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)
                        Text("No logs yet")
                            .foregroundColor(.secondary)
                    }
                } else {
                    List {
                        ForEach(Array(service.logs.enumerated()), id: \.offset) { _, log in
                            Text(log)
                                .font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled)
                        }
                    }
                }
            }
            .navigationTitle("Logs")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Clear") {
                        service.clearLogs()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    ContentView()
}
