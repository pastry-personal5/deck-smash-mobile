import Domain
import Foundation
import GRDB

extension DatabaseTables {
    func noteTypesInUse() throws -> [(type: NoteType, deck: String)] {
        try Row.fetchAll(
            database,
            sql: """
                SELECT note_type.json, used.deck FROM (
                    SELECT DISTINCT card.package, note.note_type, card.deck FROM card
                    JOIN note ON note.package = card.package AND note.id = card.note
                ) AS used
                JOIN note_type ON note_type.package = used.package AND note_type.id = used.note_type
                JOIN package ON package.hash = used.package
                ORDER BY package.time DESC, package.entry DESC, used.deck
                """
        ).map { row in
            let json: String = row["json"]
            return (try JSONDecoder().decode(NoteType.self, from: Data(json.utf8)), row["deck"])
        }
    }
}
