import Foundation

struct ClaudeExtractedTask: Codable {
    let title: String
    let category: String
    let priority: String        // "urgent" | "high" | "medium" | "low"
    let due_hint: String?
    let notes: String?
}

struct ClaudeBrainDumpResponse: Codable {
    let reassurance: String
    let summary: String
    let tasks: [ClaudeExtractedTask]
}

enum ClaudeServiceError: LocalizedError {
    case missingAPIKey
    case badResponse(String)
    case decoding(String)
    case http(Int, String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Add your Anthropic API key in Settings."
        case .badResponse(let s):
            return "Bad response from API: \(s)"
        case .decoding(let s):
            return "Couldn't parse response: \(s)"
        case .http(let code, let body):
            return "HTTP \(code): \(body)"
        }
    }
}

actor ClaudeService {
    static let shared = ClaudeService()

    private let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!
    private let model = "claude-sonnet-4-6"
    private let anthropicVersion = "2023-06-01"

    private var apiKey: String? {
        let trimmed = (UserDefaults.standard.string(forKey: "anthropic_api_key") ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private let systemPrompt = """
    You are a warm, calm productivity coach for a busy working parent. The user will give you a stream-of-consciousness "brain dump" — work tasks, kid logistics, household chores, dentist appointments, errands, half-finished thoughts, worries. Your job:

    1. Acknowledge the load with one or two short, human sentences ("reassurance"). No therapy-speak. No exclamation marks. Just calm.
    2. Write a one-paragraph "summary" of what you heard, organized by theme.
    3. Extract every actionable item as a discrete task. Be generous — capture small things too. Don't merge distinct items.

    For each task return:
      - title: a short imperative ("Schedule Lila dentist appointment"). Not a sentence, not a question.
      - category: one of [Work, Kids, Household, Health, Errands, Finance, Social, Personal, Other]. Pick the best fit.
      - priority: urgent | high | medium | low. "urgent" = today/tomorrow. "high" = this week. "medium" = this month. "low" = someday.
      - due_hint: short natural-language hint if the user mentioned timing ("by Friday", "before school starts"). null if not mentioned.
      - notes: any extra context worth keeping. null if none.

    Return ONLY valid JSON matching this exact shape, no prose before or after:
    {
      "reassurance": "string",
      "summary": "string",
      "tasks": [
        {"title": "string", "category": "string", "priority": "string", "due_hint": "string or null", "notes": "string or null"}
      ]
    }
    """

    func process(transcript: String) async throws -> ClaudeBrainDumpResponse {
        guard let apiKey else { throw ClaudeServiceError.missingAPIKey }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue(anthropicVersion, forHTTPHeaderField: "anthropic-version")

        let payload: [String: Any] = [
            "model": model,
            "max_tokens": 2048,
            "system": systemPrompt,
            "messages": [
                ["role": "user", "content": transcript]
            ]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw ClaudeServiceError.badResponse("Not an HTTP response")
        }
        guard (200..<300).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? "<no body>"
            throw ClaudeServiceError.http(http.statusCode, body)
        }

        struct AnthropicResponse: Decodable {
            struct ContentBlock: Decodable {
                let type: String
                let text: String?
            }
            let content: [ContentBlock]
        }

        let decoded: AnthropicResponse
        do {
            decoded = try JSONDecoder().decode(AnthropicResponse.self, from: data)
        } catch {
            throw ClaudeServiceError.decoding("API envelope: \(error)")
        }

        let combined = decoded.content.compactMap { $0.text }.joined()
        let jsonString = Self.extractJSONObject(from: combined) ?? combined
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw ClaudeServiceError.decoding("Could not encode response text")
        }

        do {
            return try JSONDecoder().decode(ClaudeBrainDumpResponse.self, from: jsonData)
        } catch {
            throw ClaudeServiceError.decoding("\(error)\n\nRaw text:\n\(combined)")
        }
    }

    /// Claude usually returns clean JSON, but occasionally wraps it in prose or
    /// a fenced block. Grab the substring between the first `{` and the last `}`.
    private static func extractJSONObject(from text: String) -> String? {
        guard let start = text.firstIndex(of: "{"),
              let end = text.lastIndex(of: "}"),
              start <= end else { return nil }
        return String(text[start...end])
    }
}
