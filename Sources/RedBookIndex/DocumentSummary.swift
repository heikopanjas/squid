/// Compact metadata for an indexed document.
public struct DocumentSummary: Sendable, Equatable {
    public var id: DocumentID
    public var title: String?

    public init(id: DocumentID, title: String? = nil) {
        self.id = id
        self.title = title
    }
}
