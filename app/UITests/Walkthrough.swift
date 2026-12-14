import XCTest

/// 人が使う順に押して、画面を撮る。撮った絵は SHOTS（TEST_RUNNER_SHOTS）のフォルダへ。
/// 押して戻らない・動かない を、目で見る前に機械で落とす
final class Walkthrough: XCTestCase {
    private var app: XCUIApplication!
    private let dir = ProcessInfo.processInfo.environment["SHOTS"] ?? NSTemporaryDirectory()

    override func setUp() { continueAfterFailure = false }

    private func launch(_ args: [String], watch: Bool = false) {
        app = XCUIApplication()
        app.launchArguments = ["-demo", "-noopen"] + (watch ? [] : ["-nowatch"]) + args
        app.launch()
    }

    /// みまもり：しばらく触らないと1匹に寄る。タップで引いて、いつもの なかま に戻る
    func testWatchAndBack() {
        launch(["-watch", "crested"], watch: true)
        let stop = app.buttons["みまもりを やめる"]
        XCTAssertTrue(stop.waitForExistence(timeout: 8), "寄らない")
        sleep(3); shot("watch-zoomed")
        stop.tap()
        sleep(2); shot("watch-back")
        XCTAssertFalse(app.buttons["みまもりを やめる"].exists, "タップで戻らない")
        XCTAssertTrue(app.buttons["なかま"].isHittable, "なかま に戻らない")
        // 3匹も引いて戻ること。2026-12-12、板だけ戻って3匹が寄ったまま止まっても、上の2つは通っていた
        let screen = app.frame
        for name in ["とろび", "かすれ", "おぼろ"] {
            let a = app.buttons[name]
            XCTAssertTrue(a.isHittable, "\(name) が画面に戻らない")
            XCTAssertLessThan(a.frame.width, screen.width * 0.45, "\(name) が寄ったまま")
        }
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
            XCTAssertTrue(app.buttons["みまもる"].waitForExistence(timeout: 8))
            app.buttons["みまもる"].tap(); sleep(1); shot("tab-nozoku\(part)")
            app.buttons["へや"].tap(); sleep(1); shot("tab-heya\(part)")
            app.buttons["なかま"].tap(); sleep(1); shot("tab-nakama\(part)")
            app.terminate()
        }
    }

    /// 横にはらって部屋を行き来する：左へ2回で へや まで、右へ2回で なかま へ戻る。端ではそれ以上動かない
    func testSwipeTabs() {
        launch(["-day"])
        let nakama = app.buttons["なかま"], mimamoru = app.buttons["みまもる"], heya = app.buttons["へや"]
        XCTAssertTrue(nakama.waitForExistence(timeout: 8))
        XCTAssertTrue(nakama.isSelected)
        app.swipeLeft(); sleep(1); XCTAssertTrue(mimamoru.isSelected, "左へはらうと みまもる"); shot("swipe-1")
        app.swipeLeft(); sleep(1); XCTAssertTrue(heya.isSelected, "もう一度で へや")
        app.swipeLeft(); sleep(1); XCTAssertTrue(heya.isSelected, "右端では動かない")
        app.swipeRight(); sleep(1); XCTAssertTrue(mimamoru.isSelected)
        app.swipeRight(); sleep(1); XCTAssertTrue(nakama.isSelected, "右へ2回で なかま")
    }
}
