import Foundation

/// A normalized link destination.
public enum LinkTarget: Sendable, Equatable {
    case document(DocumentID)
    case path(String)
    case url(URL)
    case unresolved(String)
}
