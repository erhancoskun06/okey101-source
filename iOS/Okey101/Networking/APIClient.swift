import Foundation

// MARK: - API Error
enum APIError: Error, LocalizedError {
    case networkError(Error)
    case unauthorized
    case forbidden
    case notFound
    case conflict
    case serverError(String)
    case decodingError(Error)
    case gameCompleted
    case invalidCode
    case alreadyMember

    var errorDescription: String? {
        switch self {
        case .networkError:           return "Bağlantı hatası. İnternetinizi kontrol edin."
        case .unauthorized:           return "Oturum süresi doldu. Lütfen tekrar giriş yapın."
        case .forbidden:              return "Bu işlem için yetkiniz yok."
        case .notFound:               return "Kayıt bulunamadı."
        case .conflict:               return "Bu el zaten girilmiş."
        case .serverError(let m):     return m
        case .decodingError:          return "Veri işleme hatası. Lütfen tekrar deneyin."
        case .gameCompleted:          return "Oyun zaten tamamlandı."
        case .invalidCode:            return "Geçersiz davet kodu."
        case .alreadyMember:          return "Bu grubun zaten üyesisiniz."
        }
    }
}

// MARK: - APIClient
final class APIClient {
    static let shared = APIClient()
    private init() {}

    // TODO: Replace with your actual server domain
    let baseURL = "https://orhanai.com.tr/okey101/api_mobile.php"

    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest  = 15
        config.timeoutIntervalForResource = 30
#if DEBUG
        if MockURLProtocol.enabled { config.protocolClasses = [MockURLProtocol.self] }
#endif
        return URLSession(configuration: config)
    }()

    // MARK: - POST / PUT / DELETE
    func request<T: Decodable>(
        _ route: String,
        method: String = "POST",
        body: [String: Any]? = nil
    ) async throws -> T {
        let url = try buildURL(route: route, params: [:])
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        applyAuth(to: &req)

        if let body, method != "GET" {
            req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        }

        return try await perform(req)
    }

    // MARK: - GET
    func get<T: Decodable>(
        _ route: String,
        params: [String: String] = [:]
    ) async throws -> T {
        let url = try buildURL(route: route, params: params)
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        applyAuth(to: &req)
        return try await perform(req)
    }

    // MARK: - Raw data (images)
    func getData(_ route: String, params: [String: String] = [:]) async throws -> Data {
        let url = try buildURL(route: route, params: params)
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        applyAuth(to: &req)
        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw APIError.notFound
        }
        return data
    }

    // MARK: - Core
    private func perform<T: Decodable>(_ request: URLRequest) async throws -> T {
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw APIError.networkError(URLError(.badServerResponse))
            }

            switch http.statusCode {
            case 200...299:
                break
            case 401:
                // Never sign the user out automatically: once logged in, the session stays until the
                // user logs out or deletes the account themselves.
                throw APIError.unauthorized
            case 403:
                let errorCode = extractErrorCode(from: data)
                if errorCode == "invalid_code"   { throw APIError.invalidCode }
                if errorCode == "already_member" { throw APIError.alreadyMember }
                throw APIError.forbidden
            case 404:
                throw APIError.notFound
            case 409:
                let errorCode = extractErrorCode(from: data)
                if errorCode == "game_completed" { throw APIError.gameCompleted }
                throw APIError.conflict
            default:
                let msg = extractMessage(from: data) ?? "Sunucu hatası (\(http.statusCode))"
                throw APIError.serverError(msg)
            }

            do {
                return try JSONDecoder().decode(T.self, from: data)
            } catch let decodeErr {
#if DEBUG
                print("[APIClient] Decode error: \(decodeErr)")
                if let raw = String(data: data, encoding: .utf8) {
                    print("[APIClient] Raw response: \(raw.prefix(500))")
                }
#endif
                throw APIError.decodingError(decodeErr)
            }

        } catch let err as APIError {
            throw err
        } catch {
            throw APIError.networkError(error)
        }
    }

    // MARK: - Helpers
    private func buildURL(route: String, params: [String: String]) throws -> URL {
        guard var components = URLComponents(string: baseURL) else {
            throw APIError.networkError(URLError(.badURL))
        }
        var queryItems = [URLQueryItem(name: "r", value: route)]
        for (key, value) in params {
            queryItems.append(URLQueryItem(name: key, value: value))
        }
        components.queryItems = queryItems
        guard let url = components.url else {
            throw APIError.networkError(URLError(.badURL))
        }
        return url
    }

    private func applyAuth(to request: inout URLRequest) {
        if let token = AuthService.shared.token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
    }

    private func extractErrorCode(from data: Data) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return json["error"] as? String
    }

    private func extractMessage(from data: Data) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return (json["message"] as? String) ?? (json["error"] as? String)
    }
}
