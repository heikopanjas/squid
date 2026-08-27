import RedBookCore

/// A hand-written org-mode parser entry point.
public struct OrgParser: Parser, Sendable {
    public init() {}

    public func parse(_ source: String) throws -> OrgSyntaxTree {
        OrgSyntaxTree(source: source)
    }
}
