# Подробный план создания iOS клиента для olcRTC

## 📊 Анализ текущего состояния проекта

### Архитектура проекта
- **Ядро**: Go-код с поддержкой WebRTC, множественных транспортов (vp8channel, datachannel) и кэрриеров (telemost, jazz, wbstream)
- **Мобильный модуль**: `/workspace/mobile/mobile.go` - уже существует, использует `gomobile` для Android
- **Защита сокетов**: `/workspace/internal/protect/protect.go` - интерфейс `SocketProtector` для обхода VPN
- **Сборка**: Magefile с командой `mage mobile` для сборки Android AAR

### Текущие возможности mobile.go
- ✅ `Start()` / `Stop()` - запуск/остановка клиента
- ✅ `WaitReady()` - ожидание готовности туннеля
- ✅ `Check()` - проверка подключения
- ✅ `Ping()` - измерение HTTP-латентности
- ✅ `SetProtector()` - установка протектора сокетов (Android-specific)
- ✅ `SetLogWriter()` - логирование
- ✅ `SetTransport()`, `SetLink()`, `SetDNS()`, `SetVP8Options()` - конфигурация
- ✅ `IsRunning()` - проверка статуса

### Ключевые особенности
- SOCKS5 прокси на localhost:port для туннелирования трафика
- URI-формат конфигурации: `olcrtc://carrier?transport@roomID#key%clientID$mimo`
- Поддержка нескольких транспортов через WebRTC

---

## 🎯 Оценка возможности создания iOS клиента

### ✅ ВОЗМОЖНОСТЬ: ПОЛНОСТЬЮ РЕАЛЬНО

**Почему возможно:**
1. **Go-ядро кроссплатформенное** - нет платформо-зависимого кода в核心逻辑
2. **gomobile поддерживает iOS** - может генерировать `.framework` для Swift/Objective-C
3. **Мобильный модуль уже абстрагирован** - `SocketProtector` интерфейс готов для iOS реализации
4. **Нет серверных зависимостей** - клиент работает автономно

### ⚠️ Требуемые доработки

#### 1. Адаптация mobile.go для iOS
- Добавить поддержку iOS в `SetProtector()` (сейчас только Android)
- Опционально: добавить iOS-specific методы для Network Extension

#### 2. Сборка iOS Framework
- Добавить цель `MobileIOS` в magefile.go
- Генерация `OlcRTC.framework` через `gomobile bind -target=ios`

#### 3. iOS приложение
- SwiftUI интерфейс
- Network Extension для системного туннелирования (опционально)
- Парсинг URI-конфигураций
- Интеграция с Go framework

---

## 📋 Пошаговый план реализации

### ЭТАП 1: Подготовка инфраструктуры (2-3 дня)

#### Шаг 1.1: Модификация mobile.go для iOS
**Файл**: `/workspace/mobile/mobile.go`

**Изменения:**
```go
// Добавить документацию для iOS
// SetProtector работает и на iOS через Packet Tunnel Provider
// Для iOS рекомендуется использовать Network Extension

// Опционально: добавить метод для получения версии
func Version() string {
    return "1.0.0"
}

// Опционально: добавить метод для парсинга URI
func ParseURI(uri string) (*Config, error) {
    // Парсинг olcrtc://carrier?transport@roomID#key%clientID$mimo
}
```

#### Шаг 1.2: Обновление magefile.go
**Файл**: `/workspace/magefile.go`

**Добавить функции:**
```go
// MobileIOS builds the iOS framework via gomobile
func MobileIOS() error {
    if err := ensureTool("gomobile"); err != nil {
        return fmt.Errorf("gomobile not found: run 'go install golang.org/x/mobile/cmd/gomobile@latest && gomobile init'")
    }
    if err := ensureBuildDir(); err != nil {
        return err
    }
    return sh.RunV("gomobile", "bind",
        "-target=ios",
        "-iosversion", "14.0",
        "-ldflags", "-s -w -checklinkname=0",
        "-o", filepath.Join(buildDir, "OlcRTC.xcframework"),
        "./mobile",
    )
}

// MobileAll builds both Android and iOS mobile libraries
func MobileAll() error {
    mg.Deps(Mobile, MobileIOS)
    return nil
}
```

#### Шаг 1.3: Установка зависимостей
```bash
# Установить gomobile
go install golang.org/x/mobile/cmd/gomobile@latest
go install golang.org/x/mobile/cmd/gobind@latest
gomobile init

# Проверить Xcode Command Line Tools
xcode-select --install

# Проверить установку
gomobile version
```

---

### ЭТАП 2: Создание iOS проекта в Xcode (3-4 дня)

#### Шаг 2.1: Создание структуры проекта
```
olcrtc-ios/
├── OlcRTCApp/
│   ├── OlcRTCApp.swift          # Entry point
│   ├── Views/
│   │   ├── ContentView.swift    # Main UI
│   │   ├── ConnectionView.swift # Настройки подключения
│   │   ├── StatusView.swift     # Статус туннеля
│   │   └── LogView.swift        # Логи
│   ├── Models/
│   │   ├── Config.swift         # Модель конфигурации
│   │   └── ConnectionState.swift
│   ├── Services/
│   │   ├── OlcRTCService.swift  # Интеграция с Go framework
│   │   └── URIParser.swift      # Парсинг URI
│   └── Resources/
│       └── Assets.xcassets
├── OlcRTCTunnelExtension/       # Network Extension (опционально)
│   ├── PacketTunnelProvider.swift
│   └── Info.plist
├── Frameworks/
│   └── OlcRTC.xcframework       # Сгенерированный Go framework
├── Podfile / Package.swift
└── README.md
```

#### Шаг 2.2: Создание Xcode проекта
1. Открыть Xcode → Create New Project → iOS App
2. Interface: SwiftUI, Language: Swift
3. Product Name: `OlcRTC`
4. Bundle Identifier: `com.openlibrecommunity.olcrtc`
5. Добавить target для Network Extension (опционально)

#### Шаг 2.3: Интеграция Go Framework
1. Сгенерировать framework: `mage MobileIOS`
2. Перетащить `OlcRTC.xcframework` в Xcode
3. В General → Frameworks, Libraries: добавить OlcRTC.framework
4. В Build Phases → Embed Frameworks: добавить OlcRTC.framework

---

### ЭТАП 3: Разработка Swift-кода (4-6 дней)

#### Шаг 3.1: Интеграция с Go framework
**Файл**: `Services/OlcRTCService.swift`

```swift
import Foundation
import OlcRTC

class OlcRTCService: ObservableObject {
    @Published var isRunning = false
    @Published var statusText = "Disconnected"
    @Published var logs: [String] = []
    
    private var logWriter: LogWriterImpl?
    
    init() {
        // Инициализация провайдеров
        MobileSetProviders()
        
        // Настройка логирования
        logWriter = LogWriterImpl { [weak self] message in
            DispatchQueue.main.async {
                self?.logs.append(message)
            }
        }
        MobileSetLogWriter(logWriter)
    }
    
    func start(carrier: String, roomID: String, clientID: String, 
               keyHex: String, socksPort: Int32) throws {
        try MobileStart(
            carrierName: carrier,
            roomID: roomID,
            clientID: clientID,
            keyHex: keyHex,
            socksPort: socksPort,
            socksUser: "",
            socksPass: ""
        )
        
        isRunning = true
        statusText = "Connecting..."
        
        // Ожидание готовности
        Task {
            do {
                try MobileWaitReady(timeoutMillis: 10000)
                await MainActor.run {
                    self.statusText = "Connected"
                }
            } catch {
                await MainActor.run {
                    self.statusText = "Error: \(error.localizedDescription)"
                    self.isRunning = false
                }
            }
        }
    }
    
    func stop() {
        MobileStop()
        isRunning = false
        statusText = "Disconnected"
    }
    
    func check(carrier: String, transport: String, roomID: String,
               clientID: String, keyHex: String, socksPort: Int32,
               timeout: Int32) -> Int64 {
        do {
            return try MobileCheck(
                carrierName: carrier,
                transportName: transport,
                roomID: roomID,
                clientID: clientID,
                keyHex: keyHex,
                socksPort: socksPort,
                timeoutMillis: timeout,
                vp8FPS: 60,
                vp8BatchSize: 8
            )
        } catch {
            return -1
        }
    }
}

// Реализация LogWriter интерфейса из Go
class LogWriterImpl: NSObject, LogWriter {
    let handler: (String) -> Void
    
    init(handler: @escaping (String) -> Void) {
        self.handler = handler
    }
    
    func writeLog(msg: String) {
        handler(msg)
    }
}
```

#### Шаг 3.2: Парсинг URI
**Файл**: `Services/URIParser.swift`

```swift
import Foundation

struct OlcConfig {
    let carrier: String
    let transport: String
    let roomID: String
    let encryptionKey: String
    let clientID: String
    let mimo: String?
    let transportParams: [String: String]
}

class URIParser {
    static func parse(_ uri: String) -> Result<OlcConfig, Error> {
        guard uri.hasPrefix("olcrtc://") else {
            return .failure(ParseError.invalidScheme)
        }
        
        let url = String(uri.dropFirst(9)) // Remove "olcrtc://"
        
        // Разбор формата: carrier?transport@roomID#key%clientID$mimo
        // Реализация парсера...
        
        return .success(config)
    }
    
    enum ParseError: LocalizedError {
        case invalidScheme
        case missingCarrier
        case missingRoomID
        case invalidKey
        case missingClientID
        
        var errorDescription: String? {
            switch self {
            case .invalidScheme: return "Invalid URI scheme"
            case .missingCarrier: return "Missing carrier"
            case .missingRoomID: return "Missing room ID"
            case .invalidKey: return "Invalid encryption key"
            case .missingClientID: return "Missing client ID"
            }
        }
    }
}
```

#### Шаг 3.3: SwiftUI интерфейс
**Файл**: `Views/ContentView.swift`

```swift
import SwiftUI

struct ContentView: View {
    @StateObject private var service = OlcRTCService()
    @State private var configText = ""
    @State private var showingLogs = false
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Connection")) {
                    TextField("Paste olcrtc:// URI or config", text: $configText)
                    
                    Button(action: connectFromURI) {
                        HStack {
                            Image(systemName: service.isRunning ? "stop.circle" : "play.circle")
                            Text(service.isRunning ? "Disconnect" : "Connect")
                        }
                    }
                    .disabled(configText.isEmpty)
                    
                    Text(service.statusText)
                        .foregroundColor(service.isRunning ? .green : .red)
                }
                
                Section(header: Text("Status")) {
                    HStack {
                        Text("Running:")
                        Spacer()
                        Text(service.isRunning ? "Yes" : "No")
                    }
                    
                    Button("Show Logs") {
                        showingLogs = true
                    }
                    .sheet(isPresented: $showingLogs) {
                        LogView(logs: service.logs)
                    }
                }
                
                Section(header: Text("Quick Test")) {
                    Button("Check Connection") {
                        testConnection()
                    }
                }
            }
            .navigationTitle("OlcRTC")
        }
    }
    
    private func connectFromURI() {
        do {
            let config = try URIParser.parse(configText).get()
            try service.start(
                carrier: config.carrier,
                roomID: config.roomID,
                clientID: config.clientID,
                keyHex: config.encryptionKey,
                socksPort: 10808
            )
        } catch {
            // Show error alert
        }
    }
    
    private func testConnection() {
        // Вызов service.check()
    }
}
```

---

### ЭТАП 4: Network Extension для системного туннелирования (опционально, 3-5 дней)

#### Шаг 4.1: Создание Packet Tunnel Provider
**Цель**: Автоматическое туннелирование всего трафика устройства через OlcRTC

**Файл**: `OlcRTCTunnelExtension/PacketTunnelProvider.swift`

```swift
import NetworkExtension
import OlcRTC

class PacketTunnelProvider: NEPacketTunnelProvider {
    private var olcService: OlcRTCService?
    private var tunnelFlow: Flow?
    
    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        // Инициализация OlcRTC
        olcService = OlcRTCService()
        
        // Настройка сетевого интерфейса
        let networkSettings = setupNetworkSettings()
        packetFlow.setNetworkSettings(networkSettings) { _ in
            completionHandler(nil)
        }
        
        // Запуск туннеля
        startPacketTunnel()
    }
    
    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        olcService?.stop()
        completionHandler()
    }
    
    private func setupNetworkSettings() -> NEPacketTunnelNetworkSettings {
        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
        
        // DNS
        settings.dnsServerAddresses = ["1.1.1.1"]
        
        // IPv4 настройки
        settings.ipv4Settings = {
            let ipv4 = NEIPv4Settings(addresses: ["10.0.0.1"], subnetMasks: ["255.255.255.0"])
            ipv4.includedRoutes = [NEIPv4Route.default()]
            return ipv4
        }()
        
        // MTU
        settings.mtu = 1500
        
        return settings
    }
    
    private func startPacketTunnel() {
        // Чтение пакетов и отправка через OlcRTC SOCKS
        tunnelFlow = packetFlow.createTCPFlow()
        
        // Обработка трафика...
    }
}
```

#### Шаг 4.2: Конфигурация расширения
**Файл**: `OlcRTCTunnelExtension/Info.plist`

```xml
<key>NSExtension</key>
<dict>
    <key>NSExtensionPointIdentifier</key>
    <string>com.apple.networkextension.packet-tunnel</string>
    <key>NSExtensionPrincipalClass</key>
    <string>$(PRODUCT_MODULE_NAME).PacketTunnelProvider</string>
</dict>
```

---

### ЭТАП 5: Тестирование и отладка (2-3 дня)

#### Шаг 5.1: Unit тесты
- Тесты парсинга URI
- Тесты интеграции с Go framework
- Тесты состояний подключения

#### Шаг 5.2: Integration тесты
- Проверка подключения к реальному серверу
- Тесты производительности
- Тесты стабильности соединения

#### Шаг 5.3: UI тесты
- Тесты пользовательского интерфейса
- Accessibility проверки

---

### ЭТАП 6: Сборка и публикация (1-2 дня)

#### Шаг 6.1: Code Signing
- Настройка сертификатов Apple Developer
- Provisioning profiles

#### Шаг 6.2: Archive & Distribution
- Archive в Xcode
- Export для App Store / TestFlight

---

## 🛠️ Полный код для быстрого старта

Я могу написать весь необходимый код прямо сейчас:

### Файлы которые будут созданы:

1. **Обновленный `mobile.go`** - с iOS-совместимыми улучшениями
2. **Обновленный `magefile.go`** - с целью `MobileIOS`
3. **Swift Package** - для интеграции в Xcode
4. **Все Swift файлы** - сервисы, модели, views
5. **Конфигурационные файлы** - Info.plist, entitlements
6. **README** - инструкция по сборке

---

## ⏱️ Оценка времени

| Этап | Время | Приоритет |
|------|-------|-----------|
| 1. Инфраструктура | 2-3 дня | 🔴 Высокий |
| 2. Xcode проект | 3-4 дня | 🔴 Высокий |
| 3. Swift код (базовый) | 4-6 дней | 🔴 Высокий |
| 4. Network Extension | 3-5 дней | 🟡 Средний (опционально) |
| 5. Тестирование | 2-3 дня | 🔴 Высокий |
| 6. Публикация | 1-2 дня | 🟢 Низкий |

**Итого MVP (без Network Extension): 11-16 дней**
**Итого полная версия: 15-23 дня**

---

## 🚀 Варианты реализации

### Вариант A: Быстрый MVP (3-4 дня)
- Только базовое приложение без Network Extension
- Ручная настройка SOCKS прокси в Wi-Fi настройках iOS
- Минимальный UI
- **Результат**: Рабочее приложение для тестирования

### Вариант B: Полноценное приложение (2-3 недели)
- Полный UI с настройками
- Парсинг URI
- Логи и статистика
- **Результат**: Готовое к публикации приложение

### Вариант C: С системным туннелем (3-4 недели)
- Всё из варианта B +
- Network Extension для автоматического туннелирования
- **Результат**: Приложение уровня production

---

## ❓ Ответы на вопросы

### Q: Можно ли сделать БЕЗ изменений в проекте?
**A**: Да, но с ограничениями:
- gomobile уже поддерживает iOS
- Но потребуется ручная сборка framework
- Нет готовых инструкций в magefile

### Q: Нужны ли изменения в серверной части?
**A**: Нет, сервер не требует изменений.

### Q: Будет ли работать с существующими конфигами?
**A**: Да, полная совместимость с URI-форматом и CLI параметрами.

### Q: Какие требования к iOS?
**A**: iOS 14.0+ (из-за gomobile ограничений), рекомендуется iOS 15+.

### Q: Можно ли использовать с Android клиентом как пример?
**A**: Да, архитектура аналогична, но iOS требует Network Extension для системного туннеля.

---

## 📝 Следующие шаги

Если вы подтверждаете, я могу:
1. ✍️ Написать весь код прямо сейчас
2. 📦 Создать полную структуру iOS проекта
3. 🔧 Обновить Go код для iOS совместимости
4. 📄 Создать документацию по сборке

**Готов приступить к написанию кода немедленно!**
