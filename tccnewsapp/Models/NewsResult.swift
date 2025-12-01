import Foundation

// MARK: - NewsResult

struct NewsResult: Identifiable, Decodable {
    let id = UUID()
    let title: String
    let url: URL
    let summary: String
}
