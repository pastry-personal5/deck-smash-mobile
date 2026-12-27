import Application
import Domain
import Foundation
import GRDB

/// What only sync needs.
extension DatabaseTables {
    func install() throws -> Install? {
        try Row.fetchOne(database, sql: "SELECT * FROM install").flatMap { row in
            guard let id = UUID(uuidString: row["id"]) else { return nil }
            let device: String? = row["device"]
            return Install(
                id: id, device: device.flatMap(UUID.init), folder: row["folder"],
                folderName: row["folder_name"], isFolderRead: row["is_folder_read"],
                lastSync: row["last_sync"])
        }
    }

    func save(_ install: Install) throws {
        try run("DELETE FROM install")
        try run(
            """
            INSERT INTO install (id, device, folder, folder_name, is_folder_read, last_sync)
            VALUES (?, ?, ?, ?, ?, ?)
            """,
            [
                install.id.uuidString, install.device?.uuidString, install.folder,
                install.folderName, install.isFolderRead, install.lastSync,
            ])
    }

    func unpublished() throws -> [LogLine] {
        try String.fetchAll(
            database, sql: "SELECT line FROM log WHERE published = 0 ORDER BY time, id"
        ).compactMap(LogLine.init)
    }

    func setPublished(_ entries: [UUID]) throws {
        for id in entries {
            try run("UPDATE log SET published = 1 WHERE id = ? AND published = 0", [id.uuidString])
        }
    }

    func arePublished(_ entries: Set<UUID>) throws -> Bool {
        let statement = try database.cachedStatement(sql: "SELECT published FROM log WHERE id = ?")
        return try entries.allSatisfy { id in
            try Bool.fetchOne(statement, arguments: [id.uuidString]) == true
        }
    }

    func unpublishAll() throws { try run("UPDATE log SET published = 0") }

    func logFiles() throws -> [LogFile] {
        try Row.fetchAll(database, sql: "SELECT * FROM log_file").map {
            LogFile(
                path: $0["path"], size: $0["size"],
                modified: Date(timeIntervalSinceReferenceDate: $0["modified"]),
                broken: $0["broken"])
        }
    }

    func save(_ logFiles: [LogFile]) throws {
        try run("DELETE FROM log_file")
        for file in logFiles {
            try run(
                "INSERT INTO log_file VALUES (?, ?, ?, ?)",
                [
                    file.path, file.size, file.modified.timeIntervalSinceReferenceDate, file.broken,
                ])
        }
    }
}
