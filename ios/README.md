# OlcRTC iOS Client

iOS клиент для olcRTC - системы туннелирования трафика через WebRTC-сервисы.

## 📋 Требования

- macOS с установленным Xcode 15+
- Go 1.25+
- gomobile
- iOS 14.0+ на целевом устройстве

## 🚀 Быстрый старт

### 1. Установка зависимостей

```bash
# Установить gomobile
go install golang.org/x/mobile/cmd/gomobile@latest
go install golang.org/x/mobile/cmd/gobind@latest
gomobile init

# Проверить установку
gomobile version
```

### 2. Сборка iOS Framework

```bash
cd /workspace
mage MobileIOS
```

Это создаст `build/OlcRTC.xcframework`.

### 3. Открытие проекта в Xcode

```bash
open ios/OlcRTCApp.xcodeproj
```

Или создайте новый проект в Xcode и добавьте файлы из `ios/` директории.

### 4. Интеграция Framework

1. Перетащите `build/OlcRTC.xcframework` в Xcode проект
2. В **General → Frameworks, Libraries**: добавьте OlcRTC.framework
3. В **Build Phases → Embed Frameworks**: добавьте OlcRTC.framework

### 5. Запуск приложения

1. Выберите устройство или симулятор
2. Нажмите Run (⌘R)

## 📱 Использование

### Подключение через URI

Формат URI:
```
olcrtc://carrier?transport@roomID#key%clientID$mimo
```

Пример:
```
olcrtc://telemost?vp8channel@room123#a1b2c3d4e5f6...%myclient$RU
```

### Ручная настройка

1. Вставьте URI в поле ввода
2. Нажмите "Connect"
3. Дождитесь статуса "Connected"

### Проверка соединения

Нажмите "Quick Check" для быстрой проверки качества соединения без полного подключения.

## 🛠️ Структура проекта

```
ios/
├── OlcRTCApp/
│   └── Sources/
│       ├── OlcRTCApp/         # Entry point
│       ├── Models/            # Модели данных
│       ├── Services/          # Бизнес-логика
│       └── Views/             # SwiftUI интерфейсы
├── OlcRTCTunnelExtension/     # Network Extension (опционально)
├── Frameworks/                # xcframework
└── Package.swift
```

## 🔧 Конфигурация

### Настройка транспорта

```swift
service.setTransport("datachannel")  // или "vp8channel"
```

### Настройка DNS

```swift
service.setDNS("8.8.8.8:53")
```

### Режим отладки

```swift
service.setDebug(true)  // Включить подробное логирование
```

## 📊 API

### Основные методы

- `startFromURI(_:)` - Подключение по URI
- `start(config:)` - Подключение с конфигурацией
- `stop()` - Отключение
- `check(...)` - Проверка качества
- `ping(...)` - Измерение latency

### Свойства

- `isRunning` - Статус подключения
- `status` - Детальный статус (ConnectionStatus)
- `logs` - Массив логов
- `errorMessage` - Последняя ошибка

## 🧪 Тестирование

### Unit тесты URIParser

```swift
func testURIParsing() {
    let uri = "olcrtc://telemost?vp8channel@room123#a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6%client1$RU"
    let result = URIParser.parse(uri)
    
    switch result {
    case .success(let config):
        XCTAssertEqual(config.carrier, "telemost")
        XCTAssertEqual(config.transport, "vp8channel")
        XCTAssertEqual(config.roomID, "room123")
    case .failure(let error):
        XCTFail("Parsing failed: \(error)")
    }
}
```

## 🚨 Troubleshooting

### Ошибка: "gomobile not found"

```bash
go install golang.org/x/mobile/cmd/gomobile@latest
gomobile init
```

### Ошибка: "Invalid URI format"

Проверьте формат URI:
- Ключ должен быть 64 hex символа
- Все разделители (@, #, %, $) на месте
- Схема начинается с `olcrtc://`

### Приложение крашится при старте

1. Проверьте что OlcRTC.xcframework добавлен в проект
2. Убедитесь что framework embedded в Build Phases
3. Проверьте deployment target (минимум iOS 14.0)

## 📝 Network Extension (опционально)

Для автоматического туннелирования всего трафика устройства:

1. Добавьте target "Network Extension" в Xcode
2. Используйте Packet Tunnel Provider
3. Настройте NEPacketTunnelNetworkSettings

См. файлы в `OlcRTCTunnelExtension/` для примера.

## 🔗 Ссылки

- [Документация olcRTC](https://github.com/openlibrecommunity/olcrtc)
- [Telegram поддержка](https://t.me/openlibrecommunity)
- [URI формат](../../docs/uri.md)

## 📄 Лицензия

WTFPL - см. LICENSE в корневой директории проекта.
