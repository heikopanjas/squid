import Foundation
import Testing
import RedBookIndex
@testable import RedBookReferences

struct ReferenceTargetTests {

    @Test
    func fragmentIDIsHashableAndRawValuePreserving() {
        let a = FragmentID(rawValue: "same")
        let b = FragmentID(rawValue: "same")
        let c = FragmentID(rawValue: "different")
        #expect(a == b)
        #expect(a != c)
        #expect(a.rawValue == "same")
    }

    @Test
    func headingIDIsHashableAndRawValuePreserving() {
        let a = HeadingID(rawValue: "same")
        let b = HeadingID(rawValue: "same")
        let c = HeadingID(rawValue: "different")
        #expect(a == b)
        #expect(a != c)
        #expect(a.rawValue == "same")
    }

    @Test
    func referenceTargetCasesAreDistinct() throws {
        let docID = DocumentID(rawValue: "doc")
        let headingID = HeadingID(rawValue: "heading")
        let fragmentID = FragmentID(rawValue: "fragment")
        let url = try #require(URL(string: "https://example.com"))

        #expect(ReferenceTarget.document(docID) != ReferenceTarget.section(docID, headingID))
        #expect(ReferenceTarget.section(docID, headingID) != ReferenceTarget.fragment(docID, fragmentID))
        #expect(ReferenceTarget.fragment(docID, fragmentID) != ReferenceTarget.url(url))
        #expect(ReferenceTarget.url(url) != ReferenceTarget.unresolved("x"))
        #expect(ReferenceTarget.unresolved("x") == ReferenceTarget.unresolved("x"))
        #expect(ReferenceTarget.document(docID) == ReferenceTarget.document(docID))
        #expect(ReferenceTarget.section(docID, headingID) == ReferenceTarget.section(docID, headingID))
        #expect(ReferenceTarget.fragment(docID, fragmentID) == ReferenceTarget.fragment(docID, fragmentID))
        #expect(ReferenceTarget.url(url) == ReferenceTarget.url(url))
    }
}
