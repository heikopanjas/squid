import Foundation
import RedBookIndex

/// A normalized target for document, section, fragment, and external references.
public enum ReferenceTarget: Sendable, Equatable {
    case document(DocumentID)
    case section(DocumentID, HeadingID)
    case fragment(DocumentID, FragmentID)
    case url(URL)
    case unresolved(String)
}
