import SquidCore

/// A block-level node in the loss-preserving org syntax tree.
///
/// `OrgNode.split` guarantees that consecutive nodes' `fullSpan`s tile the
/// source with no gaps or overlaps: `.blank` and `.unknown` exist so that
/// every physical line is represented by exactly one node.
public enum OrgNode: Sendable, Equatable {
    case heading(OrgHeading)
    case paragraph(OrgParagraph)
    case sourceBlock(OrgSourceBlock)
    case list(OrgList)
    case blank(OrgBlankLines)
    case unknown(OrgUnknownLines)
}

extension OrgNode {
    public var fullSpan: SourceSpan {
        switch self {
            case .heading(let node):
                return node.fullSpan
            case .paragraph(let node):
                return node.fullSpan
            case .sourceBlock(let node):
                return node.fullSpan
            case .list(let node):
                return node.fullSpan
            case .blank(let node):
                return node.fullSpan
            case .unknown(let node):
                return node.fullSpan
        }
    }
}
