import Foundation

/// A normalized inline link.
public struct Link: Sendable, Equatable {
    public var destination: URL?
    public var rawDestination: String
    public var label: [Inline]
    /// An optional link title, e.g. the `"c"` in Markdown `[a](b "c")`. `nil` when absent
    /// or not applicable to the source format.
    public var title: String?
    public var span: SourceSpan?

    public init(
        destination: URL? = nil,
        rawDestination: String,
        label: [Inline],
        title: String? = nil,
        span: SourceSpan? = nil
    ) {
        self.destination = destination
        self.rawDestination = rawDestination
        self.label = label
        self.title = title
        self.span = span
    }
}
