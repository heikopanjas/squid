import RedBookCore

/// An inline-level node in the loss-preserving org syntax tree.
public enum OrgInline: Sendable, Equatable {
    case text(OrgText)
    case link(OrgLink)
}
