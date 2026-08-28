import Testing
import RedBookCore
@testable import RedBookReferences

struct QuotedReferenceTests {

    @Test
    func defaultsToNilCitationAndSpan() {
        let reference = QuotedReference(target: .unresolved("x"), displayMode: .inline)
        #expect(reference.citation == nil)
        #expect(reference.span == nil)
    }

    @Test
    func explicitValuesAreRetained() {
        let span = SourceSpan(start: .start, end: .start)
        let citation = CitationStyle(label: "cite")
        let reference = QuotedReference(target: .unresolved("x"), displayMode: .full, citation: citation, span: span)
        #expect(reference.citation == citation)
        #expect(reference.span == span)
    }

    @Test
    func equatable() {
        let a = QuotedReference(target: .unresolved("x"), displayMode: .inline)
        let b = QuotedReference(target: .unresolved("x"), displayMode: .inline)
        let c = QuotedReference(target: .unresolved("x"), displayMode: .blockQuote)
        #expect(a == b)
        #expect(a != c)
    }

    @Test
    func quoteDisplayModeCasesAreDistinct() {
        #expect(QuoteDisplayMode.inline != QuoteDisplayMode.blockQuote)
        #expect(QuoteDisplayMode.blockQuote != QuoteDisplayMode.excerpt(maxLength: 10))
        #expect(QuoteDisplayMode.excerpt(maxLength: 10) != QuoteDisplayMode.excerpt(maxLength: 20))
        #expect(QuoteDisplayMode.excerpt(maxLength: nil) != QuoteDisplayMode.full)
        #expect(QuoteDisplayMode.full == QuoteDisplayMode.full)
    }

    @Test
    func citationStyleDefaultsToNilLabel() {
        #expect(CitationStyle().label == nil)
    }

    @Test
    func citationStyleEquatable() {
        #expect(CitationStyle(label: "a") == CitationStyle(label: "a"))
        #expect(CitationStyle(label: "a") != CitationStyle(label: "b"))
    }
}
