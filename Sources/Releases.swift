import Foundation

enum Project {
    static let repository = "Vintage-Player/RoastBridge"
    static let homepage = URL(string: "https://github.com/\(repository)")!
    static let releases = homepage.appendingPathComponent("releases")
    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    static let installed = "\(version)-alpha"
}

struct ReleaseVersion: Comparable {
    private let parts: [Int]
    let tag: String

    // Accept the project's vX.Y.Z[-alpha|-beta|-rc][.N] tags and stable releases.
    init?(_ tag: String) {
        let pattern = #"^v?([0-9]+)\.([0-9]+)\.([0-9]+)(?:-(alpha|beta|rc)(?:\.([0-9]+))?)?$"#
        let expression = try! NSRegularExpression(pattern: pattern)
        let range = NSRange(tag.startIndex..., in: tag)
        guard let match = expression.firstMatch(in: tag, range: range), match.range == range else { return nil }
        func field(_ index: Int) -> String {
            guard let range = Range(match.range(at: index), in: tag) else { return "" }
            return String(tag[range])
        }
        let stages = ["alpha", "beta", "rc", ""]
        guard let major = Int(field(1)), let minor = Int(field(2)), let patch = Int(field(3)),
              let stage = stages.firstIndex(of: field(4)),
              let sequence = Int(field(5).isEmpty ? "0" : field(5)) else { return nil }
        parts = [major, minor, patch, stage, sequence]
        self.tag = tag
    }

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.parts == rhs.parts }
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.parts.lexicographicallyPrecedes(rhs.parts) }
}

enum GitHubReleases {
    private struct Release: Decodable {
        let tag_name: String
        let draft: Bool
    }

    static func newest(in data: Data) throws -> ReleaseVersion {
        let releases = try JSONDecoder().decode([Release].self, from: data)
        guard let version = releases.filter({ !$0.draft }).compactMap({ ReleaseVersion($0.tag_name) }).max()
        else { throw URLError(.cannotParseResponse) }
        return version
    }

    static func fetch() async throws -> ReleaseVersion {
        // The latest endpoint omits prereleases, including RoastBridge alpha builds.
        let url = URL(string: "https://api.github.com/repos/\(Project.repository)/releases?per_page=100")!
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
        request.setValue("RoastBridge", forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try newest(in: data)
    }
}
