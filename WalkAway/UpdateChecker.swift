//
//  UpdateChecker.swift
//  WalkAway
//

import Foundation

/// Checks GitHub for a newer release and installs it. Nothing here runs on its own:
/// it only touches the network when the user clicks Check for Updates or Update.
enum UpdateChecker {
    private static let latestReleaseURL = URL(string: "https://api.github.com/repos/mrinesh/WalkAway/releases/latest")!
    /// The same one-line installer as in the README; it quits this app, replaces it, and relaunches it
    private static let installCommand = "curl -fsSL https://raw.githubusercontent.com/mrinesh/WalkAway/main/install.sh | bash"

    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// The newest release's version (e.g. "1.2.0"), without the leading "v".
    static func latestVersion() async throws -> String {
        struct Release: Decodable {
            let tagName: String
            enum CodingKeys: String, CodingKey { case tagName = "tag_name" }
        }
        var request = URLRequest(url: latestReleaseURL, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let release = try JSONDecoder().decode(Release.self, from: data)
        return release.tagName.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
    }

    /// Compares dotted version numbers numerically, so 1.10.0 is newer than 1.9.2 and 1.1 equals 1.1.0.
    static func isVersion(_ candidate: String, newerThan current: String) -> Bool {
        let parse = { (version: String) in version.split(separator: ".").map { Int($0) ?? 0 } }
        let a = parse(candidate), b = parse(current)
        for index in 0..<max(a.count, b.count) {
            let x = index < a.count ? a[index] : 0
            let y = index < b.count ? b[index] : 0
            if x != y { return x > y }
        }
        return false
    }

    /// Runs the installer in the background. It quits WalkAway, so this call effectively doesn't return.
    static func installLatest() throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = ["-c", installCommand]
        process.environment = ["PATH": "/usr/bin:/bin:/usr/sbin:/sbin"]
        // The installer outlives this app, so don't leave it writing into pipes nobody reads
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
    }
}
