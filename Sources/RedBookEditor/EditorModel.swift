import RedBookCore
import RedBookIndex
import RedBookReferences
import RedBookStyle

/// A document-centered editor model that keeps semantic content separate from presentation state.
public struct EditorModel: Sendable, Equatable {
    public var document: Document
    public var styleRules: [StyleRule]
    public var documentIndex: DocumentIndex
    public var quotedReferences: [QuotedReference]

    public init(
        document: Document = Document(),
        styleRules: [StyleRule] = [],
        documentIndex: DocumentIndex = DocumentIndex(),
        quotedReferences: [QuotedReference] = []
    ) {
        self.document = document
        self.styleRules = styleRules
        self.documentIndex = documentIndex
        self.quotedReferences = quotedReferences
    }
}
