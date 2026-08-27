/// Typography settings for inline and paragraph text.
public struct TextStyle: Sendable, Equatable {
    public var fontFamily: String
    public var fontSize: Double
    public var fontWeight: FontWeight
    public var lineHeight: LineHeight
    public var tracking: Double
    public var paragraphSpacingBefore: Double
    public var paragraphSpacingAfter: Double

    public init(
        fontFamily: String,
        fontSize: Double,
        fontWeight: FontWeight = .regular,
        lineHeight: LineHeight = .multiple(1.0),
        tracking: Double = 0.0,
        paragraphSpacingBefore: Double = 0.0,
        paragraphSpacingAfter: Double = 0.0
    ) {
        self.fontFamily = fontFamily
        self.fontSize = fontSize
        self.fontWeight = fontWeight
        self.lineHeight = lineHeight
        self.tracking = tracking
        self.paragraphSpacingBefore = paragraphSpacingBefore
        self.paragraphSpacingAfter = paragraphSpacingAfter
    }
}

/// Source-independent font weight values.
public enum FontWeight: Sendable, Equatable {
    case ultraLight
    case thin
    case light
    case regular
    case medium
    case semibold
    case bold
    case heavy
    case black
}

/// Line height expressed as either a multiplier or an absolute value.
public enum LineHeight: Sendable, Equatable {
    case multiple(Double)
    case fixed(Double)
}
