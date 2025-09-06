import Foundation

/// Example remote ranker client. Sends a compact JSON payload for recipes + context and expects [{id, score}].
/// This is a stub; it returns a deterministic fallback if no endpoint is configured.
final class RemoteAIScoringService: AIScoringService {
    var endpointURL: URL? {
        if let s = UserDefaults.standard.string(forKey: "aiRankerEndpoint"), let url = URL(string: s) { return url }
        return nil
    }

    func score(recipes: [Recipe], context: RecommendationContext) -> [ScoredRecipe] {
        guard let url = endpointURL else {
            // Fallback: reuse mock ordering but add small noise based on id hash for stability
            return MockAIScoringService().score(recipes: recipes, context: context)
        }
        // NOTE: For safety in this stub, we perform a synchronous URLSession with short timeout.
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        struct Payload: Encodable { let context: RecommendationContext; let candidates: [Candidate] }
        struct Candidate: Encodable { let id: String; let tags: [String]; let kcal: Int; let macros: Macros; let ingredients: [Ingredient] }
        let candidates = recipes.map { Candidate(id: $0.id, tags: $0.tags, kcal: $0.kcal, macros: $0.macros, ingredients: $0.ingredients) }
        let payload = Payload(context: context, candidates: candidates)
        do {
            let data = try JSONEncoder().encode(payload)
            let sem = DispatchSemaphore(value: 0)
            var result: [ScoredRecipe] = []
            let task = URLSession.shared.uploadTask(with: request, from: data) { respData, _, _ in
                defer { sem.signal() }
                guard let respData = respData else { return }
                struct Rem: Decodable { let id: String; let score: Double }
                if let decoded = try? JSONDecoder().decode([Rem].self, from: respData) {
                    result = decoded.map { ScoredRecipe(id: $0.id, score: $0.score) }
                }
            }
            task.resume()
            _ = sem.wait(timeout: .now() + 1.5)
            if result.isEmpty { return MockAIScoringService().score(recipes: recipes, context: context) }
            return result.sorted { $0.score > $1.score }
        } catch {
            return MockAIScoringService().score(recipes: recipes, context: context)
        }
    }
}

enum AIRanker: String, CaseIterable, Identifiable { case mock, remote; var id: String { rawValue } }

final class AIRankerManager {
    static let shared = AIRankerManager(); private init() {}
    private let key = "aiRanker"
    var selected: AIRanker {
        get { AIRanker(rawValue: UserDefaults.standard.string(forKey: key) ?? "mock") ?? .mock }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: key) }
    }
}

extension AppServices {
    func setAIRanker(_ ranker: AIRanker) {
        let scorer: AIScoringService = (ranker == .remote) ? RemoteAIScoringService() : MockAIScoringService()
        let newRecommender = MealRecommender(aiScoring: scorer)
        self.planService = DefaultPlanService(recommender: newRecommender)
        AIRankerManager.shared.selected = ranker
    }
}

