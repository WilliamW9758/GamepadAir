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
    @State private var showAISignIn = false
    @State private var awaitingAISignIn = false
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
                HStack {
                    Toggle(isOn: Binding(get: { useAI }, set: { enabled in
                        if enabled { requestAI() } else { useAI = false }
                    })) { Label("Start with AI help", systemImage: "sparkles") }
                        .toggleStyle(.switch).disabled(checkingAI || !aiAvailable)
                    ZStack {
                        if checkingAI { ProgressView().controlSize(.small) }
                        else if !aiAvailable {
                            Image(systemName: "info.circle").foregroundStyle(.secondary)
                                .accessibilityLabel("AI unavailable")
                        }
                    }.frame(width: 22, height: 22)
                }
                .help(checkingAI ? "Checking whether AI creation is enabled…" : aiAvailable ? "Create a layout with AI help." : availabilityError ?? "AI layout creation is temporarily unavailable.")
                if awaitingAISignIn {
                    Button(account.busy ? "Signing in…" : "Sign in to use AI") { showAISignIn = true }
                        .disabled(account.busy)
                }
                if let notice = account.notice, awaitingAISignIn {
                    Text(notice).font(.callout).foregroundStyle(.secondary)
                }
                if useAI {
                    TextField("What game and scenario? E.g. chess with point-and-click controls…", text: $prompt, axis: .vertical)
                        .lineLimit(3...5).textFieldStyle(.roundedBorder)
                    Text("Shares your description and starter layout with Gamepad Air and its third-party AI provider.").font(.callout).foregroundStyle(.secondary)
                    Link("Privacy", destination: URL(string: "https://github.com/WilliamW9758/GamepadAir/blob/main/docs/PRIVACY.md")!)
                        .buttonStyle(.plain).font(.callout).foregroundStyle(.blue)
                    if account.identity == nil { Button("Sign in with Apple") { showAISignIn = true } }
                    if let notice = account.notice { Text(notice).font(.callout).foregroundStyle(.secondary) }
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
            HStack {
                Button("Cancel") { dismiss() }
                Spacer()
                Button(useAI ? "Agree & Create" : "Create") {
                    do {
                        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        let document = try source?.document.converted(to: type, name: title) ?? LayoutDocument.starter(name: title, style: style, input: type)
                        create(LocalLayout(document: document, provenance: source?.provenance), useAI ? prompt.trimmingCharacters(in: .whitespacesAndNewlines) : nil)
                    } catch { self.error = error.localizedDescription }
                }.disabled(awaitingAISignIn || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (useAI && (!aiAvailable || checkingAI || account.identity == nil || prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || prompt.count > 2000)))
            }
        }.padding(24).frame(width: 420).buttonStyle(PadActionStyle()).modifier(UsernamePrompt(account: account))
        .alert("Sign in to use AI?", isPresented: $showAISignIn) {
            Button("Cancel", role: .cancel) { awaitingAISignIn = false }
            Button("Continue with Apple") { awaitingAISignIn = true; account.signIn() }
        } message: {
            Text("AI layout creation requires Sign in with Apple using your Apple ID. It is free, with usage limits. You won’t be charged. Would you like to continue?")
        }
        .onChange(of: account.identity) { _, identity in
            if identity != nil, awaitingAISignIn {
                awaitingAISignIn = false
                useAI = aiAvailable
            }
        }
        .task {
            guard source == nil else { checkingAI = false; return }
            account.identity = try? await MarketplaceAuth.shared.identity()
            repeat {
                await refreshAvailability()
                do { try await Task.sleep(for: .seconds(60)) } catch { return }
            } while !Task.isCancelled
        }
    }

    private func requestAI() {
        guard aiAvailable else { return }
        if account.identity == nil { showAISignIn = true }
        else { useAI = true }
    }

    private func refreshAvailability() async {
        do {
            let available = try await account.api.generationAvailable()
            guard !Task.isCancelled else { return }
            aiAvailable = available
            availabilityError = available ? nil : "AI layout creation is temporarily unavailable. You can still create a layout manually or browse the marketplace."
            checkingAI = false
            if !initializedAI {
                initializedAI = true
                if startWithAI && available { requestAI() }
            }
            // Preserve AI intent during outages; Create stays disabled until service recovers.
        } catch {
            guard !Task.isCancelled else { return }
            availabilityError = "AI is unavailable: " + error.localizedDescription
            aiAvailable = false; checkingAI = false
            // Keep the typed request so a temporary outage does not erase it.
        }
    }
}
