import SwiftUI
import SwiftData

struct TasksView: View {
    @Query(
        sort: [
            SortDescriptor(\BrainTask.priorityRaw),
            SortDescriptor(\BrainTask.createdAt, order: .reverse)
        ]
    )
    private var allTasks: [BrainTask]

    @State private var showCompleted = false

    private var groupedByCategory: [(String, [BrainTask])] {
        let visible = allTasks.filter { showCompleted || !$0.completed }
        let grouped = Dictionary(grouping: visible, by: { $0.category })
        return grouped.sorted { $0.key < $1.key }
    }

    var body: some View {
        NavigationStack {
            List {
                if groupedByCategory.isEmpty {
                    ContentUnavailableView(
                        "No tasks yet",
                        systemImage: "list.bullet",
                        description: Text("Head to Capture and dump something in.")
                    )
                }

                ForEach(groupedByCategory, id: \.0) { category, list in
                    Section(category) {
                        ForEach(list) { task in
                            TaskRow(task: task)
                        }
                    }
                }
            }
            .navigationTitle("All Tasks")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Toggle(isOn: $showCompleted) {
                        Text(showCompleted ? "Hide Done" : "Show Done")
                    }
                    .toggleStyle(.button)
                    .controlSize(.small)
                }
            }
        }
    }
}

struct TaskRow: View {
    @Bindable var task: BrainTask
    @Environment(\.modelContext) private var context

    var body: some View {
        HStack(spacing: 12) {
            Button {
                task.completed.toggle()
                task.completedAt = task.completed ? Date() : nil
                try? context.save()
            } label: {
                Image(systemName: task.completed ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(task.completed ? Color.green : Color.secondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .strikethrough(task.completed)
                    .foregroundStyle(task.completed ? .secondary : .primary)
                HStack(spacing: 6) {
                    PriorityBadge(priority: task.priority)
                    if let hint = task.dueHint, !hint.isEmpty {
                        Text(hint)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                context.delete(task)
                try? context.save()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

#Preview {
    TasksView()
}
