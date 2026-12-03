import SwiftUI

struct InvitationComposer: View {
    let beat: BeatOption
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var draft = InvitationDraft()
    @State private var saving = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Today, I’m open to \(beat.label.lowercased())") {
                    TextField("A quiet coffee, no small talk required", text: $draft.title, axis: .vertical)
                    TextField("What would you like to share?", text: $draft.body, axis: .vertical)
                        .lineLimit(4...8)
                    Text("\(draft.title.unicodeScalars.count)/100 · \(draft.body.unicodeScalars.count)/600")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section {
                    ForEach(InvitationComfort.all, id: \.self) { comfort in
                        Toggle(comfort, isOn: Binding(
                            get: { draft.comforts.contains(comfort) },
                            set: { if $0 { draft.comforts.insert(comfort) } else { draft.comforts.remove(comfort) } }
                        ))
                    }
                } header: { Text("What makes connection comfortable? Optional") } footer: { Text("Preferences, not labels. Share only what feels useful. No diagnosis needed.") }
                Section {
                    Text("Your invitation lasts 24 hours. Publishing replaces your previous invitation. A reply is a request; a conversation opens only when you accept.")
                    Text("Keep exact addresses and contact details private. Agree on a public place after connecting.")
                }
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle("Make an invitation")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(saving)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.disabled(saving) }
                ToolbarItem(placement: .confirmationAction) {
                    Button(saving ? "Publishing…" : "Publish") { Task { await publish() } }
                        .disabled(saving || !draft.isValid)
                }
            }
        }
    }

    private func publish() async {
        saving = true
        defer { saving = false }
        do {
            try await InvitationRepository().publish(beat: beat, draft: draft)
            await onSaved()
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
