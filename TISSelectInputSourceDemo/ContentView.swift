import KeyboardShortcuts
import SwiftUI

struct ContentView: View {
    @ObservedObject var manager: InputSourceManager

    var body: some View {
        List {
            Section("How It Works") {
                Text("Assign a shortcut to any enabled input source. Keep this app running and use the assigned shortcuts to switch input sources while working in other apps.")
                    .foregroundStyle(.secondary)

                Button("Refresh Input Sources") {
                    manager.refresh()
                }
            }

            Section("Shortcut Assignments") {
                if manager.inputSources.isEmpty {
                    Text("No enabled keyboard input sources were found.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(manager.inputSources) { source in
                        InputSourceRow(source: source, manager: manager)
                    }
                }
            }

            if let statusMessage = manager.statusMessage {
                Section("Status") {
                    Text(statusMessage)
                        .foregroundStyle(.red)
                }
            }
        }
        .frame(minWidth: 820, minHeight: 560)
        .onAppear {
            manager.refresh()
        }
    }
}

private struct InputSourceRow: View {
    let source: InputSourceItem
    @ObservedObject var manager: InputSourceManager

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(source.localizedName)
                        .font(.headline)

                    if manager.isCurrent(source) {
                        Text("Current")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(.green.opacity(0.15), in: Capsule())
                            .foregroundStyle(.green)
                    }
                }

                Text(source.languageSummary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(source.id)
                    .font(.caption.monospaced())
                    .foregroundStyle(.tertiary)
            }

            Spacer(minLength: 24)

            KeyboardShortcuts.Recorder(for: manager.shortcutName(for: source.id), onChange: { shortcut in
                manager.handleShortcutChange(for: source.id, shortcut: shortcut)
            })
            .frame(width: 180)

            Button("Switch") {
                manager.selectInputSource(id: source.id)
            }
            .buttonStyle(.bordered)
            .disabled(manager.isCurrent(source))
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ContentView(manager: InputSourceManager())
}
