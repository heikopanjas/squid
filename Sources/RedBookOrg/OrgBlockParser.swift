import RedBookCore

/// Splits org source into `OrgNode`s, line by line.
///
/// Unrecognized constructs (lists, tables, drawers, other `#+KEYWORD:` lines,
/// comments) route to `.unknown` rather than being absorbed into a paragraph,
/// so that adding a real node for one of them later is a contained change
/// rather than one that silently reinterprets existing paragraph text. A
/// continuation line immediately after an `.unknown` line is not merged into
/// it — it is reclassified on its own, most often becoming a paragraph.
struct OrgBlockParser {
    let configuration: OrgParserConfiguration

    func parse(_ source: String) -> [OrgNode] {
        var reader = LineReader(source)
        var nodes: [OrgNode] = []

        while let line = reader.peek() {
            if line.isBlank == true {
                nodes.append(.blank(Self.consumeBlank(line, &reader)))
                continue
            }
            if let heading = Self.parseHeading(line, configuration: self.configuration) {
                reader.advance()
                nodes.append(.heading(heading))
                continue
            }
            if Self.isSourceBlockStart(line) == true {
                nodes.append(.sourceBlock(Self.parseSourceBlock(line, &reader)))
                continue
            }
            if Self.isOutOfScopeBlockStarter(line) == true {
                reader.advance()
                nodes.append(.unknown(OrgUnknownLines(text: String(line.text), span: line.span, fullSpan: line.fullSpan)))
                continue
            }
            nodes.append(.paragraph(Self.consumeParagraph(line, &reader, configuration: self.configuration)))
        }

        return nodes
    }

    // MARK: - Blank lines

    /// `firstLine` is the caller's already-peeked, already-confirmed-blank line;
    /// this function advances the reader past it and any further blank lines.
    private static func consumeBlank(_ firstLine: SourceLine, _ reader: inout LineReader) -> OrgBlankLines {
        reader.advance()
        var lastLine = firstLine
        var count = 1
        while let line = reader.peek(), line.isBlank == true {
            lastLine = line
            count += 1
            reader.advance()
        }
        return OrgBlankLines(lineCount: count, span: SourceSpan(start: firstLine.fullSpan.start, end: lastLine.fullSpan.end))
    }

    // MARK: - Paragraphs

    /// `firstLine` is the caller's already-peeked, already-confirmed-paragraph-starting
    /// line; this function advances the reader past it and any further paragraph lines.
    private static func consumeParagraph(
        _ firstLine: SourceLine,
        _ reader: inout LineReader,
        configuration: OrgParserConfiguration
    ) -> OrgParagraph {
        reader.advance()
        var lines: [SourceLine] = [firstLine]
        var lastLine = firstLine
        while let line = reader.peek(),
            line.isBlank == false,
            Self.parseHeading(line, configuration: configuration) == nil,
            Self.isSourceBlockStart(line) == false,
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
        let inlines = OrgInlineParser.parse(Substring(text), startingAt: span.start)
        return OrgParagraph(inlines: inlines, span: span, fullSpan: fullSpan)
    }

    // MARK: - Headings

    static func parseHeading(_ line: SourceLine, configuration: OrgParserConfiguration) -> OrgHeading? {
        guard line.leadingSpaceCount == 0 else {
            return nil
        }

        var scanner = SourceScanner(line.text, startingAt: line.span.start)
        let markerStart = scanner.location
        let stars = scanner.advance(while: { $0 == "*" })
        guard stars.isEmpty == false else {
            return nil
        }
        let markerSpan = scanner.span(from: markerStart)

        if scanner.isAtEnd == false {
            guard scanner.current == " " else {
                return nil
            }
            scanner.advance()
        }

        var todoKeyword: String?
        var todoKeywordSpan: SourceSpan?
        let beforeKeyword = scanner
        let keywordStart = scanner.location
        let keywordCandidate = scanner.advance(while: { $0 != " " })
        if keywordCandidate.isEmpty == false, configuration.todoKeywords.contains(String(keywordCandidate)) == true {
            todoKeyword = String(keywordCandidate)
            todoKeywordSpan = scanner.span(from: keywordStart)
            if scanner.current == " " {
                scanner.advance()
            }
        } else {
            scanner = beforeKeyword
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

        var tags: [String] = []
        var tagsSpan: SourceSpan?
        let titleText: Substring
        let titleSpan: SourceSpan

        if let lastWord = words.last, let parsedTags = Self.parseTagsRun(lastWord.text) {
            tags = parsedTags
            tagsSpan = SourceSpan(start: lastWord.start, end: lastWord.end)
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

        let title: [OrgInline] = titleText.isEmpty == true ? [] : OrgInlineParser.parse(titleText, startingAt: titleSpan.start)

        return OrgHeading(
            level: stars.count,
            markerSpan: markerSpan,
            todoKeyword: todoKeyword,
            todoKeywordSpan: todoKeywordSpan,
            title: title,
            titleSpan: titleSpan,
            tags: tags,
            tagsSpan: tagsSpan,
            span: line.span,
            fullSpan: line.fullSpan
        )
    }

    private static func parseTagsRun(_ text: Substring) -> [String]? {
        guard text.count >= 3, text.hasPrefix(":") == true, text.hasSuffix(":") == true else {
            return nil
        }
        // Dropping the first and last of a string with count >= 3 always
        // leaves at least one character, so `inner` is never empty here.
        let inner = text.dropFirst().dropLast()

        var tags: [String] = []
        for part in inner.split(separator: ":", omittingEmptySubsequences: false) {
            guard part.isEmpty == false, part.allSatisfy(Self.isOrgTagCharacter) == true else {
                return nil
            }
            tags.append(String(part))
        }
        return tags
    }

    private static func isOrgTagCharacter(_ character: Character) -> Bool {
        return character.isASCII == true
            && (character.isLetter == true || character.isNumber == true || character == "_" || character == "@" || character == "#" || character == "%")
    }

    // MARK: - Source blocks

    static func isSourceBlockStart(_ line: SourceLine) -> Bool {
        var scanner = SourceScanner(line.text, startingAt: line.span.start)
        scanner.advance(while: { $0 == " " })
        guard scanner.match("#+begin_src", caseInsensitive: true) == true else {
            return false
        }
        return scanner.isAtEnd == true || scanner.current == " "
    }

    /// `beginLine` is the caller's already-peeked, already-confirmed-source-block-start
    /// line; this function advances the reader past it and the block's body/end.
    private static func parseSourceBlock(_ beginLine: SourceLine, _ reader: inout LineReader) -> OrgSourceBlock {
        var scanner = SourceScanner(beginLine.text, startingAt: beginLine.span.start)
        scanner.advance(while: { $0 == " " })
        _ = scanner.match("#+begin_src", caseInsensitive: true)
        if scanner.isAtEnd == false {
            scanner.advance()
        }

        let argsStartIndex = scanner.index
        let argsStart = scanner.location
        scanner.advanceToEnd()
        let headerArguments = beginLine.text[argsStartIndex..<scanner.index]
        let headerArgumentsSpan: SourceSpan? = headerArguments.isEmpty == true ? nil : SourceSpan(start: argsStart, end: scanner.location)

        let indentation = beginLine.leadingSpaceCount
        let beginSpan = beginLine.span
        let beginFullSpan = beginLine.fullSpan
        reader.advance()

        var bodyLines: [SourceLine] = []
        var endSpan: SourceSpan?
        var endFullSpan: SourceSpan?

        while let line = reader.peek() {
            var endScanner = SourceScanner(line.text, startingAt: line.span.start)
            endScanner.advance(while: { $0 == " " })
            if endScanner.match("#+end_src", caseInsensitive: true) == true, endScanner.isAtEnd == true || endScanner.current == " " {
                endSpan = line.span
                endFullSpan = line.fullSpan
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

        let contentEnd = endSpan?.end ?? bodyLines.last?.span.end ?? beginSpan.end
        let fullEnd = endFullSpan?.end ?? bodyLines.last?.fullSpan.end ?? beginFullSpan.end

        return OrgSourceBlock(
            headerArguments: String(headerArguments),
            headerArgumentsSpan: headerArgumentsSpan,
            body: body,
            bodySpan: bodySpan,
            indentation: indentation,
            beginSpan: beginSpan,
            endSpan: endSpan,
            span: SourceSpan(start: beginSpan.start, end: contentEnd),
            fullSpan: SourceSpan(start: beginFullSpan.start, end: fullEnd)
        )
    }

    // MARK: - Out-of-scope constructs

    static func isOutOfScopeBlockStarter(_ line: SourceLine) -> Bool {
        let content = line.text.drop(while: { $0 == " " })
        guard let first = content.first else {
            return false
        }

        switch first {
        case "-", "+":
            return content.dropFirst().first == " "
        case "|":
            return true
        case ":":
            return Self.isDrawerLine(content)
        case "#":
            if content.hasPrefix("#+") == true {
                return true
            }
            let afterHash = content.dropFirst()
            return afterHash.isEmpty == true || afterHash.first == " "
        case "*":
            // Reached only when leadingSpaceCount > 0 — the column-1 case is a heading.
            return content.dropFirst().first == " "
        default:
            return first.isNumber == true && Self.isOrderedListMarker(content) == true
        }
    }

    /// Matches both drawer delimiters (`:PROPERTIES:`, `:END:`) and property
    /// lines within one (`:CUSTOM_ID: foo`) — anything shaped `:NAME:...`.
    private static func isDrawerLine(_ content: Substring) -> Bool {
        let rest = content.dropFirst()
        guard let closeIndex = rest.firstIndex(of: ":") else {
            return false
        }
        let name = rest[..<closeIndex]
        return name.isEmpty == false && name.allSatisfy { $0.isLetter == true || $0.isNumber == true || $0 == "_" } == true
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
