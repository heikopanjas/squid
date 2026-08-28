import RedBookCore

/// A hand-written Markdown parser producing a loss-preserving `MarkdownSyntaxTree`.
public struct MarkdownParser: Parser, Sendable {
    public init() {}

    public func parse(_ source: String) throws -> MarkdownSyntaxTree {
        let nodes = MarkdownBlockParser().parse(source)
        return MarkdownSyntaxTree(source: source, nodes: nodes)
    }
}
