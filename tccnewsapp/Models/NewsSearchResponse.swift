import Foundation

// MARK: - NewsSearchResponse

struct NewsSearchResponse: Decodable {
    let topic: String
    let results: [NewsResultRaw]
    let overallSynthesis: String
    
    struct NewsResultRaw: Decodable {
        let title: String
        let url: String
        let summary: String
    }
    
    enum CodingKeys: String, CodingKey {
        case topic
        case results
        case overallSynthesis = "overall_synthesis"
    }
    
    /// Converte o modelo cru em `NewsResult` já pronto para exibir na UI.
    func toResults() -> (topic: String, articles: [NewsResult], synthesis: String) {
        let articles = results.compactMap { raw -> NewsResult? in
            guard let link = URL(string: raw.url) else { return nil }
            return NewsResult(title: raw.title, url: link, summary: raw.summary)
        }
        return (topic: topic, articles: articles, synthesis: overallSynthesis)
    }
}
