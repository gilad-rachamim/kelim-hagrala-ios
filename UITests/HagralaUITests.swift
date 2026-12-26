import XCTest

final class HagralaUITests: XCTestCase {
    private var app = XCUIApplication()
    private let example = ["נועה", "איתי", "תמר", "יואב", "מאיה", "אורי", "שירה", "דניאל"]

    override func setUp() { continueAfterFailure = true }
    override func tearDown() { XCUIDevice.shared.orientation = .portrait }

    private func launch(reset: Bool = true, guide: Bool = false) {
        app.launchEnvironment = reset ? ["UITEST_RESET": "1"] : [:]
        app.launchArguments = guide ? [] : ["-seenGuide", "YES"]
        app.launch()
    }

    private func shot(_ name: String) {
        sleep(1)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func audit(_ name: String) {
        shot(name)
        do {
            try app.performAccessibilityAudit { issue in
                print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")")
                return true
            }
        } catch { print("AUDIT \(name): failed to run \(error)") }
    }

    private func clean(_ s: String) -> String {
        String(String.UnicodeScalarView(s.unicodeScalars.filter { $0 != "\u{2068}" && $0 != "\u{2069}" }))
    }

    private func labels(_ query: XCUIElementQuery) -> [String] {
        query.allElementsBoundByIndex.map { clean($0.label) }
    }

    private func button(containing part: String) -> XCUIElement {
        app.buttons.containing(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func text(_ part: String, _ wait: TimeInterval = 15) -> Bool {
        app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", part)).firstMatch.waitForExistence(timeout: wait)
    }

    private func tap(_ target: XCUIElement) {
        XCTAssertTrue(target.waitForExistence(timeout: 15), "missing \(target)")
        for _ in 0..<5 where !target.isHittable { app.swipeUp() }
        target.tap()
    }

    private var listChip: XCUIElement { button(containing: "עריכה") }
    private var spinButton: XCUIElement { app.buttons["לסובב"] }

    private func addList(_ title: String, _ names: [String], pictures: Bool = false) {
        tap(listChip)
        if pictures { audit("2-lists") }
        tap(button(containing: "רשימה חדשה"))
        let field = app.textFields.firstMatch
        tap(field)
        field.typeText(title)
        let editor = app.textViews.firstMatch
        tap(editor)
        editor.typeText(names.joined(separator: "\n"))
        if pictures { shot("3-editor-keyboard") }
        let save = app.buttons["שמירה"]
        XCTAssertTrue(save.isHittable, "כפתור השמירה מוסתר כשהמקלדת פתוחה")
        save.tap()
        XCTAssertTrue(text(title), "הרשימה החדשה לא מופיעה")
        if pictures { shot("4-lists-after-save") }
        tap(app.buttons["סגור"])
        XCTAssertTrue(spinButton.waitForExistence(timeout: 10))
    }

    private func spinAndWait(_ names: [String]) -> String? {
        XCTAssertTrue(spinButton.waitForExistence(timeout: 10))
        XCTAssertTrue(spinButton.isHittable, "כפתור הסיבוב לא נגיש")
        spinButton.tap()
        XCTAssertTrue(text("הגלגל בחר", 25), "אין תוצאה אחרי הסיבוב")
        let shown = labels(app.staticTexts).filter { names.contains($0) }
        XCTAssertEqual(shown.count, 1, "שם הזוכה לא מוצג: \(labels(app.staticTexts))")
        return shown.first
    }

    func testFirstRunGuide() {
        launch(guide: true)
        audit("0-guide-1")
        tap(app.buttons["הבא"])
        shot("0-guide-2")
        tap(app.buttons["הבא"])
        audit("0-guide-3")
        tap(app.buttons["מתחילים"])
        XCTAssertTrue(spinButton.waitForExistence(timeout: 10))
    }

    func testSpinShowsWinnerAndRemoves() {
        launch()
        XCTAssertTrue(spinButton.isHittable, "כפתור הסיבוב מחוץ למסך")
        let toggle = app.switches["להוציא את מי שנבחר"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        let inner = toggle.switches.firstMatch
        if inner.exists { inner.tap() } else { toggle.tap() }
        XCTAssertEqual(toggle.value as? String, "1", "המתג לא נדלק")
        audit("1-wheel")
        _ = spinAndWait(example)
        audit("5-winner")
        XCTAssertTrue(app.buttons["שיתוף התוצאה"].isHittable)
        tap(app.buttons["סגירה"])
        XCTAssertTrue(button(containing: "להחזיר את כולם").waitForExistence(timeout: 5))
        shot("6-one-removed")
        XCTAssertTrue(spinButton.isHittable)
    }

    func testRemoveDownToOneName() {
        launch()
        addList("זוג", ["דוד", "משה"])
        let toggle = app.switches["להוציא את מי שנבחר"].firstMatch
        let inner = toggle.switches.firstMatch
        if inner.exists { inner.tap() } else { toggle.tap() }
        _ = spinAndWait(["דוד", "משה"])
        tap(app.buttons["סגירה"])
        XCTAssertTrue(app.buttons["צריך לפחות שני שמות"].waitForExistence(timeout: 5))
        shot("6-one-left")
        tap(button(containing: "להחזיר את כולם"))
        XCTAssertTrue(spinButton.waitForExistence(timeout: 5))
    }

    func testAddListByTypingAndItSurvivesRelaunch() {
        launch()
        addList("כיתה", ["דוד", "משה", "רחל"], pictures: true)
        XCTAssertTrue(clean(listChip.label).contains("כיתה"), listChip.label)
        _ = spinAndWait(["דוד", "משה", "רחל"])
        shot("7-winner-own-list")
        tap(app.buttons["סגירה"])
        XCUIDevice.shared.press(.home)
        sleep(2)
        app.terminate()
        launch(reset: false)
        XCTAssertTrue(listChip.waitForExistence(timeout: 15))
        XCTAssertTrue(clean(listChip.label).contains("כיתה"), "הרשימה לא נשמרה: \(listChip.label)")
        XCTAssertTrue(clean(listChip.label).contains("3 שמות"), listChip.label)
        shot("8-after-relaunch")
    }

    func testSwipeToDelete() {
        launch()
        addList("למחיקה", ["דוד", "משה"])
        tap(listChip)
        let row = app.staticTexts["למחיקה"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        let delete = app.buttons.matching(NSPredicate(format: "label IN %@", ["Delete", "מחיקה", "מחק"])).firstMatch
        row.swipeRight()
        if row.exists && !delete.waitForExistence(timeout: 3) {
            print("AUDIT swipe: right swipe showed nothing, trying left")
            row.swipeLeft()
        }
        shot("9-swipe")
        if delete.exists { delete.tap() }
        XCTAssertTrue(row.waitForNonExistence(timeout: 8), "השורה לא נמחקה")
        shot("9-after-delete")
        tap(app.buttons["סגור"])
        XCTAssertTrue(clean(listChip.label).contains("דוגמה"), listChip.label)
    }

    func testLongNames() {
        launch()
        let long = "אלכסנדרה בת שבע רוזנבלום הכהן מירושלים"
        addList("שמות ארוכים מאוד של משפחה שלמה", [long, long + " ב"])
        shot("10-long-wheel")
        XCTAssertTrue(spinButton.isHittable)
        spinButton.tap()
        XCTAssertTrue(text("הגלגל בחר", 25))
        audit("10-long-winner")
        XCTAssertTrue(app.buttons["סגירה"].isHittable, "אי אפשר לסגור את התוצאה")
    }

    func testLandscape() {
        launch()
        XCTAssertTrue(spinButton.waitForExistence(timeout: 10))
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(2)
        audit("11-landscape")
        XCTAssertTrue(spinButton.isHittable, "כפתור הסיבוב לא נגיש לרוחב")
        _ = spinAndWait(example)
        shot("11-landscape-winner")
        XCTAssertTrue(app.buttons["סגירה"].isHittable, "אי אפשר לסגור את התוצאה לרוחב")
    }

    private var pad: XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "משטח לאצבעות")).firstMatch
    }

    private func openFingers() {
        tap(app.buttons["אצבעות"])
        XCTAssertTrue(text("כל אחד שם אצבע כאן"))
    }

    // שתי אצבעות מוחזקות בזמן: תנועת סיבוב איטית ארוכה מהספירה
    private func holdTwoFingers() {
        XCTAssertTrue(pad.waitForExistence(timeout: 10))
        pad.rotate(0.2, withVelocity: 0.035)
    }

    func testFingerScreenOneAndTwoFingers() {
        launch()
        openFingers()
        audit("12-fingers")
        XCTAssertTrue(pad.waitForExistence(timeout: 10))
        pad.press(forDuration: 1)
        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertTrue(text("כל אחד שם אצבע כאן", 5), "אחרי הרמה המסך לא חוזר להתחלה")
        holdTwoFingers()
        let again = app.buttons["עוד סיבוב"]
        XCTAssertTrue(again.waitForExistence(timeout: 10), "שתי אצבעות לא הגיעו לתוצאה")
        audit("13-fingers-result")
        if again.exists { again.tap() }
        XCTAssertTrue(text("כל אחד שם אצבע כאן", 5))
    }

    func testFingerTeams() {
        launch()
        openFingers()
        tap(app.buttons["בחירה"])
        tap(app.buttons["לחלק לקבוצות"])
        XCTAssertTrue(app.buttons["חלוקה לקבוצות"].waitForExistence(timeout: 5))
        shot("14-teams")
        holdTwoFingers()
        XCTAssertTrue(app.buttons["עוד סיבוב"].waitForExistence(timeout: 10), "אין חלוקה")
        audit("15-teams-result")
    }
}
