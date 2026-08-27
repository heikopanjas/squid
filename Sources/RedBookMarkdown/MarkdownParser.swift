import RedBookCore

/// A hand-written Markdown parser entry point.
public struct MarkdownParser: Parser, Sendable {
    public init() {}

    public func parse(_ source: String) throws -> MarkdownSyntaxTree {
        MarkdownSyntaxTree(source: source)
    }
}
