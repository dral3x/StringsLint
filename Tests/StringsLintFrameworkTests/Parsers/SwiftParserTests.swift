//
//  SwiftParserTests.swift
//  StringsLintFrameworkTests
//
//  Created by Alessandro "Sandro" Calzavara on 12/09/2018.
//

@testable import StringsLintFramework
import XCTest

class SwiftParserTests: ParserTestCase {
    func testParseSingleString() throws {
        let content = """
        NSLocalizedString(\"abc\", comment: \"blabla\")
        """

        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }

    func testParseMultipleStringsOnMultipleLines() throws {
        let content = """
        NSLocalizedString(\"abc\", comment: \"blabla\")
        NSLocalizedString(\"def\", tableName: \"ttt\", comment: \"blabla\")
        """

        let file = try self.createTempFile("test2.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 2)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].value, nil)
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))

        XCTAssertEqual(results[1].key, "def")
        XCTAssertEqual(results[1].table, "ttt")
        XCTAssertEqual(results[0].value, nil)
        XCTAssertEqual(results[1].locale, .none)
        XCTAssertEqual(results[1].location, Location(file: file, line: 2))
    }

    func testParseSingleStringWithTable() throws {
        let content = """
        NSLocalizedString(\"abc\", tableName: \"ttt\", comment: \"blabla\")
        """

        let file = try self.createTempFile("test3.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "ttt")
        XCTAssertEqual(results[0].value, nil)
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }

    func testParseSingleStringWithTableAndValue() throws {
        let content = """
        NSLocalizedString(\"abc\", tableName: \"ttt\", value: \"v\", comment: \"blabla\")
        """

        let file = try self.createTempFile("test3.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "ttt")
        XCTAssertEqual(results[0].value, "v")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }

    func testParseMultipleStringsOnSingleLine() throws {
        let content = """
        NSLocalizedString(\"abc\", comment: \"blabla\") NSLocalizedString(\"def\", comment: \"blabla\")
        """

        let file = try self.createTempFile("test2.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 2)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))

        XCTAssertEqual(results[1].key, "def")
        XCTAssertEqual(results[1].table, "Localizable")
        XCTAssertEqual(results[1].locale, .none)
        XCTAssertEqual(results[1].location, Location(file: file, line: 1))
    }

    func testParseCustomString() throws {
        let content = """
        ABCLocalizedString(\"abc\", comment: \"blabla\")
        ABCLocalizedString(\"abc\", tableName: \"Extras\", comment: \"blabla\")
        """

        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser(macros: ["ABCLocalizedString"], customRegex: nil, swiftUIImplicitEnabled: true)
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 2)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))

        XCTAssertEqual(results[1].key, "abc")
        XCTAssertEqual(results[1].table, "Extras")
        XCTAssertEqual(results[1].locale, .none)
        XCTAssertEqual(results[1].location, Location(file: file, line: 2))
    }

    func testParseCustomRegex() throws {
        let content = """
        \"blabla\".localized
        """

        let file = try self.createTempFile("test1.swift", with: content)

        let customRegex = CustomRegex(pattern: "^\"([^\"]+)\".localized$", matchIndex: 1)
        let parser = SwiftParser(macros: [], customRegex: customRegex, swiftUIImplicitEnabled: true)
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "blabla")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }

    func testSwiftUITextWithImplicitString() throws {
        let content = """
        Text("abc")
        Button("def")
        """

        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 2)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))

        XCTAssertEqual(results[1].key, "def")
        XCTAssertEqual(results[1].table, "Localizable")
        XCTAssertEqual(results[1].locale, .none)
        XCTAssertEqual(results[1].location, Location(file: file, line: 2))
    }

    func testSwiftUITextWithVerbatimString() throws {
        let content = """
        Text(verbatim: "pencil")
        """

        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 0)
    }

    func testSwiftUITextWithTable() throws {
        let content = """
        Text("abc", tableName: "First")
        Text(LocalizedStringKey("def"), tableName: "Second")
        Text(LocalizedStringKey("ghi"), tableName: "Third", comment: "Blabla")
        """

        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 3)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "First")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))

        XCTAssertEqual(results[1].key, "def")
        XCTAssertEqual(results[1].table, "Second")
        XCTAssertEqual(results[1].locale, .none)
        XCTAssertEqual(results[1].location, Location(file: file, line: 2))

        XCTAssertEqual(results[2].key, "ghi")
        XCTAssertEqual(results[2].table, "Third")
        XCTAssertEqual(results[2].locale, .none)
        XCTAssertEqual(results[2].location, Location(file: file, line: 3))
    }

    func testSwiftUILocalizedStringKey() throws {
        let content = """
        LocalizedStringKey("abc")
        """

        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }

    func testIgnore() throws {
        let content = """
        Text("abc")
        Button("def") //stringslint:ignore
        """

        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }

    func testIgnoreImplicit() throws {
        let content = """
        Text("abc")
        """

        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser(macros: [], customRegex: nil, swiftUIImplicitEnabled: false)

        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 0)
    }

    func testStringLocalized() throws {
        let content = """
        String(localized: "abc")
        String(localized: "def", defaultValue: "DEF")
        String(localized: "ghi", table: "AnotherTable")
        String(localized: "jkl", comment: "mmm")
        """

        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser(macros: [], customRegex: nil, swiftUIImplicitEnabled: false)

        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 4)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].value, nil)
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))

        XCTAssertEqual(results[1].key, "def")
        XCTAssertEqual(results[1].table, "Localizable")
        XCTAssertEqual(results[1].value, "DEF")
        XCTAssertEqual(results[1].locale, .none)
        XCTAssertEqual(results[1].location, Location(file: file, line: 2))

        XCTAssertEqual(results[2].key, "ghi")
        XCTAssertEqual(results[2].value, nil)
        XCTAssertEqual(results[2].table, "AnotherTable")
        XCTAssertEqual(results[2].locale, .none)
        XCTAssertEqual(results[2].location, Location(file: file, line: 3))

        XCTAssertEqual(results[3].key, "jkl")
        XCTAssertEqual(results[3].value, nil)
        XCTAssertEqual(results[3].table, "Localizable")
        XCTAssertEqual(results[3].locale, .none)
        XCTAssertEqual(results[3].location, Location(file: file, line: 4))
    }

    func testButtonWithRole() throws {
        let content = """
        Button("abc", role: .destructive) {
            showTemplatePicker = true
        }
        """

        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }

    func testAccessibilityLabel() throws {
        let content = """
        Button {
            viewModel.handle(event: .close)
        } label: {
            Image.dsCrossOutline24
        }
        .accessibilityLabel("abc")
        .padding(.trailing)
        """

        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 6))
    }

    func testNavigationTitle() throws {
        let content = """
        .navigationTitle("abc")
        """
    }

    func testTextFieldTitle() throws {
        let content = """
        TextField("abc", text: $sectionNewName)
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }
    
    func testToggle() throws {
        let content = """
        Toggle("abc", isOn: $state.episodeExplicitContent)
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }
    
    func testFoundationStringInsideInterpolation() throws {
        let content = """
        let other = 1
        let markdown = "[\\(NSLocalizedString("abc", comment: ""))](https://example.com/terms)"
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 2))
    }

    func testStringsInsideNestedInterpolations() throws {
        let content = """
        Text("abc.\\(String(localized: "def \\(NSLocalizedString("ghi", comment: ""))"))")
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.map(\.key), ["abc.%@", "def %@", "ghi"])
        XCTAssertEqual(results.map(\.location), Array(repeating: Location(file: file, line: 1), count: 3))
    }

    func testStringInsideInterpolationInMultiLineCall() throws {
        let content = """
        Text(
            "abc.\\(NSLocalizedString("def", comment: ""))",
            tableName: "First"
        )
        Text("ghi")
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 3)

        XCTAssertEqual(results[0].key, "abc.%@")
        XCTAssertEqual(results[0].table, "First")
        XCTAssertEqual(results[0].location, Location(file: file, line: 2))

        XCTAssertEqual(results[1].key, "def")
        XCTAssertEqual(results[1].table, "Localizable")
        XCTAssertEqual(results[1].location, Location(file: file, line: 2))

        XCTAssertEqual(results[2].key, "ghi")
        XCTAssertEqual(results[2].location, Location(file: file, line: 5))
    }

    func testUnclosedInterpolationAtEndOfLine() throws {
        let content = """
        let text = "abc \\(
        Text("def")
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results[0].key, "def")
    }

    func testProgressView() throws {
        let content = """
        ProgressView("abc")
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }

    func testLabel() throws {
        let content = """
        Label("abc", systemImage: "chevron.left")
        Label("def", image: DesignSystemIcons.gearOutline24.name)
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 2)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))

        XCTAssertEqual(results[1].key, "def")
        XCTAssertEqual(results[1].table, "Localizable")
        XCTAssertEqual(results[1].locale, .none)
        XCTAssertEqual(results[1].location, Location(file: file, line: 2))
    }

    func testDatePicker() throws {
        let content = """
        DatePicker("abc", selection: $date, in: validDateRange)
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }

    func testAlert() throws {
        let content = """
        .alert("abc", isPresented: $showAlert, actions: {
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }

    func testConfirmationDialog() throws {
        let content = """
        .confirmationDialog("abc", isPresented: $showDialog, titleVisibility: .hidden) {
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }

    func testModifiersRequireLeadingDot() throws {
        let content = """
        showalert("abc")
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 0)
    }

    func testKeysWithInterpolation() throws {
        let content = """
        Text("abc.\\(state.episodeTitle)") 
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc.%@")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }
    
    func testKeysWithComplexInterpolation() throws {
        let content = """
        Text("abc.\\(ByteCountFormatter.string(fromByteCount: used, countStyle: .file))")
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc.%@")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 1))
    }

    func testButtonWithKeyOnNextLine() throws {
        let content = """
        VStack {
            Button(
                "abc",
                action: {
                    state.showTOSSheet = true
                }
            )
            Text("def")
        }
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 2)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].locale, .none)
        XCTAssertEqual(results[0].location, Location(file: file, line: 3))

        XCTAssertEqual(results[1].key, "def")
        XCTAssertEqual(results[1].location, Location(file: file, line: 8))
    }

    func testButtonWithCommentAfterOpenParenthesis() throws {
        let content = """
        Button( // confirm
            "abc", // the title
            action: {}
        )
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].location, Location(file: file, line: 2))
    }

    func testTextWithTableOnMultipleLines() throws {
        let content = """
        Text(
            "abc",
            tableName: "First",
        )
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "First")
        XCTAssertEqual(results[0].location, Location(file: file, line: 2))
    }

    func testFoundationStringsOnMultipleLines() throws {
        let content = """
        let first = NSLocalizedString(
            "abc",
            comment: "blabla"
        )
        let second = String(
            localized: "def"
        )
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 2)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].table, "Localizable")
        XCTAssertEqual(results[0].location, Location(file: file, line: 2))

        XCTAssertEqual(results[1].key, "def")
        XCTAssertEqual(results[1].table, "Localizable")
        XCTAssertEqual(results[1].location, Location(file: file, line: 6))
    }

    func testMultipleStringsInsideMultiLineCall() throws {
        let content = """
        Button(
            "abc",
            action: {
                print(NSLocalizedString("def", comment: ""))
            }
        )
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 2)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].location, Location(file: file, line: 2))

        XCTAssertEqual(results[1].key, "def")
        XCTAssertEqual(results[1].location, Location(file: file, line: 4))
    }

    func testParenthesesInsideStringsDoNotEndMultiLineCall() throws {
        let content = """
        Button(
            "abc",
            action: { print(":) // not a comment") }
        )
        Text("def")
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 2)

        XCTAssertEqual(results[0].key, "abc")
        XCTAssertEqual(results[0].location, Location(file: file, line: 2))

        XCTAssertEqual(results[1].key, "def")
        XCTAssertEqual(results[1].location, Location(file: file, line: 5))
    }

    func testUnclosedParenthesisDoesNotSwallowFollowingLines() throws {
        let content = """
        Button(
            "abc"
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results[0].key, "abc")
    }

    func testCustomViewsEndingWithSwiftUINamesAreIgnored() throws {
        let content = """
        FormTextField("abc", text: $text)
        MyText("def", tableName: "First")
        SwiftUI.Text("ghi")
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results[0].key, "ghi")
    }

    func testCommentedOutCodeIsIgnored() throws {
        let content = """
        // Text("abc")
        Text("def") // Text("ghi")
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results[0].key, "def")
    }

    func testIgnoreWithKeyOnNextLine() throws {
        let content = """
        Button(
            "abc", //stringslint:ignore
            action: {}
        )
        """
        let file = try self.createTempFile("test1.swift", with: content)

        let parser = SwiftParser()
        let results = try parser.parse(file: file)

        XCTAssertEqual(results.count, 0)
    }
}
