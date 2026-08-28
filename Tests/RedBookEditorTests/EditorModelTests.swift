import Testing
import RedBookCore
import RedBookIndex
import RedBookReferences
import RedBookStyle
@testable import RedBookEditor

struct EditorModelTests {

    @Test
    func defaultsToEmptyDocumentAndEmptyCollections() {
        let model = EditorModel()
        #expect(model.document == Document())
        #expect(model.styleRules.isEmpty == true)
        #expect(model.documentIndex == DocumentIndex())
        #expect(model.quotedReferences.isEmpty == true)
    }

    @Test
    func explicitValuesAreRetained() {
        let document = Document(blocks: [.paragraph(Paragraph(inlines: [.text("hi")]))])
        let styleRules = [StyleRule(selector: .document)]
        let index = DocumentIndex(documentsByID: [DocumentID(rawValue: "x"): DocumentSummary(id: DocumentID(rawValue: "x"))])
        let quotes = [QuotedReference(target: .unresolved("x"), displayMode: .inline)]

        let model = EditorModel(document: document, styleRules: styleRules, documentIndex: index, quotedReferences: quotes)
        #expect(model.document == document)
        #expect(model.styleRules == styleRules)
        #expect(model.documentIndex == index)
        #expect(model.quotedReferences == quotes)
    }

    @Test
    func equatable() {
        #expect(EditorModel() == EditorModel())
        #expect(EditorModel(styleRules: [StyleRule(selector: .document)]) != EditorModel())
    }
}
