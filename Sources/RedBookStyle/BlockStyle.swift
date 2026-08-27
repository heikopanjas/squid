/// Layout settings for block-level rendering.
public struct BlockStyle: Sendable, Equatable {
    public var marginBefore: Double
    public var marginAfter: Double
    public var indent: Double

    public init(marginBefore: Double = 0.0, marginAfter: Double = 0.0, indent: Double = 0.0) {
        self.marginBefore = marginBefore
        self.marginAfter = marginAfter
        self.indent = indent
    }
}
