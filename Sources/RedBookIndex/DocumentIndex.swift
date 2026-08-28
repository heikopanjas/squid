/// An index of known documents and their structural links.
public struct DocumentIndex: Sendable, Equatable {
    public var documentsByID: [DocumentID: DocumentSummary]
    public var linksBySource: [DocumentID: [DocumentLink]]
    public var linksByTarget: [DocumentID: [DocumentLink]]

    public init(
        documentsByID: [DocumentID: DocumentSummary] = [:],
        linksBySource: [DocumentID: [DocumentLink]] = [:],
        linksByTarget: [DocumentID: [DocumentLink]] = [:]
    ) {
        self.documentsByID = documentsByID
        self.linksBySource = linksBySource
        self.linksByTarget = linksByTarget
    }
}
