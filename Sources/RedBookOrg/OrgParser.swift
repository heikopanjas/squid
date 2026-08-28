import RedBookCore

/// A hand-written org-mode parser producing a loss-preserving `OrgSyntaxTree`.
public struct OrgParser: Parser, Sendable {
    public var configuration: OrgParserConfiguration

    public init(configuration: OrgParserConfiguration = .default) {
        self.configuration = configuration
    }

    public func parse(_ source: String) throws -> OrgSyntaxTree {
        let nodes = OrgBlockParser(configuration: self.configuration).parse(source)
        return OrgSyntaxTree(source: source, nodes: nodes)
    }
}
