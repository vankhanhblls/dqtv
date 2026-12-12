import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case serverError(String)
    case unauthorized
    case decodingError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Đường dẫn máy chủ không hợp lệ."
        case .serverError(let msg): return msg
        case .unauthorized: return "Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại."
        case .decodingError(let msg): return "Lỗi đọc dữ liệu: \(msg)"
        }
    }
}

final class APIClient {
    static let shared = APIClient()
    static let baseURL = "https://dqtv.vankhanh2001.io.vn"
    private static let fixedUserAgent = "ThonDoiTruong-iOS/1.0"

    private let session: URLSession
    var csrfToken: String = ""

    private init() {
        let config = URLSessionConfiguration.default
        config.httpCookieAcceptPolicy = .always
        config.httpShouldSetCookies = true
        config.httpCookieStorage = HTTPCookieStorage.shared
        config.timeoutIntervalForRequest = 45
        config.timeoutIntervalForResource = 90
        config.httpAdditionalHeaders = [
            "User-Agent": Self.fixedUserAgent,
            "Accept": "application/json"
        ]
        self.session = URLSession(configuration: config)
    }

    func buildURL(_ path: String, queryItems: [URLQueryItem] = []) throws -> URL {
        guard var comp = URLComponents(string: Self.baseURL + path) else {
            throw APIError.invalidURL
        }
        if !queryItems.isEmpty {
            comp.queryItems = queryItems
        }
        guard let url = comp.url else {
            throw APIError.invalidURL
        }
        return url
    }

    func requestJSON(
        _ path: String,
        method: String = "GET",
        queryItems: [URLQueryItem] = [],
        body: [String: Any]? = nil
    ) async throws -> JSONValue {
        let url = try buildURL(path, queryItems: queryItems)
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue(Self.fixedUserAgent, forHTTPHeaderField: "User-Agent")

        if ["POST", "PUT", "DELETE", "PATCH"].contains(method.uppercased()) {
            if !csrfToken.isEmpty {
                req.setValue(csrfToken, forHTTPHeaderField: "X-CSRF-Token")
            }
            if let body = body {
                req.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
                req.httpBody = try JSONSerialization.data(withJSONObject: body)
            }
        }

        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.serverError("Không nhận được phản hồi từ máy chủ.")
        }

        if http.statusCode == 401 {
            if let errObj = try? JSONDecoder().decode(JSONValue.self, from: data),
               let msg = errObj.objectValue?["error"]?.stringValue, !msg.isEmpty {
                throw APIError.serverError(msg)
            }
            throw APIError.unauthorized
        }

        if !(200...299).contains(http.statusCode) {
            if let errObj = try? JSONDecoder().decode(JSONValue.self, from: data),
               let msg = errObj.objectValue?["error"]?.stringValue, !msg.isEmpty {
                throw APIError.serverError(msg)
            }
            throw APIError.serverError("Lỗi máy chủ (HTTP \(http.statusCode)).")
        }

        do {
            return try JSONDecoder().decode(JSONValue.self, from: data)
        } catch {
            throw APIError.decodingError(error.localizedDescription)
        }
    }

    func downloadFile(_ path: String, queryItems: [URLQueryItem] = [], suggestedName: String) async throws -> URL {
        let url = try buildURL(path, queryItems: queryItems)
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue(Self.fixedUserAgent, forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw APIError.serverError("Không thể tải tệp tin từ máy chủ.")
        }

        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent(suggestedName)
        try data.write(to: fileURL, options: .atomic)
        return fileURL
    }

    func uploadMultipart(
        _ path: String,
        fileData: Data,
        fileName: String,
        mimeType: String,
        fields: [String: String]
    ) async throws -> JSONValue {
        let url = try buildURL(path)
        let boundary = "Boundary-\(UUID().uuidString)"
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue(Self.fixedUserAgent, forHTTPHeaderField: "User-Agent")
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        if !csrfToken.isEmpty {
            req.setValue(csrfToken, forHTTPHeaderField: "X-CSRF-Token")
        }

        var body = Data()
        for (key, value) in fields {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(value)\r\n".data(using: .utf8)!)
        }

        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
        body.append(fileData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        req.httpBody = body

        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.serverError("Không nhận được phản hồi từ máy chủ.")
        }
        if !(200...299).contains(http.statusCode) {
            if let errObj = try? JSONDecoder().decode(JSONValue.self, from: data),
               let msg = errObj.objectValue?["error"]?.stringValue, !msg.isEmpty {
                throw APIError.serverError(msg)
            }
            throw APIError.serverError("Tải lên thất bại (HTTP \(http.statusCode)).")
        }
        return try JSONDecoder().decode(JSONValue.self, from: data)
    }
}
