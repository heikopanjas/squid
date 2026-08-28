// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "RedBook",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "RedBook",
            targets: [
                "RedBookCore",
                "RedBookOrg",
                "RedBookMarkdown",
                "RedBookNormalize",
                "RedBookStyle",
                "RedBookIndex",
                "RedBookReferences",
                "RedBookEditor"
            ]
        )
    ],
    targets: [
        .target(name: "RedBookCore"),
        .target(
            name: "RedBookOrg",
            dependencies: ["RedBookCore"]
        ),
        .target(
            name: "RedBookMarkdown",
            dependencies: ["RedBookCore"]
        ),
        .target(
            name: "RedBookNormalize",
            dependencies: ["RedBookCore", "RedBookOrg", "RedBookMarkdown"]
        ),
        .target(
            name: "RedBookStyle",
            dependencies: ["RedBookCore"]
        ),
        .target(
            name: "RedBookIndex",
            dependencies: ["RedBookCore"]
        ),
        .target(
            name: "RedBookReferences",
            dependencies: ["RedBookCore", "RedBookIndex"]
        ),
        .target(
            name: "RedBookEditor",
            dependencies: ["RedBookCore", "RedBookStyle", "RedBookIndex", "RedBookReferences"]
        ),
        .testTarget(
            name: "RedBookCoreTests",
            dependencies: ["RedBookCore"]
        ),
        .testTarget(
            name: "RedBookOrgTests",
            dependencies: ["RedBookOrg", "RedBookCore"]
        ),
        .testTarget(
            name: "RedBookMarkdownTests",
            dependencies: ["RedBookMarkdown", "RedBookCore"]
        ),
        .testTarget(
            name: "RedBookNormalizeTests",
            dependencies: ["RedBookNormalize", "RedBookOrg", "RedBookMarkdown", "RedBookCore"]
        ),
        .testTarget(
            name: "RedBookStyleTests",
            dependencies: ["RedBookStyle"]
        ),
        .testTarget(
            name: "RedBookIndexTests",
            dependencies: ["RedBookIndex", "RedBookCore"]
        ),
        .testTarget(
            name: "RedBookReferencesTests",
            dependencies: ["RedBookReferences", "RedBookIndex", "RedBookCore"]
        ),
        .testTarget(
            name: "RedBookEditorTests",
            dependencies: ["RedBookEditor", "RedBookCore", "RedBookStyle", "RedBookIndex", "RedBookReferences"]
        )
    ],
    swiftLanguageModes: [.v6]
)
