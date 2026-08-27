import Foundation
import RedBookIndex

/// A stable fragment identity inside a document.
public struct FragmentID: Sendable, Hashable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// A stable heading identity inside a document.
public struct HeadingID: Sendable, Hashable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

/// A normalized target for document, section, fragment, and external references.
public enum ReferenceTarget: Sendable, Equatable {
    case document(DocumentID)
    case section(DocumentID, HeadingID)
    case fragment(DocumentID, FragmentID)
    case url(URL)
    case unresolved(String)
}
