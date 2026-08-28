import RedBookCore

/// An inline-level node in the loss-preserving Markdown syntax tree.
public enum MarkdownInline: Sendable, Equatable {
    case text(MarkdownText)
    case link(MarkdownLink)
}
