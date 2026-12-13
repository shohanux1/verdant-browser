import os

enum Log {
    private static let subsystem = "com.yourname.verdant"

    static let web = Logger(subsystem: subsystem, category: "web")
    static let app = Logger(subsystem: subsystem, category: "app")
    static let storage = Logger(subsystem: subsystem, category: "storage")
    static let lifecycle = Logger(subsystem: subsystem, category: "lifecycle")
}
