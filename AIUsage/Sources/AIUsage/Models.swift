import Foundation

// MARK: - Unified models

/// Represents a single AI provider's usage for the current billing period.
struct ProviderUsage: Identifiable {
    let id: String          // e.g. "openai", "anthropic"
    let name: String        // Display name
    let iconName: String    // SF Symbol name
    var totalCost: Double   // Total spend in USD
    var details: [UsageDetail]
    var error: String?      // Non-nil when the fetch failed
}

/// A line-item inside a provider's usage breakdown.
struct UsageDetail: Identifiable {
    let id = UUID()
    let label: String
    let cost: Double
}

// MARK: - OpenAI API response models

/// Minimal decode of the OpenAI /v1/dashboard/billing/usage endpoint.
struct OpenAIUsageResponse: Decodable {
    let totalUsage: Double // cents

    enum CodingKeys: String, CodingKey {
        case totalUsage = "total_usage"
    }
}

/// Decode of /v1/dashboard/billing/subscription to find billing period dates.
struct OpenAISubscriptionResponse: Decodable {
    let softLimitUsd: Double?

    enum CodingKeys: String, CodingKey {
        case softLimitUsd = "soft_limit_usd"
    }
}

// MARK: - Anthropic API response models

/// Minimal decode of the Anthropic usage endpoint.
struct AnthropicUsageResponse: Decodable {
    let totalCostUsd: Double?
    let lineItems: [AnthropicLineItem]?

    enum CodingKeys: String, CodingKey {
        case totalCostUsd = "total_cost_usd"
        case lineItems = "line_items"
    }
}

struct AnthropicLineItem: Decodable {
    let label: String?
    let costUsd: Double?

    enum CodingKeys: String, CodingKey {
        case label
        case costUsd = "cost_usd"
    }
}

// MARK: - OpenAI Costs API response models

/// Response from the OpenAI /v1/organization/costs endpoint.
struct OpenAICostsResponse: Decodable {
    let data: [OpenAICostBucket]?

    /// Each bucket represents a time period's cost breakdown.
    struct OpenAICostBucket: Decodable {
        let results: [OpenAICostResult]?
    }

    struct OpenAICostResult: Decodable {
        let amount: OpenAICostAmount?
        let lineItem: String?

        enum CodingKeys: String, CodingKey {
            case amount
            case lineItem = "line_item"
        }
    }

    struct OpenAICostAmount: Decodable {
        let value: Double?
        let currency: String?
    }
}
