import Foundation

/// A normalized inline-level document unit.
public enum Inline: Sendable, Equatable {
    case text(String)
    case emphasis([Inline])
    case strong([Inline])
    case code(String)
    case link(Link)
    case image(Image)
    case lineBreak(SourceSpan?)
    case raw(RawInline)
}

/// A normalized inline link.
public struct Link: Sendable, Equatable {
    public var destination: URL?
    public var rawDestination: String
    public var label: [Inline]
    public var span: SourceSpan?

    public init(destination: URL? = nil, rawDestination: String, label: [Inline], span: SourceSpan? = nil) {
        self.destination = destination
        self.rawDestination = rawDestination
        self.label = label
        self.span = span
    }
}

/// A normalized image reference.
public struct Image: Sendable, Equatable {
    public var source: URL?
    public var rawSource: String
    public var altText: [Inline]
    public var span: SourceSpan?

    public init(source: URL? = nil, rawSource: String, altText: [Inline], span: SourceSpan? = nil) {
        self.source = source
        self.rawSource = rawSource
        self.altText = altText
        self.span = span
    }
}

/// A source-specific inline retained when no normalized equivalent exists yet.
public struct RawInline: Sendable, Equatable {
    public var format: SourceFormat
    public var text: String
    public var span: SourceSpan?

    public init(format: SourceFormat, text: String, span: SourceSpan? = nil) {
        self.format = format
        self.text = text
        self.span = span
    }
}
