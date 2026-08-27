import RedBookCore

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

/// A stable document identity.
public struct DocumentID: Sendable, Hashable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// Compact metadata for an indexed document.
public struct DocumentSummary: Sendable, Equatable {
    public var id: DocumentID
    public var title: String?

    public init(id: DocumentID, title: String? = nil) {
        self.id = id
        self.title = title
    }
}
