import RedBookCore

/// Splits Markdown source into `MarkdownNode`s, line by line.
///
/// Mirrors `OrgBlockParser`'s dispatch shape: unrecognized constructs (lists,
/// block quotes, thematic breaks, setext underlines, indented code, HTML
/// blocks) route to `.unknown` rather than being absorbed into a paragraph.
/// A continuation line immediately after an `.unknown` line is not merged
/// into it — it is reclassified on its own, most often becoming a paragraph.
struct MarkdownBlockParser {
    func parse(_ source: String) -> [MarkdownNode] {
        var reader = LineReader(source)
        var nodes: [MarkdownNode] = []

        while let line = reader.peek() {
            if line.isBlank == true {
                nodes.append(.blank(Self.consumeBlank(line, &reader)))
                continue
            }
            if let heading = Self.parseHeading(line) {
                reader.advance()
                nodes.append(.heading(heading))
                continue
            }
            if let opening = Self.fencedCodeBlockOpening(line) {
                nodes.append(.fencedCodeBlock(Self.parseFencedCodeBlock(line, opening, &reader)))
                continue
            }
            if Self.isOutOfScopeBlockStarter(line) == true {
                reader.advance()
                nodes.append(.unknown(MarkdownUnknownLines(text: String(line.text), span: line.span, fullSpan: line.fullSpan)))
                continue
            }
            nodes.append(.paragraph(Self.consumeParagraph(line, &reader)))
        }

        return nodes
    }

    // MARK: - Blank lines

    /// `firstLine` is the caller's already-peeked, already-confirmed-blank line;
    /// this function advances the reader past it and any further blank lines.
    private static func consumeBlank(_ firstLine: SourceLine, _ reader: inout LineReader) -> MarkdownBlankLines {
        reader.advance()
        var lastLine = firstLine
        var count = 1
        while let line = reader.peek(), line.isBlank == true {
            lastLine = line
            count += 1
            reader.advance()
        }
        return MarkdownBlankLines(lineCount: count, span: SourceSpan(start: firstLine.fullSpan.start, end: lastLine.fullSpan.end))
    }

    // MARK: - Paragraphs

    /// `firstLine` is the caller's already-peeked, already-confirmed-paragraph-starting
    /// line; this function advances the reader past it and any further paragraph lines.
    private static func consumeParagraph(_ firstLine: SourceLine, _ reader: inout LineReader) -> MarkdownParagraph {
        reader.advance()
        var lines: [SourceLine] = [firstLine]
        var lastLine = firstLine
        while let line = reader.peek(),
            line.isBlank == false,
            Self.parseHeading(line) == nil,
            Self.fencedCodeBlockOpening(line) == nil,
            Self.isOutOfScopeBlockStarter(line) == false
        {
            lines.append(line)
            lastLine = line
            reader.advance()
        }

        var text = ""
        for (index, line) in lines.enumerated() {
            text += line.text
            if index < lines.count - 1 {
                text += line.terminator
            }
        }

        let span = SourceSpan(start: firstLine.span.start, end: lastLine.span.end)
        let fullSpan = SourceSpan(start: firstLine.fullSpan.start, end: lastLine.fullSpan.end)
        // `text` is never empty here: a line with empty text is whitespace-only,
        // so it is classified `.isBlank` before ever reaching this function.
        let inlines = MarkdownInlineParser.parse(Substring(text), startingAt: span.start)
        return MarkdownParagraph(inlines: inlines, span: span, fullSpan: fullSpan)
    }

    // MARK: - ATX headings

    static func parseHeading(_ line: SourceLine) -> MarkdownHeading? {
        guard line.leadingSpaceCount <= 3 else {
            return nil
        }

        var scanner = SourceScanner(line.text, startingAt: line.span.start)
        scanner.advance(while: { $0 == " " })
        let markerStart = scanner.location
        let hashes = scanner.advance(while: { $0 == "#" })
        guard (1...6).contains(hashes.count) == true else {
            return nil
        }
        let markerSpan = scanner.span(from: markerStart)

        if scanner.isAtEnd == false {
            guard scanner.current == " " else {
                return nil
            }
            scanner.advance()
        }

        let restStart = scanner.location
        let restStartIndex = scanner.index

        var words: [(text: Substring, endIndex: Substring.Index, start: SourceLocation, end: SourceLocation)] = []
        while scanner.isAtEnd == false {
            scanner.advance(while: { $0 == " " })
            guard scanner.isAtEnd == false else {
                break
            }
            let wordStart = scanner.location
            let wordText = scanner.advance(while: { $0 != " " })
            words.append((wordText, scanner.index, wordStart, scanner.location))
        }
        let restSpan = SourceSpan(start: restStart, end: scanner.location)

        var closingSequenceSpan: SourceSpan?
        let titleText: Substring
        let titleSpan: SourceSpan

        if let lastWord = words.last, lastWord.text.isEmpty == false, lastWord.text.allSatisfy({ $0 == "#" }) == true {
            closingSequenceSpan = SourceSpan(start: lastWord.start, end: lastWord.end)
            if words.count == 1 {
                titleText = line.text[restStartIndex..<restStartIndex]
                titleSpan = SourceSpan(start: restStart, end: restStart)
            } else {
                let priorWord = words[words.count - 2]
                titleText = line.text[restStartIndex..<priorWord.endIndex]
                titleSpan = SourceSpan(start: restStart, end: priorWord.end)
            }
        } else {
            titleText = line.text[restStartIndex..<scanner.index]
            titleSpan = restSpan
        }

        let title: [MarkdownInline] = titleText.isEmpty == true ? [] : MarkdownInlineParser.parse(titleText, startingAt: titleSpan.start)

        return MarkdownHeading(
            level: hashes.count,
            markerSpan: markerSpan,
            title: title,
            titleSpan: titleSpan,
            closingSequenceSpan: closingSequenceSpan,
            indentation: line.leadingSpaceCount,
            span: line.span,
            fullSpan: line.fullSpan
        )
    }

    // MARK: - Fenced code blocks

    static func fencedCodeBlockOpening(_ line: SourceLine) -> (character: Character, length: Int)? {
        guard line.leadingSpaceCount <= 3 else {
            return nil
        }
        var scanner = SourceScanner(line.text, startingAt: line.span.start)
        scanner.advance(while: { $0 == " " })
        guard let character = scanner.current, character == "`" || character == "~" else {
            return nil
        }
        let run = scanner.advance(while: { $0 == character })
        guard run.count >= 3 else {
            return nil
        }

        if character == "`" {
            // A backtick info string may not itself contain a backtick.
            guard line.text[scanner.index...].contains("`") == false else {
                return nil
            }
        }
        return (character, run.count)
    }

    /// `beginLine`/`opening` are the caller's already-peeked line and its
    /// already-computed fence character/length; this function advances the
    /// reader past the opening fence, the body, and the closing fence.
    private static func parseFencedCodeBlock(
        _ beginLine: SourceLine,
        _ opening: (character: Character, length: Int),
        _ reader: inout LineReader
    ) -> MarkdownFencedCodeBlock {
        var scanner = SourceScanner(beginLine.text, startingAt: beginLine.span.start)
        scanner.advance(while: { $0 == " " })
        scanner.advance(while: { $0 == opening.character })

        let infoStartIndex = scanner.index
        let infoStart = scanner.location
        scanner.advanceToEnd()
        let infoString = beginLine.text[infoStartIndex..<scanner.index]
        let infoStringSpan: SourceSpan? = infoString.isEmpty == true ? nil : SourceSpan(start: infoStart, end: scanner.location)

        let indentation = beginLine.leadingSpaceCount
        // The whole opening line (fence + info string), mirroring OrgSourceBlock.beginSpan.
        let openingFenceSpan = beginLine.span
        let beginFullSpan = beginLine.fullSpan
        reader.advance()

        var bodyLines: [SourceLine] = []
        var closingFenceSpan: SourceSpan?
        var closingFullSpan: SourceSpan?

        while let line = reader.peek() {
            if Self.isClosingFence(line, character: opening.character, minimumLength: opening.length) == true {
                closingFenceSpan = line.span
                closingFullSpan = line.fullSpan
                reader.advance()
                break
            }
            bodyLines.append(line)
            reader.advance()
        }

        var body = ""
        for line in bodyLines {
            body += line.text
            body += line.terminator
        }

        let bodySpan: SourceSpan?
        if let firstBodyLine = bodyLines.first, let lastBodyLine = bodyLines.last {
            bodySpan = SourceSpan(start: firstBodyLine.span.start, end: lastBodyLine.span.end)
        } else {
            bodySpan = nil
        }

        let contentEnd = closingFenceSpan?.end ?? bodyLines.last?.span.end ?? openingFenceSpan.end
        let fullEnd = closingFullSpan?.end ?? bodyLines.last?.fullSpan.end ?? beginFullSpan.end

        return MarkdownFencedCodeBlock(
            fenceCharacter: opening.character,
            fenceLength: opening.length,
            indentation: indentation,
            infoString: String(infoString),
            infoStringSpan: infoStringSpan,
            body: body,
            bodySpan: bodySpan,
            openingFenceSpan: openingFenceSpan,
            closingFenceSpan: closingFenceSpan,
            span: SourceSpan(start: openingFenceSpan.start, end: contentEnd),
            fullSpan: SourceSpan(start: beginFullSpan.start, end: fullEnd)
        )
    }

    private static func isClosingFence(_ line: SourceLine, character: Character, minimumLength: Int) -> Bool {
        guard line.leadingSpaceCount <= 3 else {
            return false
        }
        var scanner = SourceScanner(line.text, startingAt: line.span.start)
        scanner.advance(while: { $0 == " " })
        guard scanner.current == character else {
            return false
        }
        let run = scanner.advance(while: { $0 == character })
        guard run.count >= minimumLength else {
            return false
        }
        scanner.advance(while: { $0 == " " })
        return scanner.isAtEnd
    }

    // MARK: - Out-of-scope constructs

    static func isOutOfScopeBlockStarter(_ line: SourceLine) -> Bool {
        if line.leadingSpaceCount >= 4 {
            return true // indented code block
        }

        let content = line.text.drop(while: { $0 == " " })
        guard let first = content.first else {
            return false
        }

        switch first {
        case ">", "<":
            return true
        case "+":
            return content.dropFirst().first == " "
        case "-", "*":
            if content.dropFirst().first == " " {
                return true
            }
            return Self.isBreakOrUnderlineLine(content)
        case "_", "=":
            return Self.isBreakOrUnderlineLine(content)
        default:
            return first.isNumber == true && Self.isOrderedListMarker(content) == true
        }
    }

    /// A thematic break (`---`, `***`, `___`) or a setext heading underline
    /// (`===`, `---`): the trimmed line is one repeated character from `-_*=`.
    private static func isBreakOrUnderlineLine(_ content: Substring) -> Bool {
        let trimmed = content.reversed().drop(while: { $0 == " " })
        guard let first = trimmed.first, "-_*=".contains(first) == true else {
            return false
        }
        return trimmed.allSatisfy { $0 == first }
    }

    private static func isOrderedListMarker(_ content: Substring) -> Bool {
        var index = content.startIndex
        while index < content.endIndex, content[index].isNumber == true {
            index = content.index(after: index)
        }
        guard index > content.startIndex, index < content.endIndex else {
            return false
        }
        guard content[index] == "." || content[index] == ")" else {
            return false
        }
        let afterMarker = content.index(after: index)
        return afterMarker < content.endIndex && content[afterMarker] == " "
    }
}
