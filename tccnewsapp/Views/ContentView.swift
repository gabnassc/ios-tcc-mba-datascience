import SwiftUI

// MARK: - ContentView

struct ContentView: View {
    @State private var query: String = ""
    @State private var articles: [NewsResult] = []
    @State private var synthesis: String = ""
    @State private var searchedTopic: String = ""
    
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    
    @Environment(\.openURL) private var openURL
    
    private var isInitialState: Bool {
        articles.isEmpty && synthesis.isEmpty && !isLoading && errorMessage == nil
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Fundo mais atual, neutro, que respeita light/dark mode
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                Group {
                    if isInitialState {
                        // Estado inicial: busca centralizada em um “card”
                        VStack {
                            Spacer()
                            
                            VStack(spacing: 16) {
                                Image(systemName: "newspaper.fill")
                                    .font(.system(size: 40))
                                    .foregroundStyle(.accent)
                                
                                Text("Agente de Notícias")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                
                                Text("Pesquise um tópico para receber um resumo das principais notícias sobre o tema.")
                                    .font(.callout)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                
                                searchBar()
                            }
                            .padding(24)
                            .background(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .fill(Color(.secondarySystemBackground))
                                    .shadow(color: Color.black.opacity(0.06), radius: 18, y: 8)
                            )
                            .padding(.horizontal, 24)
                            
                            Spacer()
                        }
                    } else {
                        // Após busca: barra no topo e conteúdo em scroll
                        VStack(alignment: .leading, spacing: 12) {
                            searchBar()
                                .padding(.horizontal, 16)
                                .padding(.top, 8)
                            
                            if isLoading {
                                Spacer()
                                ProgressView("Buscando notícias…")
                                    .padding()
                                Spacer()
                            } else if let errorMessage {
                                ScrollView {
                                    VStack(alignment: .leading, spacing: 12) {
                                        Text("Algo deu errado")
                                            .font(.headline)
                                        
                                        Text(errorMessage)
                                            .font(.body)
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(20)
                                }
                            } else {
                                ScrollView {
                                    VStack(alignment: .leading, spacing: 20) {
                                        
                                        if !searchedTopic.isEmpty {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text("Resultados para")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                                Text("“\(searchedTopic)”")
                                                    .font(.title3)
                                                    .fontWeight(.semibold)
                                            }
                                            .padding(.horizontal, 16)
                                            .padding(.top, 4)
                                        }
                                        
                                        if !articles.isEmpty {
                                            SectionHeader(title: "Notícias selecionadas")
                                                .padding(.horizontal, 16)
                                            
                                            VStack(spacing: 14) {
                                                ForEach(articles) { article in
                                                    NewsCard(
                                                        article: article,
                                                        openURL: openURL
                                                    )
                                                }
                                            }
                                            .padding(.horizontal, 16)
                                        }
                                        
                                        if !synthesis.isEmpty {
                                            SectionHeader(title: "Síntese geral do tema")
                                                .padding(.horizontal, 16)
                                                .padding(.top, 8)
                                            
                                            SynthesisCard(text: synthesis)
                                                .padding(.horizontal, 16)
                                        }
                                    }
                                    .padding(.bottom, 24)
                                }
                            }
                        }
                    }
                }
                .animation(.easeInOut(duration: 0.25), value: isInitialState)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .foregroundStyle(.accent)
                        Text("Agente de Notícias")
                            .font(.headline)
                    }
                }
            }
        }
    }
    
    // MARK: - Barra de busca
    
    @ViewBuilder
    private func searchBar() -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Pesquise um tópico")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    
                    TextField("Ex: bola de ouro 2025", text: $query)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                        .submitLabel(.search)
                        .onSubmit {
                            Task { await performSearch() }
                        }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color(.separator), lineWidth: 0.5)
                )
                
                Button {
                    Task { await performSearch() }
                } label: {
                    Text("Buscar")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.accentColor)
                        )
                        .foregroundColor(.white)
                }
                .disabled(query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
                .opacity((query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading) ? 0.5 : 1.0)
            }
        }
    }
    
    // MARK: - Lógica de busca
    
    private func performSearch() async {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else { return }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let (topic, fetchedArticles, fetchedSynthesis) = try await NewsService.fetchTopic(trimmedQuery, k: 5)
            
            await MainActor.run {
                self.searchedTopic = topic
                self.articles = fetchedArticles
                self.synthesis = fetchedSynthesis
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.articles = []
                self.synthesis = ""
                self.isLoading = false
                self.errorMessage = "Não foi possível carregar os resultados. Verifique o backend ou tente outro tópico."
            }
        }
    }
}

// MARK: - Componentes de UI

/// Cabeçalho de seção visualmente destacado
struct SectionHeader: View {
    let title: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.secondary)
            Spacer()
        }
    }
}

/// Card de notícia individual
struct NewsCard: View {
    let article: NewsResult
    let openURL: OpenURLAction
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Título
            Text(article.title)
                .font(.headline)
                .multilineTextAlignment(.leading)
            
            // Resumo
            Text(article.summary)
                .font(.callout)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.leading)
            
            // Rodapé com domínio + botão
            HStack {
                if let host = article.url.host {
                    Text(host.replacingOccurrences(of: "www.", with: ""))
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color(.tertiarySystemBackground))
                        )
                }
                
                Spacer()
                
                Button {
                    openURL(article.url)
                } label: {
                    HStack(spacing: 6) {
                        Text("Ler na fonte")
                        Image(systemName: "arrow.up.right.square")
                    }
                    .font(.caption.weight(.semibold))
                }
            }
            .padding(.top, 4)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
        .shadow(color: Color.black.opacity(0.04), radius: 12, y: 6)
    }
}

/// Card da síntese geral
struct SynthesisCard: View {
    let text: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text)
                .font(.callout)
                .foregroundColor(.primary)
                .multilineTextAlignment(.leading)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.accentColor.opacity(0.15), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.03), radius: 10, y: 5)
    }
}
