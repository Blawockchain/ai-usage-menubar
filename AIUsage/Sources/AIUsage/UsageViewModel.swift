import Foundation
import Combine

/// Fetches and aggregates usage data from OpenAI and Anthropic.
@MainActor
final class UsageViewModel: ObservableObject {
    // MARK: - Published state

    @Published var providers: [ProviderUsage] = []
    @Published var isLoading = false
    @Published var lastRefresh: Date?

    /// Total spend across all providers.
    var totalSpend: Double {
        providers.reduce(0) { $0 + $1.totalCost }
    }

    // MARK: - Refresh timer

    private var refreshTimer: Timer?
    private static let refreshInterval: TimeInterval = 30 * 60 // 30 minutes

    init() {
        loadAndRefresh()
        startBackgroundRefresh()
    }

    deinit {
        refreshTimer?.invalidate()
    }

    // MARK: - Public

    /// Manually trigger a refresh.
    func refresh() {
        Task { await fetchAll() }
    }

    // MARK: - Private

    private func loadAndRefresh() {
        Task { await fetchAll() }
    }

    private func startBackgroundRefresh() {
        refreshTimer = Timer.scheduledTimer(withTimeInterval: Self.refreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.fetchAll()
            }
        }
    }

    private func fetchAll() async {
        isLoading = true
        defer {
            isLoading = false
            lastRefresh = Date()
        }

        async let openAI = fetchOpenAI()
        async let anthropic = fetchAnthropic()

        let results = await [openAI, anthropic]
        providers = results
    }

    // MARK: - OpenAI

    /// Fetches current-month usage from the OpenAI Costs API.
    private func fetchOpenAI() async -> ProviderUsage {
        let placeholder = ProviderUsage(id: "openai", name: "OpenAI", iconName: "sparkle",
                                        totalCost: 0, details: [])
        guard let apiKey = KeychainHelper.load(key: KeychainHelper.openAIKeyName),
              !apiKey.isEmpty else {
            return ProviderUsage(id: placeholder.id, name: placeholder.name,
                                 iconName: placeholder.iconName, totalCost: 0,
                                 details: [], error: "No API key configured")
        }

        do {
            // Build date range for the current calendar month.
            let now = Date()
            let cal = Calendar.current
            let startOfMonth = cal.date(from: cal.dateComponents([.year, .month], from: now))!

            let isoFormatter = ISO8601DateFormatter()
            isoFormatter.formatOptions = [.withInternetDateTime]

            let startStr = isoFormatter.string(from: startOfMonth)
            let endStr = isoFormatter.string(from: now)

            // Use the /v1/organization/costs endpoint (available to admin API keys).
            var components = URLComponents(string: "https://api.openai.com/v1/organization/costs")!
            components.queryItems = [
                URLQueryItem(name: "start_time", value: startStr),
                URLQueryItem(name: "end_time", value: endStr),
                URLQueryItem(name: "group_by", value: "line_item"),
            ]
            guard let url = components.url else {
                return withError(placeholder, "Invalid URL")
            }

            var request = URLRequest(url: url)
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

            let (data, response) = try await URLSession.shared.data(for: request)

            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                let body = String(data: data, encoding: .utf8) ?? ""
                return withError(placeholder, "HTTP \(http.statusCode): \(body.prefix(120))")
            }

            let decoded = try JSONDecoder().decode(OpenAICostsResponse.self, from: data)

            var detailMap: [String: Double] = [:]
            var total: Double = 0

            for bucket in decoded.data ?? [] {
                for result in bucket.results ?? [] {
                    let amount = result.amount?.value ?? 0
                    let label = result.lineItem ?? "Other"
                    detailMap[label, default: 0] += amount
                    total += amount
                }
            }

            let details = detailMap
                .sorted { $0.value > $1.value }
                .map { UsageDetail(label: $0.key, cost: $0.value) }

            return ProviderUsage(id: "openai", name: "OpenAI", iconName: "sparkle",
                                 totalCost: total, details: details)
        } catch {
            return withError(placeholder, error.localizedDescription)
        }
    }

    // MARK: - Anthropic

    /// Fetches current-month usage from the Anthropic API.
    private func fetchAnthropic() async -> ProviderUsage {
        let placeholder = ProviderUsage(id: "anthropic", name: "Anthropic", iconName: "brain",
                                        totalCost: 0, details: [])
        guard let apiKey = KeychainHelper.load(key: KeychainHelper.anthropicKeyName),
              !apiKey.isEmpty else {
            return ProviderUsage(id: placeholder.id, name: placeholder.name,
                                 iconName: placeholder.iconName, totalCost: 0,
                                 details: [], error: "No API key configured")
        }

        do {
            guard let url = URL(string: "https://api.anthropic.com/v1/usage/monthly") else {
                return withError(placeholder, "Invalid URL")
            }

            var request = URLRequest(url: url)
            request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

            let (data, response) = try await URLSession.shared.data(for: request)

            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                let body = String(data: data, encoding: .utf8) ?? ""
                return withError(placeholder, "HTTP \(http.statusCode): \(body.prefix(120))")
            }

            let decoded = try JSONDecoder().decode(AnthropicUsageResponse.self, from: data)
            let total = decoded.totalCostUsd ?? 0

            let details = (decoded.lineItems ?? []).compactMap { item -> UsageDetail? in
                guard let label = item.label, let cost = item.costUsd else { return nil }
                return UsageDetail(label: label, cost: cost)
            }

            return ProviderUsage(id: "anthropic", name: "Anthropic", iconName: "brain",
                                 totalCost: total, details: details)
        } catch {
            return withError(placeholder, error.localizedDescription)
        }
    }

    // MARK: - Helpers

    private func withError(_ base: ProviderUsage, _ message: String) -> ProviderUsage {
        var copy = base
        copy.error = message
        return copy
    }
}
