//
//  SwiftParser.swift
//  StringsLintFramework
//
//  Created by Alessandro "Sandro" Calzavara on 11/09/2018.
//

import Foundation

public struct SwiftParser: LocalizableParser {
    public static var identifier: String {
        return "swift_parser"
    }

    let foundationPattern: String
    let stringPattern: String
    let swiftUIImplicitPattern: String
    let swiftUIImplicitEnabled: Bool
    let swiftUIExplicitPattern: String
    let customRegex: CustomRegex?
    let ignoreThisPattern: String

    public var supportedFileExtentions: [String] {
        return ["swift"]
    }

    public init() {
        let config = SwiftParserConfiguration()
        self.init(macros: config.macros, customRegex: config.customRegex, swiftUIImplicitEnabled: config.swiftUIImplicitEnabled)
    }

    public init(configuration: Any) throws {
        var config = SwiftParserConfiguration()
        do {
            try config.apply(defaultDictionaryValue(configuration, for: SwiftParser.self.identifier))
        } catch {}

        self.init(macros: config.macros, customRegex: config.customRegex, swiftUIImplicitEnabled: config.swiftUIImplicitEnabled)
    }

    private static var implicitPatternPrefix: String {
        let tags = [
            "Text",
            "Button",
            "TextField",
            "Toggle",
            "ProgressView",
            "Label",
            "DatePicker",
            "LocalizedStringKey",
            ".accessibilityLabel",
            ".navigationTitle",
            ".alert",
            ".confirmationDialog",
        ]
        // Types must start on a word boundary, so that e.g. `FormTextField(`
        // is not taken for `TextField(`; modifiers must start with a dot.
        return tags
            .map { $0.hasPrefix(".") ? "\\.\($0.dropFirst())" : "(?<!\\w)\($0)" }
            .joined(separator: "|")
    }

    public init(macros: [String], customRegex: CustomRegex?, swiftUIImplicitEnabled: Bool) {
        self.foundationPattern = "(\(macros.joined(separator: "|")))\\(\"(?<key>[^\"]+)\", (tableName: \"(?<table>[^\"]+)\", )?(value: \"(?<value>[^\"]+)\", )?(comment: \"([^\"]*)\")\\)"
        self.stringPattern = "String\\(localized: \"(?<key>[^\"]+)\"(, defaultValue: \"(?<value>[^\"]+)\")?(, table: \"(?<table>[^\"]+)\")?(, comment: \"([^\"]*)\")?\\)"
        self.swiftUIExplicitPattern = "(?<!\\w)Text\\((LocalizedStringKey\\()?\"([^\"]+)\"\\)?, tableName: \"([^\"]+)\"(, comment: \"([^\"]*)\")?\\)"
        self.swiftUIImplicitPattern = "(\(SwiftParser.implicitPatternPrefix))\\(\"([^\"]+)\""
        self.ignoreThisPattern = "//\\s?stringslint:ignore"
        self.customRegex = customRegex
        self.swiftUIImplicitEnabled = swiftUIImplicitEnabled
    }

    public func support(file: File) -> Bool {
        return file.name.hasSuffix(".swift")
    }

    public func parse(file: File) throws -> [LocalizedString] {
        var strings = [LocalizedString]()

        for chunk in self.sourceChunks(from: file.lines) {
            strings += self.extractLocalizedStrings(from: chunk, file: file)
        }

        return strings
    }

    // MARK: - Multi-line calls

    /// A piece of code made of one or more physical lines joined together,
    /// which remembers where each line starts so that a match can be
    /// reported on the line it was actually found on.
    struct SourceChunk {
        private(set) var text = ""
        /// UTF-16 offset in `text` where each joined line starts,
        /// with its 1-based line number.
        private(set) var lineStarts = [(offset: Int, lineNumber: Int)]()

        /// Appends one line of code, separating it from the previous one
        /// the way a developer would write it on a single line
        /// (`Button(` + `"key",` → `Button("key",`).
        ///
        /// With `asSeparateStatement`, the code is kept apart from what comes
        /// before it, so that no pattern can match across the two.
        mutating func append(_ code: String, lineNumber: Int, asSeparateStatement: Bool = false) {
            guard !code.isEmpty else { return }

            if asSeparateStatement {
                if !self.text.isEmpty {
                    self.text += "; "
                }
            } else if !self.text.isEmpty {
                // Swift allows a trailing comma before the closing parenthesis
                if code.hasPrefix(")"), self.text.hasSuffix(",") {
                    self.text.removeLast()
                }
                if !self.text.hasSuffix("("), !code.hasPrefix(")") {
                    self.text += " "
                }
            }

            self.lineStarts.append((offset: self.text.utf16.count, lineNumber: lineNumber))
            self.text += code
        }

        /// The line number of the character at the given UTF-16 offset.
        func lineNumber(at offset: Int) -> Int? {
            return self.lineStarts.last(where: { $0.offset <= offset })?.lineNumber
                ?? self.lineStarts.first?.lineNumber
        }
    }

    /// Splits the file into chunks of code to match against.
    ///
    /// Usually a chunk is a single line, but when a line ends with an open
    /// parenthesis (ignoring a trailing `//` comment) the following lines
    /// are joined to it, up to the matching closing parenthesis, so that
    ///
    ///     Button(
    ///         "key", // a comment
    ///         action: { ... }
    ///     )
    ///
    /// is seen as `Button("key", action: { ... })`.
    ///
    /// `//` comments are removed, and lines marked with
    /// `//stringslint:ignore` are left out of their chunk.
    func sourceChunks(from lines: [String]) -> [SourceChunk] {
        var chunks = [SourceChunk]()
        var index = 0

        while index < lines.count {
            var chunk = SourceChunk()
            var interpolations = [(code: String, lineNumber: Int)]()
            var openParentheses = 0
            var isJoining = false

            repeat {
                let line = lines[index]
                let scan = Self.scanCode(line)

                if !self.hasIgnoreThisLineComment(line) {
                    let normalized = self.normalizeKeysWithInterpolation(scan.code)
                    chunk.append(normalized.text, lineNumber: index + 1)
                    interpolations += normalized.interpolations.map { (code: $0, lineNumber: index + 1) }
                }

                if isJoining {
                    openParentheses += scan.parenthesesBalance
                } else if scan.code.hasSuffix("(") {
                    isJoining = true
                    openParentheses = scan.parenthesesBalance
                }

                index += 1
            } while isJoining && openParentheses > 0 && index < lines.count

            // Code inside interpolations goes after the rest of the chunk,
            // as separate statements, keeping the line it was found on.
            // It can contain interpolations itself.
            while !interpolations.isEmpty {
                let (code, lineNumber) = interpolations.removeFirst()
                let normalized = self.normalizeKeysWithInterpolation(code)
                chunk.append(normalized.text, lineNumber: lineNumber, asSeparateStatement: true)
                interpolations += normalized.interpolations.map { (code: $0, lineNumber: lineNumber) }
            }

            chunks.append(chunk)
        }

        return chunks
    }

    /// Removes the trailing `//` comment from a line, and counts how many
    /// parentheses it leaves open (negative when it closes more than it
    /// opens). Parentheses and `//` inside string literals are skipped.
    static func scanCode(_ line: String) -> (code: String, parenthesesBalance: Int) {
        var code = ""
        var balance = 0
        var isInString = false
        var isEscaped = false
        var previous: Character?

        for char in line {
            if isInString {
                if isEscaped {
                    isEscaped = false
                } else if char == "\\" {
                    isEscaped = true
                } else if char == "\"" {
                    isInString = false
                }
                previous = nil
            } else {
                if char == "/", previous == "/" {
                    code.removeLast()
                    break
                }
                switch char {
                case "\"": isInString = true
                case "(": balance += 1
                case ")": balance -= 1
                default: break
                }
                previous = char
            }
            code.append(char)
        }

        return (code.trimmingCharacters(in: .whitespaces), balance)
    }

    private func hasIgnoreThisLineComment(_ text: String) -> Bool {
        do {
            let regex = try NSRegularExpression(pattern: self.ignoreThisPattern)
            let results = regex.matches(in: text, options: [.reportCompletion], range: NSRange(text.startIndex..., in: text))
            return !results.isEmpty
        } catch {
            print("invalid regex: \(error.localizedDescription)")
            return false
        }
    }

    /// Replaces every string interpolation `\(...)` with `%@`, so that
    /// `"abc.\(count)"` is matched as the key `abc.%@`.
    ///
    /// Also returns the code that was inside each interpolation, because it
    /// can contain localized strings too, e.g.
    /// `"[\(NSLocalizedString("key", comment: ""))](https://...)"`.
    private func normalizeKeysWithInterpolation(_ input: String) -> (text: String, interpolations: [String]) {
        var result = input
        var interpolations = [String]()
        var searchStart = result.startIndex

        while let startRange = result.range(of: "\\(", range: searchStart ..< result.endIndex) {
            var parenCount = 1
            var currentIndex = startRange.upperBound

            while currentIndex < result.endIndex && parenCount > 0 {
                let char = result[currentIndex]
                if char == "(" {
                    parenCount += 1
                } else if char == ")" {
                    parenCount -= 1
                }
                currentIndex = result.index(after: currentIndex)
            }

            if parenCount == 0 {
                let bodyEnd = result.index(before: currentIndex)
                interpolations.append(String(result[startRange.upperBound ..< bodyEnd]))

                let fullRange = startRange.lowerBound ..< currentIndex
                result.replaceSubrange(fullRange, with: "%@")
                searchStart = startRange.lowerBound
                searchStart = result.index(searchStart, offsetBy: 2) // Move past %@
            } else {
                break
            }
        }

        return (result, interpolations)
    }

    private func extractLocalizedStrings(from chunk: SourceChunk, file: File) -> [LocalizedString] {
        let text = chunk.text
        let fullRange = NSRange(text.startIndex..., in: text)
        var found = [(lineNumber: Int, offset: Int, string: LocalizedString)]()

        func string(in range: NSRange) -> String? {
            guard range.location != NSNotFound, let range = Range(range, in: text) else { return nil }
            return String(text[range])
        }

        func add(key: String, table: String, value: String?, at offset: Int) {
            let lineNumber = chunk.lineNumber(at: offset)
            let location = Location(file: file, line: lineNumber)
            found.append((lineNumber: lineNumber ?? 0, offset: offset, string: LocalizedString(key: key, table: table, value: value, locale: .none, location: location)))
        }

        // Foundation, String(localized:)
        for pattern in [self.foundationPattern, self.stringPattern] {
            do {
                let regex = try NSRegularExpression(pattern: pattern)
                for result in regex.matches(in: text, options: [.reportCompletion], range: fullRange) {
                    let keyRange = result.range(withName: "key")
                    add(key: string(in: keyRange) ?? "",
                        table: string(in: result.range(withName: "table")) ?? "Localizable",
                        value: string(in: result.range(withName: "value")),
                        at: keyRange.location != NSNotFound ? keyRange.location : result.range.location)
                }
            } catch {
                print("invalid regex: \(error.localizedDescription)")
            }
        }

        // Swift UI - explicit
        var explicitRanges = [NSRange]()
        do {
            let regex = try NSRegularExpression(pattern: self.swiftUIExplicitPattern)
            for result in regex.matches(in: text, options: [.reportCompletion], range: fullRange) {
                explicitRanges.append(result.range)
                let keyRange = result.range(at: 2)
                add(key: string(in: keyRange) ?? "",
                    table: (result.numberOfRanges > 3 ? string(in: result.range(at: 3)) : nil) ?? "Localizable",
                    value: nil,
                    at: keyRange.location != NSNotFound ? keyRange.location : result.range.location)
            }
        } catch {
            print("invalid regex: \(error.localizedDescription)")
        }

        // Swift UI - implicit, skipping what was already matched as explicit
        // (e.g. `LocalizedStringKey("key")` inside `Text(..., tableName:)`)
        if self.swiftUIImplicitEnabled {
            do {
                let regex = try NSRegularExpression(pattern: self.swiftUIImplicitPattern)
                for result in regex.matches(in: text, options: [.reportCompletion], range: fullRange) {
                    let isExplicit = explicitRanges.contains { NSIntersectionRange($0, result.range).length > 0 }
                    if isExplicit { continue }

                    let keyRange = result.range(at: 2)
                    add(key: string(in: keyRange) ?? "",
                        table: "Localizable",
                        value: nil,
                        at: keyRange.location != NSNotFound ? keyRange.location : result.range.location)
                }
            } catch {
                print("invalid regex: \(error.localizedDescription)")
            }
        }

        if let customRegex = customRegex {
            do {
                let regex = try NSRegularExpression(pattern: customRegex.pattern)
                for result in regex.matches(in: text, options: [.reportCompletion], range: fullRange) {
                    var keyRange = NSRange(location: NSNotFound, length: 0)
                    if result.numberOfRanges > customRegex.matchIndex {
                        keyRange = result.range(at: customRegex.matchIndex)
                    }
                    add(key: string(in: keyRange) ?? "",
                        table: "Localizable",
                        value: nil,
                        at: keyRange.location != NSNotFound ? keyRange.location : result.range.location)
                }
            } catch {
                print("invalid regex: \(error.localizedDescription)")
            }
        }

        // Keep the strings in the order they appear in the code: by line,
        // then left to right (code inside interpolations comes last)
        return found
            .sorted { ($0.lineNumber, $0.offset) < ($1.lineNumber, $1.offset) }
            .map { $0.string }
    }
}
