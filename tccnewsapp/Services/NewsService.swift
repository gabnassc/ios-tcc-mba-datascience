import Foundation

// MARK: - NewsService

struct NewsService {
    
    /// Faz a chamada:
    /// GET http://127.0.0.1:8000/summarize?topic=...&k=5
    static func fetchTopic(_ topic: String, k: Int = 5) async throws -> (topic: String, articles: [NewsResult], synthesis: String) {
        var components = URLComponents(string: "http://127.0.0.1:8000/summarize")!
        components.queryItems = [
            .init(name: "topic", value: topic),
            .init(name: "k", value: String(k))
        ]
        
        guard let url = components.url else {
            throw URLError(.badURL)
        }
        
        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(NewsSearchResponse.self, from: data)
        return decoded.toResults()
    }
}
