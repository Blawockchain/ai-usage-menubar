import SwiftUI

// MARK: - Main popover view

struct ContentView: View {
    @ObservedObject var viewModel: UsageViewModel
    @State private var showSettings = false

    private let currencyFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = "USD"
        f.maximumFractionDigits = 2
        return f
    }()

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if showSettings {
                SettingsView(showSettings: $showSettings, onSave: { viewModel.refresh() })
            } else {
                usageList
            }
        }
        .frame(width: 360, height: 420)
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("AI Usage")
                    .font(.headline)
                Text(monthLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(formatted(viewModel.totalSpend))
                .font(.title2.monospacedDigit().bold())

            Button {
                showSettings.toggle()
            } label: {
                Image(systemName: showSettings ? "xmark" : "gearshape")
                    .font(.body)
            }
            .buttonStyle(.plain)
            .padding(.leading, 8)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }

    // MARK: - Usage list

    private var usageList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(viewModel.providers) { provider in
                    ProviderRow(provider: provider, formatter: currencyFormatter)
                }
            }
            .padding()
        }
        .overlay(alignment: .bottom) { footerBar }
    }

    // MARK: - Footer

    private var footerBar: some View {
        HStack {
            if viewModel.isLoading {
                ProgressView()
                    .controlSize(.small)
                Text("Refreshing…")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else if let date = viewModel.lastRefresh {
                Text("Updated \(date, style: .relative) ago")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                viewModel.refresh()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isLoading)

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }

    // MARK: - Helpers

    private var monthLabel: String {
        let f = DateFormatter()
        f.dateFormat = "MMMM yyyy"
        return f.string(from: Date())
    }

    private func formatted(_ value: Double) -> String {
        currencyFormatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }
}

// MARK: - Provider row

struct ProviderRow: View {
    let provider: ProviderUsage
    let formatter: NumberFormatter
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header row
            Button { withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() } } label: {
                HStack {
                    Image(systemName: provider.iconName)
                        .frame(width: 24)
                    Text(provider.name)
                        .font(.subheadline.weight(.medium))

                    Spacer()

                    if let error = provider.error {
                        Text(error)
                            .font(.caption2)
                            .foregroundStyle(.red)
                            .lineLimit(1)
                    } else {
                        Text(format(provider.totalCost))
                            .font(.subheadline.monospacedDigit())
                    }

                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.vertical, 8)
            .padding(.horizontal, 10)

            // Detail rows (expandable)
            if isExpanded && !provider.details.isEmpty {
                VStack(spacing: 4) {
                    ForEach(provider.details) { detail in
                        HStack {
                            Text(detail.label)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(format(detail.cost))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 14)
                    }
                }
                .padding(.bottom, 8)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func format(_ value: Double) -> String {
        formatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }
}

// MARK: - Settings view

struct SettingsView: View {
    @Binding var showSettings: Bool
    var onSave: () -> Void

    @State private var openAIKey: String = ""
    @State private var anthropicKey: String = ""
    @State private var saved = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("API Keys")
                .font(.headline)

            VStack(alignment: .leading, spacing: 6) {
                Text("OpenAI")
                    .font(.subheadline.weight(.medium))
                SecureField("sk-…", text: $openAIKey)
                    .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Anthropic")
                    .font(.subheadline.weight(.medium))
                SecureField("sk-ant-…", text: $anthropicKey)
                    .textFieldStyle(.roundedBorder)
            }

            HStack {
                Button("Save") {
                    saveKeys()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                if saved {
                    Text("Saved!")
                        .font(.caption)
                        .foregroundStyle(.green)
                        .transition(.opacity)
                }
                Spacer()
            }

            Spacer()

            Text("Keys are stored in the macOS Keychain and never leave your machine.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding()
        .onAppear { loadKeys() }
    }

    private func loadKeys() {
        openAIKey = KeychainHelper.load(key: KeychainHelper.openAIKeyName) ?? ""
        anthropicKey = KeychainHelper.load(key: KeychainHelper.anthropicKeyName) ?? ""
    }

    private func saveKeys() {
        if openAIKey.isEmpty {
            KeychainHelper.delete(key: KeychainHelper.openAIKeyName)
        } else {
            KeychainHelper.save(key: KeychainHelper.openAIKeyName, value: openAIKey)
        }

        if anthropicKey.isEmpty {
            KeychainHelper.delete(key: KeychainHelper.anthropicKeyName)
        } else {
            KeychainHelper.save(key: KeychainHelper.anthropicKeyName, value: anthropicKey)
        }

        withAnimation { saved = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { saved = false }
        }
        onSave()
    }
}
