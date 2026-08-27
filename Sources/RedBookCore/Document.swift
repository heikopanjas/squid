/// A normalized RedBook document independent of its source syntax.
public struct Document: Sendable, Equatable {
    public var metadata: Metadata
    public var blocks: [Block]

    public init(metadata: Metadata = Metadata(), blocks: [Block] = []) {
        self.metadata = metadata
        self.blocks = blocks
    }
}

/// Document-level metadata normalized from source-specific formats.
public struct Metadata: Sendable, Equatable {
    public var fields: [String: String]

    public init(fields: [String: String] = [:]) {
        self.fields = fields
    }
}
