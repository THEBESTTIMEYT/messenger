import Foundation

class HTTPClient {

    private static let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        cfg.urlCache = nil
        return URLSession(configuration: cfg)
    }()

    static func get(url: String, headers: [String: String] = [:], timeout: Int = 30, completion: @escaping (Data?, Error?) -> Void) {
        send(method: "GET", url: url, headers: headers, body: nil, timeout: timeout, completion: completion)
    }

    static func post(url: String, headers: [String: String] = [:], body: [String: Any], completion: @escaping (Data?, Error?) -> Void) {
        var allHeaders = headers
        allHeaders["Content-Type"] = "application/json"
        let bodyData = (try? JSONSerialization.data(withJSONObject: body, options: [])) ?? Data()
        send(method: "POST", url: url, headers: allHeaders, body: bodyData, timeout: 30, completion: completion)
    }

    static func put(url: String, headers: [String: String] = [:], body: [String: Any], completion: @escaping (Data?, Error?) -> Void) {
        var allHeaders = headers
        allHeaders["Content-Type"] = "application/json"
        let bodyData = (try? JSONSerialization.data(withJSONObject: body, options: [])) ?? Data()
        send(method: "PUT", url: url, headers: allHeaders, body: bodyData, timeout: 30, completion: completion)
    }

    private static func send(method: String, url: String, headers: [String: String], body: Data?, timeout: Int, completion: @escaping (Data?, Error?) -> Void) {
        guard let reqURL = URL(string: url) else {
            completion(nil, makeError("Invalid URL: \(url)"))
            return
        }
        var req = URLRequest(url: reqURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: TimeInterval(timeout))
        req.httpMethod = method
        req.httpBody = body
        for (k, v) in headers {
            req.setValue(v, forHTTPHeaderField: k)
        }
        let task = session.dataTask(with: req) { data, _, error in
            DispatchQueue.main.async {
                if let err = error {
                    completion(nil, err)
                } else if let respData = data {
                    completion(respData, nil)
                } else {
                    completion(nil, makeError("Empty response from server"))
                }
            }
        }
        task.resume()
    }

    private static func makeError(_ message: String) -> NSError {
        return NSError(domain: "HTTPClient", code: -1, userInfo: [NSLocalizedDescriptionKey: message])
    }
}

