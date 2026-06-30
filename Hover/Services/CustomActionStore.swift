import Foundation

@MainActor
final class CustomActionStore: ObservableObject {
    @Published private(set) var actions: [CustomAction] = []

    private let userDefaults: UserDefaults
    private let storageKey: String

    init(userDefaults: UserDefaults = .standard, storageKey: String = "Hover.customActions") {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
        load()
    }

    var isEmpty: Bool {
        actions.isEmpty
    }

    func add(_ action: CustomAction) {
        actions.append(action)
        save()
    }

    func update(_ action: CustomAction) {
        guard let index = actions.firstIndex(where: { $0.id == action.id }) else {
            return
        }
        actions[index] = action
        save()
    }

    func delete(_ action: CustomAction) {
        actions.removeAll { $0.id == action.id }
        save()
    }

    func delete(at indexSet: IndexSet) {
        actions.remove(atOffsets: indexSet)
        save()
    }

    func move(from source: IndexSet, to destination: Int) {
        actions.move(fromOffsets: source, toOffset: destination)
        updateSortOrders()
        save()
    }

    func duplicate(_ action: CustomAction) {
        let copy = CustomAction(
            name: "\(action.name) Copy",
            prompt: action.prompt,
            icon: action.icon,
            sortOrder: actions.count
        )
        actions.append(copy)
        save()
    }

    func resetToDefaults() {
        actions.removeAll()
        save()
    }

    private func updateSortOrders() {
        for (index, _) in actions.enumerated() {
            actions[index].sortOrder = index
        }
    }

    private func load() {
        guard let data = userDefaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([CustomAction].self, from: data) else {
            actions = []
            return
        }
        actions = decoded.sorted { $0.sortOrder < $1.sortOrder }
    }

    private func save() {
        updateSortOrders()
        guard let data = try? JSONEncoder().encode(actions) else {
            return
        }
        userDefaults.set(data, forKey: storageKey)
    }
}
