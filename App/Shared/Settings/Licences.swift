import Foundation

/// The notices that AetherEngine's docs/licensing.md asks an app to ship.
struct Licence: Identifiable {
    var name: String
    var terms: String
    var note: String
    /// The exact source this build uses.
    var source: String
    /// Text files in `Licences/`, without the extension.
    var files: [String]

    var id: String { name }

    // Keep the versions in step with Package.resolved. Scripts/check_project.py compares them.
    static let all = [
        Licence(
            name: "AetherEngine",
            terms: "LGPL 3.0 with App Store exception",
            note: "Used without changes. Copyright (C) 2026 Vincent Herbst.",
            source: "https://github.com/superuser404notfound/AetherEngine/tree/7.85.0",
            files: ["AetherEngine-LICENSE", "GPL-3.0"]
        ),
        Licence(
            name: "FFmpeg",
            terms: "LGPL 2.1 or later",
            note: "Dynamic frameworks from FFmpegBuild, which publishes its build script and patches.",
            source: "https://github.com/superuser404notfound/FFmpegBuild/tree/4.2.2",
            files: ["FFmpegBuild-NOTICES", "LGPL-2.1"]
        ),
        Licence(
            name: "dav1d",
            terms: "BSD 2-Clause",
            note: "AV1 decoder, part of FFmpegBuild.",
            source: "https://github.com/superuser404notfound/FFmpegBuild/tree/4.2.2",
            files: ["dav1d-BSD-2-Clause"]
        ),
        Licence(
            name: "zimg",
            terms: "WTFPL",
            note: "Image scaling, part of FFmpegBuild.",
            source: "https://github.com/superuser404notfound/FFmpegBuild/tree/4.2.2",
            files: ["zimg-WTFPL"]
        ),
        Licence(
            name: "libzvbi",
            terms: "LGPL 2.0 or later, ure.c under MIT",
            note: "Teletext, part of FFmpegBuild, which publishes its changes.",
            source: "https://github.com/superuser404notfound/FFmpegBuild/tree/4.2.2",
            files: ["LGPL-2.1", "libzvbi-ure-MIT"]
        ),
        Licence(
            name: "libdovi",
            terms: "MIT",
            note: "Copyright (c) quietvoid and contributors. Packaged by LibDovi.",
            source: "https://github.com/superuser404notfound/LibDovi/tree/2.2.0",
            files: ["LibDovi-LICENSE"]
        ),
        Licence(
            name: "LibTrueHD",
            terms: "MIT and Apache 2.0",
            note: "Includes the truehd and oamd crates, copyright Rainbaby and the truehdd contributors.",
            source: "https://github.com/superuser404notfound/LibTrueHD/tree/3.2.1",
            files: ["LibTrueHD-NOTICE", "LibTrueHD-LICENSE", "Apache-2.0"]
        ),
        Licence(
            name: "Anime4K",
            terms: "MIT",
            note: "Line-art scaler compiled into AetherEngine. Copyright (c) 2019-2021 bloc97.",
            source: "https://github.com/bloc97/Anime4K",
            files: ["Anime4K-LICENSE"]
        ),
    ]
}
