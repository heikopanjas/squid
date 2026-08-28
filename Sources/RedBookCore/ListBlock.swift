/// A normalized list with ordered or unordered items.
public struct ListBlock: Sendable, Equatable {
    public var kind: ListKind
    public var items: [ListItem]
    public var span: SourceSpan?

    public init(kind: ListKind, items: [ListItem], span: SourceSpan? = nil) {
        self.kind = kind
        self.items = items
        self.span = span
    }
}
