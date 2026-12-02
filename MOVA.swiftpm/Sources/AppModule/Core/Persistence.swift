import Foundation
struct SnapshotFile {
    let url: URL
    static func applicationFile() throws -> SnapshotFile {
        let directory = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true).appendingPathComponent("MOVA", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return SnapshotFile(url: directory.appendingPathComponent("state-v1.json"))
    }
    func load() throws -> AppSnapshot {
        guard FileManager.default.fileExists(atPath: url.path) else { return AppSnapshot() }
        let snapshot = try JSONDecoder().decode(AppSnapshot.self, from: Data(contentsOf: url))
        guard snapshot.version == 1 else { throw CocoaError(.fileReadUnknown) }
        return snapshot
    }
    func save(_ value: AppSnapshot) throws { try JSONEncoder().encode(value).write(to: url, options: .atomic) }
}
