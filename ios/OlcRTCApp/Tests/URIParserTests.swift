//
//  URIParserTests.swift
//  OlcRTCTests
//
//  Unit tests for URI parsing functionality.
//

import XCTest
@testable import OlcRTCApp

final class URIParserTests: XCTestCase {
    
    // MARK: - Valid URI Tests
    
    func testValidBasicURI() throws {
        let uri = "olcrtc://telemost?vp8channel@room123#a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6%client1$RU"
        let result = URIParser.parse(uri)
        
        switch result {
        case .success(let config):
            XCTAssertEqual(config.carrier, "telemost")
            XCTAssertEqual(config.transport, "vp8channel")
            XCTAssertEqual(config.roomID, "room123")
            XCTAssertEqual(config.encryptionKey, "a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6")
            XCTAssertEqual(config.clientID, "client1")
            XCTAssertEqual(config.mimo, "RU")
        case .failure(let error):
            XCTFail("Parsing failed: \(error)")
        }
    }
    
    func testValidDatachannelURI() throws {
        let uri = "olcrtc://jazz?datachannel@anyRoom#0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef%myClient$Test MIMO"
        let result = URIParser.parse(uri)
        
        guard case .success(let config) = result else {
            XCTFail("Parsing should succeed")
            return
        }
        
        XCTAssertEqual(config.carrier, "jazz")
        XCTAssertEqual(config.transport, "datachannel")
        XCTAssertEqual(config.mimo, "Test MIMO")
    }
    
    func testValidURILowercase() throws {
        let uri = "olcrtc://TELEMOST?VP8CHANNEL@ROOM#ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789%CLIENT$MIMO"
        let result = URIParser.parse(uri)
        
        guard case .success(let config) = result else {
            XCTFail("Parsing should succeed")
            return
        }
        
        // Should be normalized to lowercase
        XCTAssertEqual(config.carrier, "telemost")
        XCTAssertEqual(config.transport, "vp8channel")
        XCTAssertEqual(config.encryptionKey, "abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789")
    }
    
    // MARK: - Invalid URI Tests
    
    func testInvalidScheme() {
        let uri = "http://telemost?vp8channel@room#key%client$mimo"
        let result = URIParser.parse(uri)
        
        guard case .failure(let error) = result else {
            XCTFail("Should fail with invalid scheme")
            return
        }
        
        XCTAssertEqual(error as? URIParser.ParseError, .invalidScheme)
    }
    
    func testMissingAtSymbol() {
        let uri = "olcrtc://telemost?vp8channelroom#key%client$mimo"
        let result = URIParser.parse(uri)
        
        guard case .failure(_) = result else {
            XCTFail("Should fail with missing @")
            return
        }
    }
    
    func testInvalidKeyLength() {
        // Key too short (only 32 chars instead of 64)
        let uri = "olcrtc://telemost?vp8channel@room#a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4%client$mimo"
        let result = URIParser.parse(uri)
        
        guard case .failure(let error) = result else {
            XCTFail("Should fail with invalid key")
            return
        }
        
        XCTAssertEqual(error as? URIParser.ParseError, .invalidKey)
    }
    
    func testInvalidKeyNonHex() {
        // Key contains non-hex characters
        let uri = "olcrtc://telemost?vp8channel@room#ghijklmnopqrstuvwxyzghijklmnopqrstuvwxyzghijklmnopqrstuv%client$mimo"
        let result = URIParser.parse(uri)
        
        guard case .failure(let error) = result else {
            XCTFail("Should fail with invalid key")
            return
        }
        
        XCTAssertEqual(error as? URIParser.ParseError, .invalidKey)
    }
    
    func testMissingClientID() {
        let uri = "olcrtc://telemost?vp8channel@room#a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6$"
        let result = URIParser.parse(uri)
        
        guard case .failure(let error) = result else {
            XCTFail("Should fail with missing client ID")
            return
        }
        
        XCTAssertEqual(error as? URIParser.ParseError, .missingClientID)
    }
    
    // MARK: - Edge Cases
    
    func testURISpecialCharactersInMIMO() {
        let uri = "olcrtc://telemost?vp8channel@room#a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6%client$RU / IPv6 / Free"
        let result = URIParser.parse(uri)
        
        guard case .success(let config) = result else {
            XCTFail("Parsing should succeed")
            return
        }
        
        XCTAssertEqual(config.mimo, "RU / IPv6 / Free")
    }
    
    func testURIMultipleAtInRoomID() {
        let uri = "olcrtc://wbstream?datachannel@https://example.com/room@extra#a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6%client$mimo"
        let result = URIParser.parse(uri)
        
        guard case .success(let config) = result else {
            XCTFail("Parsing should succeed")
            return
        }
        
        XCTAssertEqual(config.roomID, "https://example.com/room@extra")
    }
}
