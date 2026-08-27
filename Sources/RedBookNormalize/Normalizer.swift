import RedBookCore
import RedBookMarkdown
import RedBookOrg

/// Converts source-specific syntax trees into RedBook's normalized semantic model.
public struct Normalizer: Sendable {
    public init() {}

    public func normalize(org syntaxTree: OrgSyntaxTree) -> Document {
        Document()
    }

    public func normalize(markdown syntaxTree: MarkdownSyntaxTree) -> Document {
        Document()
    }
}
