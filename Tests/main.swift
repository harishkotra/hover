import Foundation

// Compile with KeychainStore.swift as a standalone, unentitled executable.
let store = KeychainStore(service: "dev.hover.test.\(UUID())")
func check(_ condition: Bool) {
    precondition(condition)
}

func testKeychain() throws {
    defer {
        try? store.deleteString(account: "one")
        try? store.deleteString(account: "two")
    }
    check(try store.readString(account: "one") == nil)
    try store.saveString("first", account: "one")
    check(try store.readString(account: "one") == "first")
    try store.saveString("second", account: "one")
    try store.saveString("separate", account: "two")
    check(try store.readString(account: "one") == "second")
    try store.saveString("", account: "one")
    check(try store.readString(account: "one") == nil)
    check(try store.readString(account: "two") == "separate")
    try store.deleteString(account: "two")
    check(try store.readString(account: "two") == nil)
}

do {
    try testKeychain()
    print("Keychain round trip passed")
} catch {
    print(error)
    exit(1)
}
