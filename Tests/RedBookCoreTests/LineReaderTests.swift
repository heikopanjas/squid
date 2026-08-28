import Testing
@testable import RedBookCore

struct LineReaderTests {

    @Test
    func peekAdvanceAndSeekNavigateLines() {
        var reader = LineReader("a\nb\nc")
        #expect(reader.peek()?.text == "a")
        #expect(reader.peek(1)?.text == "b")
        #expect(reader.advance()?.text == "a")
        #expect(reader.peek()?.text == "b")
        reader.seek(to: 2)
        #expect(reader.peek()?.text == "c")
        #expect(reader.isAtEnd == false)
        reader.advance()
        #expect(reader.isAtEnd == true)
        #expect(reader.peek() == nil)
        #expect(reader.advance() == nil)
    }

    @Test
    func peekOutOfRangeReturnsNil() {
        let reader = LineReader("a")
        #expect(reader.peek(-1) == nil)
        #expect(reader.peek(1) == nil)
    }

    @Test
    func locationTracksCurrentLineStart() {
        var reader = LineReader("ab\ncd")
        #expect(reader.location == .start)
        reader.advance()
        #expect(reader.location.line == 2)
    }

    @Test
    func endLocationIsFinalLineEnd() {
        let reader = LineReader("ab\ncd")
        #expect(reader.endLocation.utf8Offset == 5)
    }

    @Test
    func locationAtEndFallsBackToEndLocation() {
        var reader = LineReader("ab")
        reader.advance()
        #expect(reader.location == reader.endLocation)
    }

    @Test
    func emptySourceReaderIsImmediatelyAtEnd() {
        let reader = LineReader("")
        #expect(reader.isAtEnd == true)
        #expect(reader.location == .start)
        #expect(reader.endLocation == .start)
    }

    @Test
    func initFromPreSplitLinesMatchesSourceInit() {
        let lines = SourceLine.split("a\nb")
        let reader = LineReader(lines: lines)
        #expect(reader.lines == lines)
        #expect(reader.position == 0)
    }
}
