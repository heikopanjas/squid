/// A cursor over pre-split lines with O(1) lookahead and backtracking.
package struct LineReader: Sendable {
    package let lines: [SourceLine]
    package private(set) var position: Int

    package init(_ source: String) {
        self.init(lines: SourceLine.split(source))
    }

    package init(lines: [SourceLine]) {
        self.lines = lines
        self.position = 0
    }

    package var isAtEnd: Bool {
        return self.position >= self.lines.count
    }

    package func peek(_ offset: Int = 0) -> SourceLine? {
        let index = self.position + offset
        guard self.lines.indices.contains(index) else {
            return nil
        }
        return self.lines[index]
    }

    @discardableResult
    package mutating func advance() -> SourceLine? {
        guard self.isAtEnd == false else {
            return nil
        }
        defer { self.position += 1 }
        return self.lines[self.position]
    }

    package mutating func seek(to position: Int) -> Void {
        self.position = position
    }

    /// Start of the current line, or `endLocation` when exhausted.
    package var location: SourceLocation {
        return self.peek()?.fullSpan.start ?? self.endLocation
    }

    package var endLocation: SourceLocation {
        return self.lines.last?.fullSpan.end ?? .start
    }
}
