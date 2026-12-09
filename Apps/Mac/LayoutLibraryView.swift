import SwiftUI

struct LibraryConflict: Identifiable {
    let mac: LocalLayout
    let phone: LocalLayout
    var id: String { phone.id }
    var newerPlatform: String? {
        guard let a = mac.modifiedAt, let b = phone.modifiedAt, abs(a.timeIntervalSince(b)) > 1 else { return nil }
        return a > b ? "Mac" : "iPhone"
    }
}

extension HostModel {
    func refreshLibrary() {
        guard let store = layoutStore else { return }
        localLayouts = store.catalog.layouts; portable = store.selected; libraryModeID = store.activeModeID
    }
    func selectLibrary(_ id: String) {
        unreadGeneratedLayouts.remove(id)
        do { try layoutStore?.select(id); refreshLibrary(); syncLibrarySelection() }
        catch { profileNotice = error.localizedDescription }
    }
    func createLibrary(_ layout: LocalLayout, aiPrompt: String? = nil) {
        do {
            guard let store = layoutStore else { throw LayoutDocumentError("Local library unavailable.") }
            try store.receive(layout, select: true); refreshLibrary()
            if let aiPrompt {
                beginGeneration(layout, prompt: aiPrompt)
            } else { syncLibrarySelection() }
        }
        catch { profileNotice = error.localizedDescription }
    }
    func saveLibrary(_ value: LocalLayout, base: LocalLayout) {
        guard let store = layoutStore else { return }
        do {
            guard let existing = store.catalog.layouts.first(where: { $0.id == base.id }), existing.editRevision == base.editRevision, existing.document == base.document else { throw LayoutDocumentError("This layout changed. Reload it before saving.") }
            try store.select(base.id)
            if base.isPreset { try store.duplicate(name: value.name + " Copy") }
            try store.edit { $0 = value.document }; refreshLibrary()
            profileNotice = "Saved on Mac."
            syncLibrarySelection()
        } catch { profileNotice = error.localizedDescription }
    }
    func selectLibraryMode(_ id: String) {
        do {
            try layoutStore?.selectMode(id); refreshLibrary()
            if let local = portable, let phone = phoneLayouts[local.id], local.document == phone.document, update.connected {
                sendLayout(LayoutCommand(action: .selectMode, layoutID: phone.id, baseEditRevision: phone.editRevision, activeModeID: id))
            }
        } catch { profileNotice = error.localizedDescription }
    }
    func deleteLibrary(_ id: String) {
        generationTasks.removeValue(forKey: id)?.cancel()
        generatingLayouts.remove(id)
        removeGeneration(id)
        do { try layoutStore?.delete(id); hiddenPhoneLayoutIDs.insert(id); UserDefaults.standard.set(Array(hiddenPhoneLayoutIDs), forKey: "library-hidden-phone-layouts"); refreshLibrary(); profileNotice = "Deleted from this Mac. The iPhone copy is unchanged." }
        catch { profileNotice = error.localizedDescription }
    }
    func syncLibrarySelection() {
        guard update.connected, let layout = portable, !generatingLayouts.contains(layout.id), generationChoices[layout.id] == nil else { return }
        guard !layoutConflicts.contains(where: { $0.mac.id == layout.id || $0.phone.id == layout.id }) else {
            requestedLayoutID = nil; profileNotice = "Choose which version to keep before syncing."; layoutCommandNotice = profileNotice; return
        }
        // Retain the newest selection while an earlier command or catalog fetch finishes.
        requestedLayoutID = layout.id
        guard layoutCommandID == nil else { return }
        if let current = update.layout?.layout, current.id == layout.id, current.document == layout.document {
            requestedLayoutID = nil
            layoutCommandNotice = "Updated on iPhone"
            return
        }
        if let phone = phoneLayouts[layout.id] {
            let action: LayoutCommand.Action = phone.document == layout.document ? .select : .save
            sendLayout(LayoutCommand(action: action, layoutID: phone.id, baseEditRevision: phone.editRevision, document: action == .save ? layout.document : nil))
        } else {
            sendLayout(LayoutCommand(action: .create, layoutID: layout.id, document: layout.document, provenance: layout.provenance))
        }
    }
    func receiveLibrarySnapshot(_ snapshot: DocumentLayoutSnapshot) {
        if let screen = snapshot.screen, screen != libraryScreen {
            libraryScreen = screen
            if let data = try? JSONEncoder().encode(screen) { UserDefaults.standard.set(data, forKey: "library-phone-screen") }
        }
        let ack = snapshot.acknowledgment
        let confirmed = pendingLibraryCommand.flatMap { command in ack?.commandID == command.id ? command : nil }
        if confirmed != nil { pendingLibraryCommand = nil }
        func ingest(_ phone: LocalLayout, accepted: Bool = false) {
            phoneLayouts[phone.id] = phone
            guard !hiddenPhoneLayoutIDs.contains(phone.id) else { return }
            guard let store = layoutStore else { return }
            if phone.isPreset && store.catalog.layouts.contains(where: { $0.isPreset && $0.id != phone.id && $0.document == phone.document }) { return }
            let local = store.catalog.layouts.first { $0.id == phone.id } ?? store.catalog.layouts.first { !$0.isPreset && !phone.isPreset && $0.name.caseInsensitiveCompare(phone.name) == .orderedSame }
            // A save can finish after the user saves another edit. Keep the newer
            // local document; the acknowledged phone revision is the next save base.
            if let local, accepted, let sent = confirmed?.document, local.document != sent { return }
            if let local, local.document != phone.document, !accepted {
                if !layoutConflicts.contains(where: { $0.id == phone.id && $0.mac == local && $0.phone == phone }) {
                    layoutConflicts.removeAll { $0.id == phone.id }
                    layoutConflicts.append(LibraryConflict(mac: local, phone: phone))
                }
                return
            }
            do {
                // Matching content can safely share the phone revision without creating an edit.
                try store.receive(phone, replacing: local?.id)
                refreshLibrary()
            } catch { profileNotice = error.localizedDescription }
        }
        let accepting = confirmed != nil && ack?.error == nil && (confirmed?.action == .save || confirmed?.action == .create)
        // An old telemetry frame must not become a conflict while our save awaits acknowledgment.
        if pendingLibraryCommand?.layoutID != snapshot.layout.id || pendingLibraryCommand?.action != .save {
            ingest(snapshot.layout, accepted: accepting && confirmed?.layoutID == snapshot.layout.id)
        }
        if let fetched = ack?.fetchedLayout { ingest(fetched) }
        if accepting, let id = ack?.layoutID {
            layoutConflicts.removeAll { $0.phone.id == id }
            if confirmed?.action == .save, snapshot.layout.id != id,
               requestedLayoutID == nil || requestedLayoutID == id {
                sendLayout(LayoutCommand(action: .select, layoutID: id, baseEditRevision: ack?.editRevision))
            }
        }
        if let requested = requestedLayoutID, layoutCommandID == nil {
            if (snapshot.layout.id == requested && snapshot.layout.document == portable?.document) || (confirmed?.layoutID == requested && ack?.error != nil) { requestedLayoutID = nil }
            else { selectLibrary(requested); return }
        }
        if layoutCommandID == nil, let summary = snapshot.catalog.first(where: { phoneLayouts[$0.id]?.editRevision != $0.editRevision }) {
            sendLayout(LayoutCommand(action: .fetch, layoutID: summary.id, baseEditRevision: summary.editRevision))
        }
    }
    func resolveLibraryConflict(_ conflict: LibraryConflict, keepMac: Bool) {
        guard let store = layoutStore else { return }
        do {
            guard let current = store.catalog.layouts.first(where: { $0.id == conflict.mac.id }), current == conflict.mac,
                  phoneLayouts[conflict.phone.id] == conflict.phone else { throw LayoutDocumentError("A version changed. Compare the updated copies before continuing.") }
            if keepMac {
                var chosen = conflict.phone
                chosen.document = conflict.mac.document; chosen.modifiedAt = conflict.mac.modifiedAt
                try store.receive(chosen, replacing: conflict.mac.id, select: true)
                layoutConflicts.removeAll { $0.id == conflict.id }; libraryEditorID = UUID(); refreshLibrary(); syncLibrarySelection()
            } else {
                try store.receive(conflict.phone, replacing: conflict.mac.id, select: true)
                layoutConflicts.removeAll { $0.id == conflict.id }; libraryEditorID = UUID(); refreshLibrary(); syncLibrarySelection()
            }
        } catch { profileNotice = error.localizedDescription }
    }
    func keepBothLibraryVersions(_ conflict: LibraryConflict) {
        do {
            if conflict.mac.id == conflict.phone.id {
                let copy = try conflict.mac.duplicate(name: conflict.mac.name + " (Mac copy)")
                try layoutStore?.receive(copy)
            }
            try layoutStore?.receive(conflict.phone)
            layoutConflicts.removeAll { $0.id == conflict.id }; libraryEditorID = UUID(); refreshLibrary(); syncLibrarySelection()
        } catch { profileNotice = error.localizedDescription }
    }
}

struct LayoutLibraryView: View {
    @ObservedObject var model: HostModel
    let create: () -> Void
    let duplicate: (LocalLayout) -> Void
    let delete: (LocalLayout) -> Void
    @State private var isDirty = false
    @State private var notification: String?
    @State private var notificationIsWarning = false
    @State private var lastEditorNotice: String?
    private func showStatus(_ text: String?) {
        guard let text else { return }
        notification = text; notificationIsWarning = false
    }
    private func showEditorNotice(_ text: String?) {
        if let text { notification = text; notificationIsWarning = true }
        else if notificationIsWarning && notification == lastEditorNotice { notification = nil; notificationIsWarning = false }
        lastEditorNotice = text
    }
    @State private var pendingSelection: String?
    @State private var olderChoice: (LibraryConflict, Bool)?
    var body: some View {
        HSplitView {
            VStack(alignment: .leading, spacing: 12) {
                HStack { Text("My layouts").font(.headline); Spacer(); Button(action: create) { Image(systemName: "plus") }.help("New layout") }.padding(.horizontal, 12)
                List(selection: Binding(get: { model.portable?.id }, set: { if let id = $0 { model.unreadGeneratedLayouts.remove(id); if id != model.portable?.id { if isDirty { pendingSelection = id } else { model.selectLibrary(id) } } } })) {
                    ForEach(model.localLayouts) { layout in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(layout.name).font(.headline)
                                Spacer()
                                if model.generatingLayouts.contains(layout.id) { Image(systemName: "sparkles").symbolEffect(.pulse, options: .repeating).accessibilityLabel("Generating layout") }
                                else if model.unreadGeneratedLayouts.contains(layout.id) { Circle().fill(Color.accentColor).frame(width: 8, height: 8).accessibilityLabel("New layout ready") }
                            }
                            Text(layout.isPreset ? "Preset" : layout.effectiveInputType.title).font(.callout).foregroundStyle(.secondary)
                        }.padding(.vertical, 6).tag(layout.id)
                            .simultaneousGesture(TapGesture().onEnded { model.unreadGeneratedLayouts.remove(layout.id) })
                    }
                }.listStyle(.sidebar)
            }.padding(.top, 16).frame(minWidth: 190, idealWidth: 220, maxWidth: 280)
            VStack(alignment: .leading, spacing: 0) {
                if let conflict = model.layoutConflicts.first {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Two versions of “\(conflict.mac.name)”").font(.headline)
                        Text(conflict.newerPlatform.map { "\($0) has the newer edit, based on the saved edit times." } ?? "These edits cannot be reliably ordered.")
                        Text("Mac: \(date(conflict.mac.modifiedAt)) · iPhone: \(date(conflict.phone.modifiedAt))").font(.callout).foregroundStyle(.secondary)
                        HStack {
                            Button("Keep Mac version") { choose(conflict, mac: true) }
                            Button("Keep iPhone version") { choose(conflict, mac: false) }
                            Button("Keep both") { model.keepBothLibraryVersions(conflict) }
                        }.disabled(model.layoutCommandID != nil)
                    }.padding(16).frame(maxWidth: .infinity, alignment: .leading).background(.orange.opacity(0.12))
                }
                if let layout = model.portable, let choices = model.generationChoices[layout.id] {
                    GenerationMarketplaceChoices(model: model, layoutID: layout.id, job: choices)
                } else if let layout = model.portable, model.generatingLayouts.contains(layout.id) {
                    VStack(spacing: 20) {
                        Image(systemName: "sparkles").font(.system(size: 48)).foregroundStyle(Color.accentColor).symbolEffect(.pulse, options: .repeating)
                        Text(model.importingGeneratedLayouts.contains(layout.id) ? "Adding marketplace layout…" : "Finding or creating a suitable layout for you…").font(.title2)
                        Text(model.aiPreviewRequests[layout.id] ?? "").foregroundStyle(.secondary)
                        Text("You can use other layouts while this finishes.").font(.callout).foregroundStyle(.secondary)
                    }.padding(32).frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let layout = model.portable {
                    if let error = model.generationErrors[layout.id] {
                        VStack(alignment: .leading) {
                            Text(error).foregroundStyle(.orange)
                            if model.canResumeGeneration(layout.id) { Button("Check generation status") { model.resumeGenerations() } }
                        }.padding(16)
                    }
                    HStack {
                        Spacer()
                        Button("Duplicate") { duplicate(layout) }
                        Button("Delete…", role: .destructive) { delete(layout) }.disabled(layout.isPreset)
                        if model.update.connected && model.requestedLayoutID != nil {
                            ProgressView().controlSize(.small).help("Updating iPhone…")
                        }
                    }.padding(16)
                    Text(notification ?? "Saved on Mac.")
                        .font(.callout)
                        .foregroundStyle(notificationIsWarning ? Color.orange : Color.secondary)
                        .lineLimit(1).truncationMode(.tail)
                        .frame(maxWidth: .infinity, minHeight: 20, maxHeight: 20, alignment: .leading)
                        .help(notification ?? "Saved on Mac.")
                        .padding(.horizontal, 16)
                    LayoutEditor(layout: layout, embedded: true, modeID: model.libraryModeID, screen: model.libraryScreen, selectMode: model.selectLibraryMode, dirtyChanged: { isDirty = $0 }, noticeChanged: showEditorNotice) { edited, base in
                        model.saveLibrary(edited, base: base)
                    }.id(layout.id + model.libraryEditorID.uuidString)
                } else { ContentUnavailableView("Local library unavailable", systemImage: "exclamationmark.triangle", description: Text(model.profileNotice ?? "Saved data could not be opened.")) }
            }.frame(minWidth: 500)
        }
        .onReceive(model.$profileNotice) { showStatus($0) }
        .onReceive(model.$layoutCommandNotice) { showStatus($0) }
        .onChange(of: model.portable?.id) { _, _ in
            notification = nil; notificationIsWarning = false; lastEditorNotice = nil
        }
        .confirmationDialog("Discard unsaved layout edits?", isPresented: Binding(get: { pendingSelection != nil }, set: { if !$0 { pendingSelection = nil } }), titleVisibility: .visible) {
            Button("Discard edits", role: .destructive) { if let id = pendingSelection { model.selectLibrary(id) }; pendingSelection = nil; isDirty = false }
        }
        .confirmationDialog("Keep the older version?", isPresented: Binding(get: { olderChoice != nil }, set: { if !$0 { olderChoice = nil } }), titleVisibility: .visible) {
            if let choice = olderChoice { Button("Replace newer version", role: .destructive) { model.resolveLibraryConflict(choice.0, keepMac: choice.1); olderChoice = nil } }
        } message: { Text("This replaces the newer edits. Choose Keep both if you want to preserve both versions.") }
    }
    private func choose(_ conflict: LibraryConflict, mac: Bool) {
        if let newer = conflict.newerPlatform, (mac ? "Mac" : "iPhone") != newer { olderChoice = (conflict, mac) }
        else { model.resolveLibraryConflict(conflict, keepMac: mac) }
    }
    private func date(_ value: Date?) -> String { value?.formatted(date: .abbreviated, time: .shortened) ?? "Edit time unavailable" }
}


extension HostModel {
    private var pendingGenerations: [String: PendingLayoutGeneration] {
        get {
            guard let data = UserDefaults.standard.data(forKey: "pending-ai-generations") else { return [:] }
            return (try? JSONDecoder().decode([String: PendingLayoutGeneration].self, from: data)) ?? [:]
        }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: "pending-ai-generations") }
    }
    func canResumeGeneration(_ id: String) -> Bool { pendingGenerations[id] != nil }
    fileprivate func removeGeneration(_ id: String) {
        matchingStarted[id] = nil
        generationChoices[id] = nil
        var jobs = pendingGenerations; jobs.removeValue(forKey: id); pendingGenerations = jobs
    }
    func decideGeneration(_ id: String, candidate: LayoutGenerationCandidate?, shareFeedback: Bool = false) {
        guard generationTasks[id] == nil, let choices = generationChoices[id],
              let stored = pendingGenerations[id], stored.decision == nil else { return }
        if let candidate, !(choices.candidates ?? []).contains(candidate) { return }
        generationTasks[id] = Task { @MainActor [weak self] in
            guard let self else { return }
            var resume = false
            defer {
                self.generationTasks[id] = nil
                if resume { self.resumeGenerations() }
            }
            do {
                guard try await MarketplaceAuth.shared.identity() == stored.identity else {
                    throw MarketplaceAuthError("Sign in to the account that started this generation.", requiresSignIn: true)
                }
                try Task.checkCancellation()
                guard var pending = self.pendingGenerations[id], pending.requestID == stored.requestID else { return }
                pending.decision = LayoutGenerationDecision(candidate: candidate, shareFeedback: shareFeedback)
                var jobs = self.pendingGenerations; jobs[id] = pending; self.pendingGenerations = jobs
                self.generationChoices[id] = nil
                if candidate != nil { self.importingGeneratedLayouts.insert(id) }
                resume = true
            } catch { self.generationErrors[id] = error.localizedDescription }
        }
    }
    func inspectGenerationCandidate(_ id: String, candidate: LayoutGenerationCandidate) async throws -> LocalLayout {
        guard let pending = pendingGenerations[id],
              (generationChoices[id]?.candidates ?? []).contains(candidate),
              try await MarketplaceAuth.shared.identity() == pending.identity else {
            throw MarketplaceAuthError("Sign in to the account that started this request.", requiresSignIn: true)
        }
        let preview = try await MarketplaceAPI(baseURL: pending.endpoint).inspectGenerationCandidate(candidate)
        guard try await MarketplaceAuth.shared.identity() == pending.identity else { throw CancellationError() }
        return preview
    }
    func beginGeneration(_ layout: LocalLayout, prompt: String) {
        generatingLayouts.insert(layout.id)
        Task { @MainActor in
            do {
                guard let identity = try await MarketplaceAuth.shared.identity() else { throw MarketplaceAuthError("Sign in before creating an AI layout.", requiresSignIn: true) }
                guard localLayouts.contains(where: { $0.id == layout.id }) else { generatingLayouts.remove(layout.id); return }
                let endpoint = MarketplaceConfiguration.endpoint()
                let pending = PendingLayoutGeneration(layout: layout, requestID: UUID(), prompt: prompt, endpoint: endpoint, identity: identity)
                var jobs = pendingGenerations; jobs[layout.id] = pending; pendingGenerations = jobs
                matchingStarted[layout.id] = ProcessInfo.processInfo.systemUptime
                resumeGenerations()
            } catch { generatingLayouts.remove(layout.id); generationErrors[layout.id] = error.localizedDescription }
        }
    }
    func resumeGenerations() {
        for (id, stored) in pendingGenerations where generationTasks[id] == nil {
            guard localLayouts.contains(where: { $0.id == id }) else { removeGeneration(id); continue }
            generationChoices[id] = nil
            generatingLayouts.insert(id); generationErrors[id] = nil; aiPreviewRequests[id] = stored.prompt
            generationTasks[id] = Task { @MainActor [weak self] in
                guard let self else { return }
                var pending = stored
                if stored.decision?.action == "choose" { self.importingGeneratedLayouts.insert(id) }
                defer { self.generationTasks[id] = nil; self.generatingLayouts.remove(id); self.importingGeneratedLayouts.remove(id) }
                do {
                    guard try await MarketplaceAuth.shared.identity() == pending.identity else { throw MarketplaceAuthError("Sign in to the account that started this generation.", requiresSignIn: true) }
                    let api = try MarketplaceAPI(baseURL: pending.endpoint)
                    // PUT reuses a persisted UUID and identical payload: safe even if the first response was lost.
                    var job = try await api.generate(id: pending.requestID, prompt: pending.prompt, document: pending.layout.document)
                    try Task.checkCancellation()
                    guard try await MarketplaceAuth.shared.identity() == pending.identity else { throw MarketplaceAuthError("Sign in to the account that started this generation.", requiresSignIn: true) }
                    if job.status == "marketplace", let decision = pending.decision {
                        do { job = try await api.decideGeneration(id: pending.requestID, decision: decision) }
                        catch let conflict as MarketplaceAuthError where conflict.statusCode == 409 || conflict.statusCode == 429 {
                            // The server may have rejected a limit or stale candidate, or accepted another decision.
                            // Read its authoritative state; allow a new decision only if still waiting.
                            try Task.checkCancellation()
                            pending.decision = nil
                            var jobs = self.pendingGenerations; jobs[id] = pending; self.pendingGenerations = jobs
                            job = try await api.generation(id: pending.requestID)
                            if job.status == "marketplace" { self.generationErrors[id] = conflict.localizedDescription }
                        }
                    }
                    for poll in 0..<184 {
                        try Task.checkCancellation()
                        guard try await MarketplaceAuth.shared.identity() == pending.identity else { throw MarketplaceAuthError("Sign in to the account that started this generation.", requiresSignIn: true) }
                        if job.status == "marketplace" {
                            if let start = self.matchingStarted.removeValue(forKey: id) {
                                UsageDiagnostics.shared.record(.matchingTime, milliseconds: (ProcessInfo.processInfo.systemUptime - start) * 1000)
                            }
                            self.generationChoices[id] = job
                            return // No polling while a suitability decision is needed.
                        }
                        if job.status == "failed" {
                            self.removeGeneration(id)
                            throw MarketplaceAuthError(job.error ?? "Generation failed. Your starter layout is unchanged.")
                        }
                        if job.status == "succeeded" {
                            guard let document = job.document, let store = self.layoutStore,
                                  var local = store.catalog.layouts.first(where: { $0.id == id }) else { self.removeGeneration(id); return }
                            try document.validate()
                            let provenance = job.result_source == "marketplace" ? pending.decision?.provenance : nil
                            // Never overwrite edits made while the app was offline or the request was pending.
                            if local.document == pending.layout.document && local.editRevision == pending.layout.editRevision {
                                try local.edit(baseRevision: local.editRevision) { $0 = document }
                                local.provenance = provenance
                                try store.receive(local)
                                self.unreadGeneratedLayouts.insert(id)
                            } else {
                                let copy = LocalLayout(document: document, provenance: provenance)
                                try store.receive(copy)
                                self.unreadGeneratedLayouts.insert(copy.id)
                            }
                            self.removeGeneration(id); self.aiPreviewRequests[id] = nil
                            self.refreshLibrary()
                            if self.portable?.id == id { self.libraryEditorID = UUID() }
                            self.profileNotice = job.result_source == "marketplace" ? "Marketplace layout added to your library." : "Generated layout added to your library."
                            // Only the selected result follows the current editor to the phone.
                            // Output remains paused while the Mac editor is open.
                            self.generatingLayouts.remove(id)
                            if self.portable?.id == id { self.syncLibrarySelection() }
                            return
                        }
                        guard ["queued", "running"].contains(job.status) else { throw MarketplaceAuthError("Unexpected generation status.") }
                        try await Task.sleep(for: .seconds(poll < 5 ? 1 : 3))
                        job = try await api.generation(id: pending.requestID)
                    }
                    throw MarketplaceAuthError("Generation is taking longer than expected. Check its status again later.")
                } catch is CancellationError { }
                catch {
                    if (error as? MarketplaceAuthError)?.statusCode == 410 { self.removeGeneration(id) }
                    self.generationErrors[id] = error.localizedDescription
                }
            }
        }
    }
}

struct GenerationMarketplaceChoices: View {
    @ObservedObject var model: HostModel
    let layoutID: String
    let job: LayoutGeneration
    var onDecision: () -> Void = {}
    @State private var page = 0
    @State private var previews: [String: LocalLayout] = [:]
    @State private var previewErrors: [String: String] = [:]
    @State private var retry = 0
    @AppStorage("ai-matching-prompt-sharing-v1") private var shareFeedback = false
    @State private var shownPages: Set<Int> = []
    @State private var feedbackAvailable = false
    // Keep the service's suggestion order, and never show more than three offers.
    private var candidates: [LayoutGenerationCandidate] { Array((job.candidates ?? []).prefix(3)) }
    private var candidate: LayoutGenerationCandidate? { candidates.indices.contains(page) ? candidates[page] : nil }
    private var busy: Bool { model.generationTasks[layoutID] != nil }
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(candidate == nil ? "Need something different?" : "A layout that might fit").font(.title2.bold())
                Spacer()
                Text("\(min(page, candidates.count) + 1) of \(candidates.count + 1)")
                    .font(.callout.monospacedDigit()).foregroundStyle(.secondary)
            }
            if let candidate {
                Text(candidate.title).font(.headline).lineLimit(2)
                GeometryReader { geometry in
                    if let preview = previews[candidate.id] {
                        let ratio = (model.libraryScreen?.width ?? 912) / (model.libraryScreen?.height ?? 420)
                        let previewWidth = min(geometry.size.width, max(1, geometry.size.height - 36) * ratio)
                        SubmissionLayoutPreview(layout: preview, screen: model.libraryScreen)
                            .frame(width: previewWidth)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if let error = previewErrors[candidate.id] {
                        VStack(spacing: 12) {
                            Text(error).foregroundStyle(.orange).lineLimit(4)
                            Button("Retry preview") { retry += 1 }
                        }.frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ProgressView("Loading layout…").frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                Text("Marketplace layout · Ready to use").font(.callout).foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 20) {
                    Text("None of these layouts fit your request?").font(.headline)
                    Text("AI can create a new layout for you. You can also go back and choose a marketplace layout.").foregroundStyle(.secondary)

                }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            }
            if let error = model.generationErrors[layoutID] { Text(error).foregroundStyle(.orange).lineLimit(2) }
            Divider()
            HStack(spacing: 12) {
                Button("Previous") { page = max(0, page - 1) }.disabled(page == 0 || busy)
                Spacer()
                if let candidate {
                    Button("Use this layout") {
                        UsageDiagnostics.shared.record([.matchAccepted1, .matchAccepted2, .matchAccepted3][page])
                        model.decideGeneration(layoutID, candidate: candidate)
                        onDecision()
                    }.disabled(previews[candidate.id] == nil || busy)
                        .buttonStyle(PadActionStyle(prominent: true))
                    Button("Next") {
                        UsageDiagnostics.shared.record([.matchSkipped1, .matchSkipped2, .matchSkipped3][page])
                        page = min(candidates.count, page + 1)
                    }.disabled(busy)
                } else {
                    Button("None fit — generate my layout") {
                        UsageDiagnostics.shared.record(.matchDeclined)
                        model.decideGeneration(layoutID, candidate: nil, shareFeedback: shareFeedback && feedbackAvailable)
                        onDecision()
                    }.disabled(busy).buttonStyle(PadActionStyle(prominent: true))
                }
            }
        }.padding(24)
        .task(id: "\(candidate?.id ?? "final")-\(retry)") {
            guard let candidate else { return }
            if shownPages.insert(page).inserted {
                UsageDiagnostics.shared.record([.matchShown1, .matchShown2, .matchShown3][page])
            }
            guard previews[candidate.id] == nil else { return }
            previewErrors[candidate.id] = nil
            do {
                let loaded = try await model.inspectGenerationCandidate(layoutID, candidate: candidate)
                guard !Task.isCancelled else { return }
                previews[candidate.id] = loaded
            } catch {
                guard !Task.isCancelled else { return }
                previewErrors[candidate.id] = error.localizedDescription
            }
        }
        .task {
            let endpoint = MarketplaceConfiguration.endpoint()
            feedbackAvailable = (try? await MarketplaceAPI(baseURL: endpoint).generationFeedbackAvailable()) == true
        }
    }
}

struct GenerationStartView: View {
    @ObservedObject var model: HostModel
    let layoutID: String
    let continueInBackground: () -> Void
    let decided: () -> Void
    var body: some View {
        Group {
            if let choices = model.generationChoices[layoutID] {
                GenerationMarketplaceChoices(model: model, layoutID: layoutID, job: choices, onDecision: decided)
            } else {
                VStack(spacing: 18) {
                    ProgressView()
                    Text("Finding a layout for you…").font(.title2.bold())
                    Text("We’ll check the marketplace before creating something new.").foregroundStyle(.secondary)
                    Button("Continue in background", action: continueInBackground)
                }.padding(32)
            }
        }.frame(width: 660, height: model.generationChoices[layoutID] == nil ? 220 : 580)
        .task {
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled, model.generationChoices[layoutID] == nil else { return }
            continueInBackground()
        }
    }
}
