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
    @State private var restoringSession = true
    @State private var requestedWhileRestoring = false
    @State private var availabilityRequest = UUID()
    @StateObject private var account = MarketplaceAccountModel()
    @State private var prompt = ""
    @State private var creating = false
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
                        if enabled { requestAI() } else { useAI = false; requestedWhileRestoring = false }
                    })) { Label("Start with AI help", systemImage: "sparkles") }
                        .toggleStyle(.switch).disabled(account.busy)
                    AIInformationButton(message: aiExplanation) { Task { await refreshAvailability() } }
                }
                if checkingAI { ProgressView("Checking AI availability…").controlSize(.small) }
                else if !aiAvailable {
                    Text(availabilityError ?? "AI is temporarily unavailable.").font(.callout).foregroundStyle(.secondary)
                    Button("Try again") { Task { await refreshAvailability() } }
                }
                if restoringSession && useAI { ProgressView("Checking saved sign-in…").controlSize(.small) }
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
                    Text("Shares your layout name, input type, and description with Gamepad Air and its third-party AI provider.").font(.callout).foregroundStyle(.secondary)
                    Link("Privacy", destination: URL(string: "https://github.com/WilliamW9758/GamepadAir/blob/main/docs/PRIVACY.md")!)
                        .buttonStyle(.plain).font(.callout).foregroundStyle(.blue)
                    if account.identity == nil && !restoringSession { Button("Sign in with Apple") { showAISignIn = true }.disabled(account.busy) }
                    if let notice = account.notice { Text(notice).font(.callout).foregroundStyle(.secondary) }
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
            if creating { ProgressView("Checking sign-in…").controlSize(.small) }
            HStack {
                Button("Cancel") { dismiss() }.disabled(account.busy)
                Spacer()
                Button(useAI ? "Agree & Create" : "Create") {
                    Task { await submitCreation() }
                }.disabled(!creationGate.canCreate(name: name, prompt: prompt, useAI: useAI))
            }
        }.padding(24).frame(width: 420).buttonStyle(PadActionStyle()).disabled(creating).modifier(UsernamePrompt(account: account))
        .interactiveDismissDisabled(account.busy || creating)
        .alert("Sign in to use AI?", isPresented: $showAISignIn) {
            Button("Cancel", role: .cancel) { awaitingAISignIn = false }
            Button("Continue with Apple") { awaitingAISignIn = true; account.signIn() }
        } message: {
            Text("AI layout creation requires Sign in with Apple using your Apple ID. It is free, with usage limits. You won’t be charged. Would you like to continue?")
        }
        .onChange(of: account.busy) { _, busy in
            if !busy, awaitingAISignIn {
                awaitingAISignIn = false
                Task { await refreshAvailability() }
            }
        }
        .task {
            guard source == nil else { checkingAI = false; return }
            if startWithAI && !initializedAI {
                initializedAI = true; useAI = true; requestedWhileRestoring = true
            }
            await restoreSession()
            repeat {
                await refreshAvailability()
                do { try await Task.sleep(for: .seconds(60)) } catch { return }
                await restoreSession()
            } while !Task.isCancelled
        }
    }

    private var creationGate: LayoutCreationGate {
        var gate = LayoutCreationGate()
        gate.signedIn = account.identity != nil; gate.serviceAvailable = aiAvailable
        gate.checkingService = checkingAI; gate.checkingSession = restoringSession
        gate.busy = creating || account.busy || awaitingAISignIn
        return gate
    }
    private func submitCreation() async {
        guard !creating else { return }
        creating = true; error = nil
        defer { creating = false }
        do {
            if useAI {
                account.identity = try await MarketplaceAuth.shared.restoredIdentity()
                guard account.identity != nil else { showAISignIn = true; return }
            }
            let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
            let document = try source?.document.converted(to: type, name: title) ?? LayoutDocument.starter(name: title, style: style, input: type)
            create(LocalLayout(document: document, provenance: source?.provenance), useAI ? prompt.trimmingCharacters(in: .whitespacesAndNewlines) : nil)
        } catch {
            self.error = error.localizedDescription
            if (error as? MarketplaceAuthError)?.requiresSignIn == true {
                account.identity = nil; showAISignIn = true
            }
        }
    }

    private var aiExplanation: String {
        if checkingAI { return "Checking the AI service. You can still select AI and sign in while this finishes." }
        return availabilityError ?? "AI requires Apple sign-in. Describe your game to inspect community layouts or create a private AI draft. Nothing is sent for generation until you select Agree & Create."
    }
    private func requestAI() {
        useAI = true
        if restoringSession { requestedWhileRestoring = true; return }
        if creationGate.entryAction == .signIn { showAISignIn = true }
    }
    private func restoreSession() async {
        guard !account.busy else { return }
        restoringSession = true
        defer {
            restoringSession = false
            if requestedWhileRestoring && useAI { requestedWhileRestoring = false; requestAI() }
        }
        do { account.identity = try await MarketplaceAuth.shared.restoredIdentity() }
        catch {
            guard !Task.isCancelled else { return }
            account.identity = nil; account.notice = error.localizedDescription
        }
    }

    private func refreshAvailability() async {
        let request = UUID(); availabilityRequest = request
        checkingAI = true
        do {
            let available = try await account.api.generationAvailable()
            guard !Task.isCancelled, availabilityRequest == request else { return }
            aiAvailable = available
            availabilityError = available ? nil : "AI layout creation is temporarily unavailable. You can still create a layout manually or browse the marketplace."
            checkingAI = false
            // Preserve AI intent during outages; Create stays disabled until service recovers.
        } catch {
            guard !Task.isCancelled, availabilityRequest == request else { return }
            availabilityError = "Could not reach the AI service at \(account.endpoint). " + error.localizedDescription
            aiAvailable = false; checkingAI = false
            // Keep the typed request so a temporary outage does not erase it.
        }
    }
}


struct AIInformationButton: View {
    let message: String
    let retry: () -> Void
    @State private var showing = false
    var body: some View {
        Button { showing.toggle() } label: { Image(systemName: "info.circle").frame(width: 28, height: 28).contentShape(Rectangle()) }
            .buttonStyle(.plain).help(message).accessibilityLabel("About AI assistance")
            .popover(isPresented: $showing) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("AI assistance").font(.headline)
                    Text(message).fixedSize(horizontal: false, vertical: true)
                    HStack { Button("Check again") { retry() }; Spacer(); Button("Done") { showing = false } }
                }.padding(18).frame(width: 320)
            }
    }
}
