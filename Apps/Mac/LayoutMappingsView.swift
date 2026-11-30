import SwiftUI

struct LayoutCreationView: View {
    @Binding var name: String
    @Binding var type: LayoutInputType
    @Binding var source: LocalLayout?
    let style: PadStyle
    var startWithAI = false
    let create: (LocalLayout, String?) -> Void
    @State private var useAI = false
    @State private var aiAvailable = false
    @State private var checkingAI = true
    @State private var availabilityError: String?
    @State private var capabilityRequest = 0
    @State private var initializedAI = false
    @StateObject private var account = MarketplaceAccountModel()
    @State private var prompt = ""
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(source == nil ? "New layout" : "Duplicate layout").font(.title2)
            TextField("Layout name", text: $name)
            Picker("Input type", selection: $type) {
                ForEach(LayoutInputType.allCases) { Text($0.title).tag($0) }
            }
            if let source, source.effectiveInputType != type {
                Text("Compatible inputs carry over. Red controls need a mapping before they can send input.").foregroundStyle(.secondary)
            }
            if source == nil {
                Toggle(isOn: $useAI) { Label("Start with AI help", systemImage: "sparkles") }
                    .toggleStyle(.switch).disabled(checkingAI || !aiAvailable)
                if checkingAI {
                    ProgressView("Checking AI availability…").controlSize(.small)
                } else if !aiAvailable {
                    Text(availabilityError ?? "AI generation is not available on this server yet.").font(.callout).foregroundStyle(.secondary)
                    Button("Check again") { capabilityRequest += 1 }
                }
                if useAI {
                    TextField("What game and scenario? For example, Valheim building with quick access to tools…", text: $prompt, axis: .vertical)
                        .lineLimit(3...5).textFieldStyle(.roundedBorder)
                    Text("Creating an AI-assisted layout sends your description and starter layout to our service and a third-party AI provider. Review its mappings before playing.").font(.callout).foregroundStyle(.secondary)
                    Link("AI data sharing and privacy", destination: URL(string: "https://github.com/WilliamW9758/GamepadAir/blob/main/docs/PRIVACY.md")!)
                    if account.identity == nil { Button("Sign in with Apple") { account.signIn() } }
                    if let notice = account.notice { Text(notice).font(.callout).foregroundStyle(.secondary) }
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
            HStack {
                Button("Cancel") { dismiss() }
                Spacer()
                Button("Create") {
                    do {
                        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        let document = try source?.document.converted(to: type, name: title) ?? LayoutDocument.starter(name: title, style: style, input: type)
                        create(LocalLayout(document: document, provenance: source?.provenance), useAI ? prompt.trimmingCharacters(in: .whitespacesAndNewlines) : nil)
                    } catch { self.error = error.localizedDescription }
                }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (useAI && (!aiAvailable || checkingAI || account.identity == nil || prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || prompt.count > 2000)))
            }
        }.padding(24).frame(width: 420).buttonStyle(PadActionStyle()).modifier(UsernamePrompt(account: account)).task(id: capabilityRequest) {
            guard source == nil else { checkingAI = false; return }
            checkingAI = true; availabilityError = nil
            account.identity = try? await MarketplaceAuth.shared.identity()
            do {
                let available = try await account.api.generationAvailable()
                guard !Task.isCancelled else { return }
                aiAvailable = available
                if !initializedAI { useAI = startWithAI && available; initializedAI = true }
                if !available { useAI = false }
                checkingAI = false
            } catch {
                guard !Task.isCancelled else { return }
                availabilityError = "Could not check AI availability. " + error.localizedDescription
                aiAvailable = false; useAI = false; checkingAI = false
            }
        }
    }
}
