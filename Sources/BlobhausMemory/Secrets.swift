import Foundation

/// People paste keys into prompts. Those must not end up in a memory that every later agent reads.
enum Secrets {
    private static let replacement = "[secret removed]"

    private static let patterns = [
        #"-----BEGIN [A-Z ]*PRIVATE KEY-----[\s\S]*?(-----END [A-Z ]*PRIVATE KEY-----|$)"#,
        #"\b(sk|pk|rk)[-_][A-Za-z0-9_-]{16,}"#,
        #"\b(ghp|gho|ghu|ghs|ghr|github_pat|glpat|npm|hf)[-_][A-Za-z0-9_-]{16,}"#,
        #"\bxox[a-z]-[A-Za-z0-9-]{10,}"#,
        #"\b(AKIA|ASIA)[A-Z0-9]{16}\b"#,
        #"\bAIza[A-Za-z0-9_-]{30,}"#,
        #"\beyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]+"#,
        #"(?<=://)[^/\s:@]+:[^/\s@]+(?=@)"#,
        #"(?i)(?<=bearer )[A-Za-z0-9._~+/-]{16,}=*"#,
        // The name stays, so the text still says which secret it was about.
        #"(?i)(?<=(password|passwd|secret|token|api_key|apikey|api-key)["']{0,1}\s{0,2}[=:]\s{0,2})["']?[^\s"',;]{6,}["']?"#,
    ].map { try! NSRegularExpression(pattern: $0) }

    static func removed(from text: String) -> String {
        patterns.reduce(text) { text, pattern in
            pattern.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: replacement)
        }
    }
}
