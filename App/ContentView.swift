import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var session: SessionController
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 6) {
                Text("Stardive")
                    .font(.largeTitle.weight(.bold))
                Text(session.isRunning || session.isStarting ? session.label : "Tap Talk, then leave the app and speak.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 40)

            Button("Impostazioni API", systemImage: "gearshape") { showSettings = true }
                .disabled(session.isRunning || session.isStarting || session.isStopping)

            LevelBar(level: session.isRunning ? session.level : 0)
                .frame(height: 6)
                .padding(.horizontal, 48)

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(session.utterances.enumerated()), id: \.offset) { _, text in
                        Text(text)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                    }
                    if session.isRunning, !session.heard.isEmpty, session.heard != session.utterances.last {
                        Text(session.heard)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                    }
                }
                .padding(.horizontal, 20)
            }

            if !session.problem.isEmpty {
                Text(session.problem)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Button {
                Task {
                    if session.isRunning || session.isStarting { await session.stop() } else { await session.start() }
                }
            } label: {
                Label(buttonTitle, systemImage: session.isRunning || session.isStarting ? "stop.fill" : "waveform")
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.borderedProminent)
            .tint(session.isRunning || session.isStarting ? .red : .blue)
            .disabled(session.isStopping)
            .accessibilityIdentifier("talk-button")
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .sheet(isPresented: $showSettings) { APISettingsView() }
    }

    private var buttonTitle: String {
        if session.isStarting { return "Cancel" }
        if session.isStopping { return "Stopping…" }
        return session.isRunning ? "Stop" : "Talk"
    }
}

private struct LevelBar: View {
    let level: Float

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.12))
                Capsule()
                    .fill(.cyan)
                    .frame(width: max(6, proxy.size.width * CGFloat(level)))
                    .animation(.linear(duration: 0.1), value: level)
            }
        }
    }
}

private struct APISettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var openrouter = ""
    @State private var soniox = ""
    @State private var message = ""
    @State private var hasOpenRouter = SecretStore.get(.openrouter) != nil
    @State private var hasSoniox = SecretStore.get(.soniox) != nil

    var body: some View {
        NavigationStack {
            Form {
                Section("OpenRouter") {
                    Text(hasOpenRouter ? "Chiave salvata su questo iPhone." : "Inserisci la chiave per usare il modello AI.")
                    SecureField("Chiave API OpenRouter", text: $openrouter)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Link("Crea o gestisci la chiave", destination: URL(string: "https://openrouter.ai/keys")!)
                }
                Section("Soniox (facoltativo)") {
                    Text(hasSoniox ? "Chiave Soniox salvata." : "Senza Soniox viene usato il riconoscimento vocale Apple.")
                    SecureField("Chiave API Soniox", text: $soniox)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Section {
                    Button("Salva chiavi") { save() }
                    Text("I campi vuoti mantengono le chiavi esistenti. Le chiavi sono salvate nel portachiavi di questo iPhone. I servizi possono applicare costi di utilizzo.")
                        .font(.footnote)
                    if !message.isEmpty { Text(message).accessibilityIdentifier("api-save-status") }
                }
            }
            .navigationTitle("Impostazioni API")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fine") { dismiss() } } }
        }
    }

    private func save() {
        let modelKey = openrouter.trimmingCharacters(in: .whitespacesAndNewlines)
        let speechKey = soniox.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !modelKey.isEmpty || !speechKey.isEmpty else {
            message = "Incolla una chiave prima di salvare."
            return
        }
        var failed = false
        if !modelKey.isEmpty {
            if SecretStore.set(modelKey, for: .openrouter) { openrouter = ""; hasOpenRouter = true }
            else { failed = true }
        }
        if !speechKey.isEmpty {
            if SecretStore.set(speechKey, for: .soniox) { soniox = ""; hasSoniox = true }
            else { failed = true }
        }
        message = failed ? "Una chiave non è stata salvata. Riprova." : "Chiavi salvate. Tocca Fine, poi Talk. La validità sarà verificata quando usi il servizio."
    }
}
