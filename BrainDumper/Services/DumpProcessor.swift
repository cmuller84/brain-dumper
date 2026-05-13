import Foundation
import SwiftData

@MainActor
final class DumpProcessor {
    static let shared = DumpProcessor()

    /// Sends a dump's transcript to Claude, persists the resulting tasks, and
    /// updates the dump's processing state. Failures are surfaced through
    /// `dump.summary` so the UI can show them.
    func process(_ dump: Dump, in context: ModelContext) async {
        dump.processingState = "processing"
        try? context.save()

        do {
            let result = try await ClaudeService.shared.process(transcript: dump.transcript)
            dump.summary = result.summary
            dump.reassurance = result.reassurance

            for extracted in result.tasks {
                let task = BrainTask(
                    title: extracted.title,
                    category: extracted.category,
                    priority: Priority.from(extracted.priority),
                    details: extracted.notes,
                    dueHint: extracted.due_hint,
                    dump: dump
                )
                context.insert(task)
            }

            dump.processingState = "done"
            try context.save()
        } catch {
            dump.processingState = "failed"
            dump.summary = "Processing failed: \(error.localizedDescription)"
            try? context.save()
        }
    }
}
