import SwiftUI
import SwiftData

struct TodayView: View {
    @Query(
        filter: #Predicate<BrainTask> { $0.completed == false },
        sort: [
            SortDescriptor(\BrainTask.priorityRaw),
            SortDescriptor(\BrainTask.createdAt, order: .reverse)
        ]
    )
    private var openTasks: [BrainTask]

    private var topTasks: [BrainTask] { Array(openTasks.prefix(7)) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if topTasks.isEmpty {
                        EmptyStateView(
                            icon: "sun.max",
                            title: "Nothing pressing.",
                            subtitle: "When you dump something in, the highest-priority items show up here."
                        )
                        .frame(maxWidth: .infinity, minHeight: 400)
                    } else {
                        Text("Focus on these.")
                            .font(.title2.bold())
                            .padding(.horizontal)

                        ForEach(topTasks) { task in
                            TaskCard(task: task)
                                .padding(.horizontal)
                        }
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Today")
        }
    }
}

struct TaskCard: View {
    @Bindable var task: BrainTask
    @Environment(\.modelContext) private var context

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                task.completed.toggle()
                task.completedAt = task.completed ? Date() : nil
                try? context.save()
            } label: {
                Image(systemName: task.completed ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(task.completed ? Color.green : Color.secondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 6) {
                Text(task.title)
                    .font(.headline)
                    .strikethrough(task.completed)
                    .foregroundStyle(task.completed ? .secondary : .primary)

                HStack(spacing: 6) {
                    PriorityBadge(priority: task.priority)
                    CategoryBadge(category: task.category)
                    if let hint = task.dueHint, !hint.isEmpty {
                        Text(hint)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if let details = task.details, !details.isEmpty {
                    Text(details)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.secondary.opacity(0.08))
        )
    }
}

struct PriorityBadge: View {
    let priority: Priority

    private var color: Color {
        switch priority {
        case .urgent: return .red
        case .high:   return .orange
        case .medium: return .blue
        case .low:    return .gray
        }
    }

    var body: some View {
        Text(priority.displayName)
            .font(.caption.bold())
            .padding(.horizontal, 8).padding(.vertical, 2)
            .background(color.opacity(0.18))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}

struct CategoryBadge: View {
    let category: String
    var body: some View {
        Text(category)
            .font(.caption)
            .padding(.horizontal, 8).padding(.vertical, 2)
            .background(Color.secondary.opacity(0.15))
            .clipShape(Capsule())
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 56))
                .foregroundStyle(.tertiary)
            Text(title)
                .font(.title3)
                .foregroundStyle(.secondary)
            Text(subtitle)
                .font(.body)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
}

#Preview {
    TodayView()
}
