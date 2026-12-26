import Application
import Foundation
import GRDB

public final class DatabaseStore: Store {
    let queue: DatabaseQueue

    /// Creates the database if there is none. Without a file, it is in memory.
    public init(_ file: URL? = nil) throws {
        queue = try Self.translatingErrors {
            try file.map { try DatabaseQueue(path: $0.path) } ?? DatabaseQueue()
        }
        try Self.translatingErrors {
            let migrator = Self.migrator
            guard try !queue.read(migrator.hasBeenSuperseded) else {
                throw StoreError.madeByNewerApp
            }
            try migrator.migrate(queue)
        }
    }

    public func read<T>(_ body: (any StoreTables) throws -> T) throws -> T {
        try Self.translatingErrors {
            try queue.read { try body(DatabaseTables(database: $0)) }
        }
    }

    public func write<T>(_ body: (any StoreTables) throws -> T) throws -> T {
        try Self.translatingErrors {
            try queue.write { try body(DatabaseTables(database: $0)) }
        }
    }

    /// Only for tables that cannot be rebuilt. Never edit a migration that was released.
    private static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("log") { database in
            try database.execute(
                sql: """
                    CREATE TABLE log (
                        id TEXT PRIMARY KEY NOT NULL,
                        time INTEGER NOT NULL,
                        kind TEXT NOT NULL,
                        line TEXT NOT NULL
                    );
                    -- Finds the few other entries without reading every review.
                    CREATE INDEX log_change ON log (id) WHERE kind <> 'review';
                    """)
        }
        migrator.registerMigration("sync") { database in
            try database.execute(
                sql: """
                    -- Whether the entry was seen in the sync folder.
                    ALTER TABLE log ADD COLUMN published INTEGER NOT NULL DEFAULT 0;
                    CREATE INDEX log_unpublished ON log (time) WHERE published = 0;
                    -- One row.
                    CREATE TABLE install (
                        id TEXT NOT NULL, device TEXT, folder BLOB, folder_name TEXT,
                        is_folder_read INTEGER NOT NULL, last_sync INTEGER
                    );
                    """)
        }
        return migrator
    }

    private static func translatingErrors<T>(_ body: () throws -> T) throws -> T {
        do {
            return try body()
        } catch let error as DatabaseError {
            switch error.resultCode {
            case .SQLITE_CORRUPT, .SQLITE_NOTADB: throw StoreError.damaged
            case .SQLITE_FULL: throw StoreError.full
            default: throw StoreError.unavailable(error.description)
            }
        }
    }
}
