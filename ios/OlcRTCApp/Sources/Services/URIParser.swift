//
//  URIParser.swift
//  Services
//
//  Parses olcrtc:// URI format into configuration.
//

import Foundation

/// Parser for olcrtc:// URI format
/// Format: olcrtc://carrier?transport@roomID#key%clientID$mimo
public class URIParser {
    
    public enum ParseError: LocalizedError {
        case invalidScheme
        case invalidFormat
        case missingCarrier
        case missingTransport
        case missingRoomID
        case invalidKey
        case missingClientID
        
        public var errorDescription: String? {
            switch self {
            case .invalidScheme:
                return "Invalid URI scheme: expected olcrtc://"
            case .invalidFormat:
                return "Invalid URI format"
            case .missingCarrier:
                return "Missing carrier name"
            case .missingTransport:
                return "Missing transport name"
            case .missingRoomID:
                return "Missing room ID"
            case .invalidKey:
                return "Invalid encryption key (must be 64 hex characters)"
            case .missingClientID:
                return "Missing client ID"
            }
        }
    }
    
    /// Parse an olcrtc:// URI into OlcConfig
    public static func parse(_ uri: String) -> Result<OlcConfig, Error> {
        // Validate scheme
        guard uri.hasPrefix("olcrtc://") else {
            return .failure(ParseError.invalidScheme)
        }
        
        // Remove scheme
        let urlContent = String(uri.dropFirst(9))
        
        // Pattern: carrier?transport[<params>]@roomID#key%clientID$mimo
        // We'll parse this manually for better error handling
        
        // Split by @ to get carrier?transport and roomID#key%clientID$mimo
        let parts = urlContent.components(separatedBy: "@")
        guard parts.count >= 2 else {
            return .failure(ParseError.invalidFormat)
        }
        
        let carrierTransportPart = parts[0]
        let restPart = parts.dropFirst().joined(separator: "@")
        
        // Parse carrier and transport
        let carrierTransportParts = carrierTransportPart.components(separatedBy: "?")
        guard carrierTransportParts.count == 2 else {
            return .failure(ParseError.invalidFormat)
        }
        
        let carrier = carrierTransportParts[0].trimmingCharacters(in: .whitespaces)
        guard !carrier.isEmpty else {
            return .failure(ParseError.missingCarrier)
        }
        
        let transportWithParams = carrierTransportParts[1]
        
        // Extract transport name (before < if present)
        var transport: String
        var transportParams: [String: String] = [:]
        
        if let bracketStart = transportWithParams.firstIndex(of: "<"),
           let bracketEnd = transportWithParams.lastIndex(of: ">"),
           bracketStart < bracketEnd {
            transport = String(transportWithParams[..<bracketStart])
            let paramsString = String(transportWithParams[transportWithParams.index(after: bracketStart)..<bracketEnd])
            transportParams = parseTransportParams(paramsString)
        } else {
            transport = transportWithParams
        }
        
        transport = transport.trimmingCharacters(in: .whitespaces)
        guard !transport.isEmpty else {
            return .failure(ParseError.missingTransport)
        }
        
        // Parse roomID#key%clientID$mimo
        let restComponents = restPart.components(separatedBy: "#")
        guard restComponents.count == 2 else {
            return .failure(ParseError.invalidFormat)
        }
        
        let roomID = restComponents[0].trimmingCharacters(in: .whitespaces)
        guard !roomID.isEmpty else {
            return .failure(ParseError.missingRoomID)
        }
        
        let keyClientMimo = restComponents[1]
        let keyClientMimoParts = keyClientMimo.components(separatedBy: "%")
        guard keyClientMimoParts.count == 2 else {
            return .failure(ParseError.invalidFormat)
        }
        
        let key = keyClientMimoParts[0].trimmingCharacters(in: .whitespaces)
        
        // Validate key (should be 64 hex characters)
        let hexPattern = "^[a-fA-F0-9]{64}$"
        let hexRegex = NSPredicate(format: "SELF MATCHES %@", hexPattern)
        guard hexRegex.evaluate(with: key) else {
            return .failure(ParseError.invalidKey)
        }
        
        let clientMimoParts = keyClientMimoParts[1].components(separatedBy: "$")
        guard clientMimoParts.count >= 1 else {
            return .failure(ParseError.invalidFormat)
        }
        
        let clientID = clientMimoParts[0].trimmingCharacters(in: .whitespaces)
        guard !clientID.isEmpty else {
            return .failure(ParseError.missingClientID)
        }
        
        let mimo = clientMimoParts.count > 1 ? clientMimoParts[1] : nil
        
        let config = OlcConfig(
            carrier: carrier.lowercased(),
            transport: transport.lowercased(),
            roomID: roomID,
            encryptionKey: key.lowercased(),
            clientID: clientID,
            mimo: mimo,
            transportParams: transportParams
        )
        
        return .success(config)
    }
    
    /// Parse transport parameters from string like "vp8-fps=60&vp8-batch=8"
    private static func parseTransportParams(_ paramsString: String) -> [String: String] {
        var params: [String: String] = [:]
        
        let pairs = paramsString.components(separatedBy: "&")
        for pair in pairs {
            let kv = pair.components(separatedBy: "=")
            if kv.count == 2 {
                let key = kv[0].trimmingCharacters(in: .whitespaces)
                let value = kv[1].trimmingCharacters(in: .whitespaces)
                if !key.isEmpty {
                    params[key] = value
                }
            }
        }
        
        return params
    }
}
