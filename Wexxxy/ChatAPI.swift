import Foundation

struct APIError: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

/// OpenAI-compatible chat completions client.
enum ChatAPI {
    static func endpoint(_ base: String) -> URL? {
        var s = base.trimmingCharacters(in: .whitespacesAndNewlines)
        while s.hasSuffix("/") { s.removeLast() }
        if !s.hasSuffix("/chat/completions") { s += "/chat/completions" }
        guard let url = URL(string: s), url.host != nil,
              url.scheme == "https" || url.scheme == "http" else { return nil }
        return url
    }

    static func send(_ history: [Message], completion: @escaping (Result<String, Error>) -> Void) {
        let finish: (Result<String, Error>) -> Void = { result in
            DispatchQueue.main.async { completion(result) }
        }
        guard let url = endpoint(Settings.baseURL), !Settings.model.isEmpty else {
            return finish(.failure(APIError("add your api url and model in settings, ai configuration.")))
        }
        var messages: [[String: String]] = []
        if !Settings.persona.isEmpty { messages.append(["role": "system", "content": Settings.persona]) }
        messages += history.map { ["role": $0.role, "content": $0.text] }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let key = Settings.apiKey
        if !key.isEmpty { request.setValue("Bearer " + key, forHTTPHeaderField: "Authorization") }
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["model": Settings.model, "messages": messages])

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error { return finish(.failure(error)) }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let json = data.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
            if let choices = json?["choices"] as? [[String: Any]],
               let message = choices.first?["message"] as? [String: Any],
               let content = message["content"] as? String {
                return finish(.success(content))
            }
            let detail = (json?["error"] as? [String: Any])?["message"] as? String
            finish(.failure(APIError(detail ?? "unexpected reply from the server (status \(status)).")))
        }.resume()
    }
}
