/// Rendering choices for quoted inclusions.
public enum QuoteDisplayMode: Sendable, Equatable {
    case inline
    case blockQuote
    case excerpt(maxLength: Int?)
    case full
}
