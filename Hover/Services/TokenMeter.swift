import Foundation

final class TokenMeter {
    static let shared = TokenMeter()

    private let queue = DispatchQueue(label: "dev.hover.token-meter", qos: .utility)
    private let fileManager: FileManager
    private let plistURL: URL

    private init() {
        self.fileManager = FileManager.default

        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let hoverDir = appSupport.appendingPathComponent("Hover", isDirectory: true)
        try? fileManager.createDirectory(at: hoverDir, withIntermediateDirectories: true, attributes: nil)
        self.plistURL = hoverDir.appendingPathComponent("usage.plist")
    }

    func record(provider: String, model: String, promptTokens: Int, completionTokens: Int) {
        queue.sync {
            var store = loadStore()
            let today = dayKey(Date())
            let key = "\(provider):\(model)"

            var dayEntries = store[today, default: [:]]
            var entry = dayEntries[key, default: DayEntry()]
            entry.promptTokens += max(0, promptTokens)
            entry.completionTokens += max(0, completionTokens)
            dayEntries[key] = entry
            store[today] = dayEntries

            saveStore(store)
        }
    }

    func todaysTotal() -> (prompt: Int, completion: Int) {
        queue.sync {
            let store = loadStore()
            let day = dayKey(Date())
            var prompt = 0
            var completion = 0
            for entry in store[day, default: [:]].values {
                prompt += entry.promptTokens
                completion += entry.completionTokens
            }
            return (prompt, completion)
        }
    }

    func breakdownLast7Days() -> [(date: String, prompt: Int, completion: Int)] {
        queue.sync {
            let store = loadStore()
            let calendar = Calendar.current
            var result: [(String, Int, Int)] = []

            for offset in (0..<7).reversed() {
                guard let date = calendar.date(byAdding: .day, value: -offset, to: Date()) else {
                    continue
                }
                let key = dayKey(date)
                var prompt = 0
                var completion = 0
                for entry in store[key, default: [:]].values {
                    prompt += entry.promptTokens
                    completion += entry.completionTokens
                }
                result.append((key, prompt, completion))
            }
            return result
        }
    }

    func modelBreakdownToday() -> [(provider: String, model: String, prompt: Int, completion: Int)] {
        queue.sync {
            let store = loadStore()
            let day = dayKey(Date())
            var result: [(String, String, Int, Int)] = []
            for (compoundKey, entry) in store[day, default: [:]] {
                let parts = compoundKey.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
                let provider = parts.first.map(String.init) ?? compoundKey
                let model = parts.dropFirst().first.map(String.init) ?? ""
                result.append((provider, model, entry.promptTokens, entry.completionTokens))
            }
            return result.sorted { $0.0 < $1.0 || ($0.0 == $1.0 && $0.1 < $1.1) }
        }
    }

    func clearAll() {
        queue.sync {
            try? fileManager.removeItem(at: plistURL)
        }
    }

    func estimatedCostUSD(provider: String, model: String, prompt: Int, completion: Int) -> (cost: Double, isEstimate: Bool) {
        let lowerProvider = provider.lowercased()
        let lowerModel = model.lowercased()

        let localMarkers = ["localhost", "127.0.0.1", "ollama", "lmstudio", "::1", "0.0.0.0"]
        if localMarkers.contains(where: { lowerProvider.contains($0) }) {
            return (0.0, false)
        }

        if let rates = priceTable.first(where: { lowerModel.contains($0.key) }) {
            let (promptRate, completionRate) = rates.value
            let cost = (Double(prompt) / 1000.0) * promptRate + (Double(completion) / 1000.0) * completionRate
            return (cost, false)
        }

        let blendedRate = 0.001
        let cost = (Double(prompt + completion) / 1000.0) * blendedRate
        return (cost, true)
    }

    private struct DayEntry: Codable {
        var promptTokens: Int
        var completionTokens: Int

        init(promptTokens: Int = 0, completionTokens: Int = 0) {
            self.promptTokens = promptTokens
            self.completionTokens = completionTokens
        }
    }

    private typealias Store = [String: [String: DayEntry]]

    private func loadStore() -> Store {
        guard let data = try? Data(contentsOf: plistURL) else {
            return [:]
        }
        guard let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) else {
            return [:]
        }
        return decodeStore(from: plist)
    }

    private func saveStore(_ store: Store) {
        let plist = encodeStore(store)
        let tempURL = plistURL.appendingPathExtension(".tmp")
        guard NSDictionary(dictionary: plist).write(to: tempURL, atomically: true) else {
            return
        }
        try? fileManager.replaceItem(at: plistURL, withItemAt: tempURL, backupItemName: nil, options: [], resultingItemURL: nil)
    }

    private func encodeStore(_ store: Store) -> [String: Any] {
        var root: [String: Any] = ["schemaVersion": 1]
        for (dayKey, models) in store {
            var dayDict: [String: Any] = [:]
            for (compoundKey, entry) in models {
                dayDict[compoundKey] = [
                    "prompt_tokens": entry.promptTokens,
                    "completion_tokens": entry.completionTokens,
                ]
            }
            root[dayKey] = dayDict
        }
        return root
    }

    private func decodeStore(from plist: Any) -> Store {
        guard let root = plist as? [String: Any] else { return [:] }
        var store: Store = [:]
        for (key, value) in root {
            if key == "schemaVersion" { continue }
            guard let dayDict = value as? [String: [String: Any]] else { continue }
            var models: [String: DayEntry] = [:]
            for (compoundKey, entry) in dayDict {
                let p = entry["prompt_tokens"] as? Int ?? 0
                let c = entry["completion_tokens"] as? Int ?? 0
                models[compoundKey] = DayEntry(promptTokens: p, completionTokens: c)
            }
            store[key] = models
        }
        return store
    }

    private func dayKey(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.timeZone = TimeZone.current
        return fmt.string(from: date)
    }

    private let priceTable: [(key: String, value: (prompt: Double, completion: Double))] = [
        ("gpt-4o-mini",            (0.000150,  0.000600)),
        ("gpt-4o",                 (0.002500,  0.010000)),
        ("gpt-4.1-mini",           (0.000400,  0.001600)),
        ("gpt-4.1",                (0.002000,  0.008000)),
        ("gpt-4-turbo",            (0.010000,  0.030000)),
        ("gpt-4",                  (0.030000,  0.060000)),
        ("gpt-3.5-turbo",          (0.000500,  0.001500)),
        ("claude-3-5-sonnet",      (0.003000,  0.015000)),
        ("claude-3-haiku",         (0.000250,  0.001250)),
        ("claude-3-opus",          (0.015000,  0.075000)),
        ("llama-3.1-8b",           (0.000050,  0.000050)),
        ("llama-3.1-70b",          (0.000200,  0.000200)),
        ("llama-3.1-405b",         (0.001000,  0.001000)),
        ("llama-3.2-1b",           (0.000040,  0.000040)),
        ("llama-3.2-3b",           (0.000050,  0.000050)),
        ("llama-3.2-11b-vision",   (0.000100,  0.000100)),
        ("llama-3.2-90b-vision",   (0.000600,  0.000600)),
        ("llama-3.3-70b",          (0.000200,  0.000200)),
        ("deepseek-chat",          (0.000270,  0.001100)),
        ("deepseek-r1",            (0.000550,  0.002190)),
        ("featherless",            (0.000150,  0.000600)),
        ("mistral-large",          (0.002000,  0.006000)),
        ("mistral-small",          (0.001000,  0.003000)),
        ("codestral",              (0.001000,  0.003000)),
        ("gemini-1.5-pro",         (0.001250,  0.005000)),
        ("gemini-1.5-flash",       (0.000075,  0.000300)),
        ("gemini-2.0-flash",       (0.000100,  0.000400)),
        ("qwen-max",               (0.000800,  0.003200)),
        ("qwen-plus",              (0.000200,  0.001000)),
        ("command-r-plus",         (0.002000,  0.010000)),
        ("command-r",              (0.000500,  0.002000)),
        ("dbrx-instruct",          (0.000600,  0.000600)),
    ]
}

extension TokenMeter {
    func estimateTokens(_ text: String?) -> Int {
        guard let text, !text.isEmpty else { return 0 }
        return max(1, text.utf8.count / 4)
    }
}

#if DEBUG
extension TokenMeter {
    func runSanityCheck() -> Bool {
        let meter = TokenMeter()
        meter.clearAll()

        meter.record(provider: "localhost", model: "test", promptTokens: 100, completionTokens: 50)
        let total = meter.todaysTotal()
        guard total.prompt == 100, total.completion == 50 else {
            return false
        }

        meter.record(provider: "localhost", model: "test", promptTokens: 30, completionTokens: 20)
        let updated = meter.todaysTotal()
        guard updated.prompt == 130, updated.completion == 70 else {
            return false
        }

        let cost = meter.estimatedCostUSD(provider: "localhost", model: "test", prompt: 1000, completion: 500)
        guard cost.cost == 0.0, cost.isEstimate == false else {
            return false
        }

        let cloudCost = meter.estimatedCostUSD(provider: "api.openai.com", model: "gpt-4o-mini", prompt: 1000, completion: 500)
        guard cloudCost.cost > 0, cloudCost.isEstimate == false else {
            return false
        }

        let unknownCost = meter.estimatedCostUSD(provider: "api.unknown.com", model: "weird-model-v2", prompt: 1000, completion: 500)
        guard unknownCost.isEstimate else {
            return false
        }

        meter.clearAll()
        let cleared = meter.todaysTotal()
        guard cleared.prompt == 0, cleared.completion == 0 else {
            return false
        }

        return true
    }
}
#endif
