import Foundation
import SwiftUI
import FamilyControls

@main
@MainActor
struct FocusPetApp: App {
    @StateObject private var model = FocusViewModel()

    var body: some Scene {
        WindowGroup {
            FocusHomeView(model: model)
        }
    }
}

@MainActor
struct FocusHomeView: View {
    @ObservedObject var model: FocusViewModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var showActivityPicker = false
    @State private var showReset = false

    private let accent = Color(uiColor: FoxArtwork.forest)
    private let paper = Color(uiColor: FoxArtwork.parchment)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    hero
                    if let session = model.session {
                        activeSession(session)
                    } else {
                        setup
                    }
                    if let error = model.error {
                        HStack(alignment: .top) {
                            Image(systemName: "exclamationmark.circle")
                            Text(error).font(.footnote).fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            Button("Dismiss", action: model.dismissError).font(.caption)
                        }
                        .padding(12)
                        .background(Color.orange.opacity(0.13), in: RoundedRectangle(cornerRadius: 16))
                    }
                    privacy
                }
                .padding(20)
                .frame(maxWidth: 520)
            }
            .navigationTitle("FocusPet")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color(uiColor: .systemGroupedBackground))
            .tint(accent)
            .familyActivityPicker(isPresented: $showActivityPicker, selection: $model.selection)
            .onChange(of: showActivityPicker) { _, shown in
                if !shown { model.saveSelection() }
            }
            .confirmationDialog("Reset local FocusPet data?", isPresented: $showReset, titleVisibility: .visible) {
                Button("Reset and stop monitoring", role: .destructive, action: model.reset)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This clears your selected apps, active session and private next-action note. It does not change other Screen Time rules.")
            }
            .task(id: scenePhase) {
                guard scenePhase == .active else { return }
                model.refresh()
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 2_000_000_000)
                    if Task.isCancelled { break }
                    if model.session != nil && !showActivityPicker && !model.busy { model.refresh() }
                }
            }
        }
    }

    private var hero: some View {
        HStack(spacing: 16) {
            Image(uiImage: FoxArtwork.image())
                .resizable()
                .scaledToFit()
                .frame(width: 92, height: 92)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(model.session == nil ? "Make room for focus." : "One step at a time.")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(accent)
                Text(model.session == nil ? "A gentle nudge when you reach the app-use limit you choose." : "Your plan is active. You can finish or rest whenever you need.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .background(paper, in: RoundedRectangle(cornerRadius: 24))
    }

    private var setup: some View {
        VStack(alignment: .leading, spacing: 16) {
            section("Screen Time", icon: "hourglass") {
                HStack {
                    Label(model.authorized ? "Access granted" : "Access needed",
                          systemImage: model.authorized ? "checkmark.circle.fill" : "lock")
                        .font(.subheadline)
                        .foregroundStyle(model.authorized ? accent : .secondary)
                    Spacer()
                    if !model.authorized {
                        Button("Allow access") { Task { await model.authorize() } }
                            .buttonStyle(.borderedProminent)
                            .disabled(model.busy)
                    }
                }
                Text("You authorize access for your own device. You can revoke it in iOS Settings.")
                    .font(.footnote).foregroundStyle(.secondary)
            }

            section("Choose your distractions", icon: "apps.iphone") {
                Button {
                    showActivityPicker = true
                } label: {
                    HStack {
                        Text(model.selectionCount == 0 ? "Choose apps and websites" : "\(model.selectionCount) selected")
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                    }
                }
                .buttonStyle(.bordered)
                .disabled(!model.authorized || model.busy)
                Text("Pick individual apps such as Instagram or YouTube. Broad categories are not supported in this first version.")
                    .font(.footnote).foregroundStyle(.secondary)
                if !model.selection.categoryTokens.isEmpty {
                    Text("Remove whole categories from the selection to continue.").font(.footnote).foregroundStyle(.orange)
                }
            }

            section("Your focus plan", icon: "timer") {
                Stepper(value: $model.duration, in: 15...180, step: 5) {
                    HStack { Text("Focus period"); Spacer(); Text("\(model.duration) min").monospacedDigit() }
                }
                .onChange(of: model.duration) { _, value in model.budget = min(model.budget, value - 1) }
                Stepper(value: $model.budget, in: 1...min(60, model.duration - 1)) {
                    HStack { Text("App-use budget"); Spacer(); Text("\(model.budget) min").monospacedDigit() }
                }
                Text("The budget is cumulative across selected apps during this session, not a continuous scrolling timer.")
                    .font(.footnote).foregroundStyle(.secondary)
                Picker("When budget is reached", selection: $model.mode) {
                    Text("Gentle alert").tag(ReminderMode.notification)
                    Text("Pause screen").tag(ReminderMode.shield)
                }
                .pickerStyle(.segmented)
                Text(model.mode == .notification ? "A local notification, subject to notification settings and iOS delivery." :
                     "iOS covers selected apps with a custom pause screen. You can end the session from it.")
                    .font(.footnote).foregroundStyle(.secondary)
                TextField("One small next action (optional)", text: $model.nextAction, axis: .vertical)
                    .lineLimit(1...3)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityLabel("Your next small action")
            }

            Button {
                Task { await model.start() }
            } label: {
                Label(model.busy ? "Preparing…" : "Start focus", systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!model.canStart)
        }
    }

    private func activeSession(_ session: FocusSession) -> some View {
        VStack(spacing: 14) {
            section("Focus session", icon: "timer") {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let remaining = session.secondsRemaining(at: context.date)
                    Text(String(format: "%02d:%02d", remaining / 60, remaining % 60))
                        .font(.system(size: 48, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(accent)
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("\(remaining / 60) minutes remaining")
                }
                Text(session.phase == .prompted ? "Your app-use budget was reached." :
                     "We'll nudge you after \(session.plan.budgetMinutes) minutes of selected app use.")
                    .font(.subheadline).foregroundStyle(.secondary)
                if !session.plan.nextAction.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Your next step").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        Text(session.plan.nextAction).font(.body)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(paper, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            Button("End focus and rest", action: model.stop)
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
        }
    }

    private var privacy: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Your attention, your choice", systemImage: "heart")
                .font(.subheadline.weight(.semibold))
            Text("No accounts, analytics, screenshots or content reading. This is a task aid, not ADHD treatment.")
                .font(.footnote).foregroundStyle(.secondary)
            Button("Clear local data and stop monitoring") { showReset = true }
                .font(.footnote)
        }
        .padding(.vertical, 4)
    }

    private func section<Content: View>(_ title: String, icon: String,
                                       @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(.primary)
            content()
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }
}
