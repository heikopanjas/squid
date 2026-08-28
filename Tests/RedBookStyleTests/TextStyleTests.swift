import Testing
@testable import RedBookStyle

struct TextStyleTests {

    @Test
    func defaultsApply() {
        let style = TextStyle(fontFamily: "Georgia", fontSize: 16)
        #expect(style.fontWeight == .regular)
        #expect(style.lineHeight == .multiple(1.0))
        #expect(style.tracking == 0.0)
        #expect(style.paragraphSpacingBefore == 0.0)
        #expect(style.paragraphSpacingAfter == 0.0)
    }

    @Test
    func explicitValuesAreRetained() {
        let style = TextStyle(
            fontFamily: "Georgia", fontSize: 16, fontWeight: .bold, lineHeight: .fixed(20),
            tracking: 0.5, paragraphSpacingBefore: 4, paragraphSpacingAfter: 8
        )
        #expect(style.fontWeight == .bold)
        #expect(style.lineHeight == .fixed(20))
        #expect(style.tracking == 0.5)
    }

    @Test
    func equatable() {
        let a = TextStyle(fontFamily: "Georgia", fontSize: 16)
        let b = TextStyle(fontFamily: "Georgia", fontSize: 16)
        let c = TextStyle(fontFamily: "Helvetica", fontSize: 16)
        #expect(a == b)
        #expect(a != c)
    }

    @Test
    func fontWeightCasesAreDistinct() {
        #expect(FontWeight.ultraLight != FontWeight.thin)
        #expect(FontWeight.light != FontWeight.regular)
        #expect(FontWeight.medium != FontWeight.semibold)
        #expect(FontWeight.bold != FontWeight.heavy)
        #expect(FontWeight.heavy != FontWeight.black)
        #expect(FontWeight.regular == FontWeight.regular)
    }

    @Test
    func lineHeightCasesAreDistinct() {
        #expect(LineHeight.multiple(1.0) != LineHeight.fixed(1.0))
        #expect(LineHeight.multiple(1.0) == LineHeight.multiple(1.0))
    }
}
