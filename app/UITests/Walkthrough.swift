import XCTest

/// 人が使う順に押して、画面を撮る。撮った絵は SHOTS（TEST_RUNNER_SHOTS）のフォルダへ。
/// 押して戻らない・動かない を、目で見る前に機械で落とす
final class Walkthrough: XCTestCase {
    private var app: XCUIApplication!
    private let dir = ProcessInfo.processInfo.environment["SHOTS"] ?? NSTemporaryDirectory()

    override func setUp() { continueAfterFailure = false }

    private func launch(_ args: [String]) {
        app = XCUIApplication()
        app.launchArguments = ["-demo", "-noopen"] + args
        app.launch()
    }

    private func shot(_ name: String) {
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }

    private func burst(_ name: String, _ n: Int) {
        for i in 0..<n { shot(String(format: "%@-%02d", name, i)) }
    }

    /// おるすばん → ただいま で、ふだんの画面に戻る
    func testAwayAndBack() {
        launch(["-day"])
        let away = app.buttons["おるすばん。家の様子を先に出す"]
        XCTAssertTrue(away.waitForExistence(timeout: 8))
        away.tap()
        let back = app.buttons["ただいま。ふだんの画面に戻す"]
        XCTAssertTrue(back.waitForExistence(timeout: 3))
        sleep(1); shot("away-on")
        back.tap()
        XCTAssertTrue(app.buttons["おるすばん。家の様子を先に出す"].waitForExistence(timeout: 3), "ただいまで戻らない")
        XCTAssertTrue(app.buttons["とろび"].waitForExistence(timeout: 3))
        sleep(1); shot("away-off")
    }

    /// 選んでいない子をさわる → すぐ動く。もう一度さわる → 記録帳。記録帳の中でさわる → 動く（光らない）
    func testPokeEach() {
        for (sp, part) in [("かすれ", "-night"), ("おぼろ", "-night"), ("とろび", "-night"), ("かすれ", "-day")] {
            launch([part])
            let a = app.buttons[sp]
            XCTAssertTrue(a.waitForExistence(timeout: 8), sp)
            sleep(1)
            if sp == "とろび" { app.buttons["かすれ"].tap(); sleep(2) }   // とろびは最初から選ばれているので、外してから
            a.tap()
            burst("poke-\(sp)\(part)", 8)
            sleep(2)
            a.tap()
            let pet = app.otherElements["\(sp)をなでる"].exists ? app.otherElements["\(sp)をなでる"] : app.buttons["\(sp)をなでる"]
            XCTAssertTrue(pet.waitForExistence(timeout: 4), "\(sp) の記録帳が開かない")
            sleep(1)
            pet.tap()
            burst("pet-\(sp)\(part)", 8)
            app.terminate()
        }
    }

    func testTabs() {
        for part in ["-day", "-night"] {
            launch([part])
            XCTAssertTrue(app.buttons["のぞく"].waitForExistence(timeout: 8))
            app.buttons["のぞく"].tap(); sleep(1); shot("tab-nozoku\(part)")
            app.buttons["へや"].tap(); sleep(1); shot("tab-heya\(part)")
            app.buttons["なかま"].tap(); sleep(1); shot("tab-nakama\(part)")
            app.terminate()
        }
    }
}
