import Foundation

@main struct ReleaseTests {
    static func main() async throws {
        let tags = ["v0.1.7-alpha","0.1.7-alpha.2","v0.1.7-beta","0.1.7-rc","v0.1.7","v0.1.10-alpha","v1.0.0"]
        let versions = tags.compactMap(ReleaseVersion.init)
        precondition(versions.count == tags.count && versions.reversed().sorted() == versions)
        precondition(ReleaseVersion("0.1.8-alpha") == ReleaseVersion("v0.1.8-alpha"))
        precondition(ReleaseVersion("invalid") == nil)
        let sample = Data(#"[{"tag_name":"v3.0.0","draft":true},{"tag_name":"v0.1.10-alpha","draft":false},{"tag_name":"v0.1.9","draft":false}]"#.utf8)
        let best = try GitHubReleases.newest(in: sample)
        precondition(best.tag == "v0.1.10-alpha")
        precondition((try? GitHubReleases.newest(in: Data("[]".utf8))) == nil)
        if CommandLine.arguments.contains("--live") {
            let live = try await GitHubReleases.fetch()
            print("GitHub:", live.tag)
        }
        print("PASS: release ordering, drafts and empty response")
    }
}
