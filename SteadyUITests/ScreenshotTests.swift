import XCTest

/// Walks through the screens in Polish and writes PNG files to /tmp/steady-shots on the Mac.
/// CI runs it at normal and at very large text (SHOT_MODE names the folder).
final class ScreenshotTests: SteadyUITestCase {
    private var index = 0
    private var part = ""

    @MainActor
    private func shot(_ name: String, settle: TimeInterval = 0.7) {
        Thread.sleep(forTimeInterval: settle)
        index += 1
        let mode = ProcessInfo.processInfo.environment["SHOT_MODE"] ?? "light"
        let folder = URL(fileURLWithPath: "/tmp/steady-shots/\(mode)", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent(String(format: "%@%02d-%@.png", part, index, name))
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: file)
    }

    @MainActor
    func testA_places() {
        part = "a"
        let app = launch(["-region", "PL", "-seed", "ifThenPlan,trustedContact,journal"], language: nil)
        XCTAssertTrue(app.waitFor("home.emergency"))
        shot("start")
        for (tab, name) in [(1, "zestaw"), (2, "dziennik"), (3, "przeglad"), (4, "ustawienia")] {
            app.openTab(tab)
            shot(name)
        }
    }

    @MainActor
    func testB_pearlAndRhythm() {
        part = "b"
        let app = launch(["-region", "PL", "-timeScale", "6"], language: nil)
        app.tapElement("home.pearl")
        XCTAssertTrue(app.waitFor("mini.draw.me"))
        shot("perla", settle: 1.5)
        app.tapElement("mini.close")
        app.openMiniGame("slowerRhythm")
        shot("rytm-start", settle: 1.2)
        app.tapElement("mini.rhythm.lead")
        shot("rytm-prowadzi", settle: 2)
        app.tapElement("mini.favourite")
        shot("ulubione", settle: 0.5)
        shot("rytm-wolniej", settle: 16)
        app.tapElement("mini.rhythm.enough")
        shot("wynik", settle: 1.2)
        app.tapElement("mini.rate.worse")
        shot("gorzej", settle: 1.2)
        app.tapElement("mini.enough")
        shot("ciezko", settle: 1.2)
        app.tapElement("mini.done")
        app.openTab(0)
        app.tapElement("home.release")
        shot("napisz-i-pusc", settle: 2.5)
    }

    @MainActor
    func testC_letter() {
        part = "c"
        let app = launch(["-region", "PL", "-seed", "letterReady,miniFavourites"], language: nil)
        XCTAssertTrue(app.waitFor("home.waiting"))
        shot("start-czeka", settle: 1.5)
        app.openMiniList()
        shot("zestaw-mini")
        app.openMiniGame("waitingRoom")
        shot("list", settle: 1.2)
        let field = app.node("mini.wait.text")
        field.tap()
        field.typeText("Super, znowu wszystko na mojej glowie.")
        shot("list-pisanie")
        app.tapElement("mini.wait.next")
        shot("ile-czeka", settle: 1.2)
        app.tapElement("mini.wait.when.hour")
        shot("czeka", settle: 1.2)
        app.tapElement("mini.remind.ask")
        shot("czeka-z-przypomnieniem", settle: 1)
        app.tapElement("mini.remind.done")
        app.tapElement("mini.waiting.item")
        shot("wrocilo", settle: 1.2)
        app.tapElement("mini.wait.rewrite")
        shot("inaczej", settle: 1.2)
        app.tapElement("mini.wait.rewrite.old")
        app.tapElement("mini.wait.rewrite.copy")
        app.tapElement("mini.rate.lighter")
        shot("koniec", settle: 1.2)
    }

    @MainActor
    func testD_loaf() {
        part = "d"
        let app = launch(["-region", "PL", "-timeScale", "1"], language: nil)
        app.openMiniGame("cutting")
        shot("krojenie", settle: 1.2)
        app.tapElement("mini.cut.room")
        shot("noz", settle: 1.2)
        app.tapElement("mini.cut.cut")
        shot("kawalek", settle: 1.6)
        app.tapElement("mini.cut.cut")
        XCTAssertTrue(app.waitFor("mini.cut.enough"))
        Thread.sleep(forTimeInterval: 1)
        app.tapElement("mini.cut.cut")
        shot("okruszek", settle: 1.8)
        app.tapElement("mini.cut.go")
        shot("dwie-minuty", settle: 3)
        app.tapElement("mini.cut.done")
        shot("zaczete", settle: 1.2)
    }

    @MainActor
    func testE_puzzleHumRoom() {
        part = "e"
        let app = launch(["-region", "PL", "-timeScale", "1"], language: nil)
        app.openMiniGame("puzzle")
        shot("ukladanka", settle: 1.2)
        app.tapElement("mini.puzzle.hint")
        app.tapElement("mini.puzzle.hint")
        shot("ukladanka-podpowiedz")
        app.tapElement("mini.puzzle.enough")
        shot("ukladanka-koniec", settle: 1.2)
        app.tapElement("mini.close")

        app.openMiniGame("humming")
        shot("mruczenie", settle: 1.2)
        app.tapElement("mini.hum.button")
        shot("mruczenie-trwa", settle: 2)
        app.tapElement("mini.hum.button")
        shot("mruczenie-po", settle: 3)
        app.tapElement("mini.hum.dizzy")
        shot("mruczenie-zawroty", settle: 1.2)
        app.tapElement("mini.close")

        app.openMiniGame("quietRoom")
        shot("pokoj", settle: 1.2)
        for thing in ["window", "tv", "lamp"] { app.tapElement("mini.room.\(thing)") }
        shot("pokoj-ciszej", settle: 1.2)
        for thing in ["sweater", "phone", "candle"] { app.tapElement("mini.room.\(thing)") }
        shot("pokoj-cicho", settle: 1.2)
        app.tapElement("mini.room.enough")
        shot("pokoj-koniec", settle: 1.2)
    }

    @MainActor
    func testF_warmthAndWeight() {
        part = "f"
        let app = launch(["-region", "PL", "-timeScale", "1"], language: nil)
        app.openMiniGame("colderWarmer")
        shot("cieplo-rzeczy", settle: 1.2)
        for step in 1...4 {
            app.tapElement("mini.warm.thing")
            if step == 1 || step == 4 { shot("cieplo-skala-\(step)", settle: 1.2) }
            app.tapElement("mini.warm.next")
        }
        shot("cieplo-koniec", settle: 1.2)
        app.tapElement("mini.close")

        app.openMiniGame("extraWeight")
        shot("ciezar-pytanie", settle: 1.2)
        for answer in ["yes", "yes", "no", "yes"] { app.tapElement("mini.weight.\(answer)") }
        shot("ciezar-w-polowie", settle: 1.2)
        app.tapElement("mini.weight.no")
        app.tapElement("mini.weight.yes")
        shot("ciezar-wybor", settle: 1.2)
        app.tapElement("mini.weight.do.hunger")
        shot("ciezar-ruch", settle: 1.2)
        app.tapElement("mini.weight.go")
        shot("ciezar-koniec", settle: 1.2)
    }

    @MainActor
    func testG_senseAndWord() {
        part = "g"
        let app = launch(["-region", "PL", "-timeScale", "1"], language: nil)
        app.openMiniGame("makesSense")
        shot("sens-naklejki", settle: 1.2)
        app.tapElement("mini.sense.sticker.2")
        app.tapElement("mini.sense.sticker.3")
        shot("sens-zerwane", settle: 1.2)
        app.tapElement("mini.sense.sticker.1")
        app.tapElement("mini.sense.sticker.4")
        XCTAssertTrue(app.waitFor("mini.sense.shame"))
        shot("sens-uczucie", settle: 1.2)
        app.tapElement("mini.sense.shame")
        shot("sens-bo", settle: 1.2)
        app.tapElement("mini.sense.reason")
        shot("sens-koniec", settle: 1.2)
        app.tapElement("mini.close")

        app.openMiniGame("exactWord")
        shot("slowo-mapa", settle: 1.2)
        let map = app.node("mini.word.map")
        if map.exists {
            map.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.57)).tap()
            shot("slowo-wina", settle: 1)
            app.tapElement("mini.word.this")
        } else {
            app.tapElement("mini.word.guilt")
        }
        shot("slowo-wybrane", settle: 1.2)
        app.tapElement("mini.word.done")
        shot("slowo-koniec", settle: 1.2)
    }

    @MainActor
    func testH_silenceCameraTruths() {
        part = "h"
        let app = launch(["-region", "PL", "-timeScale", "1"], language: nil)
        app.openMiniGame("noReply")
        shot("cisza-strach", settle: 1.2)
        for reason in ["busy", "words", "forgot"] { app.tapElement("mini.silent.\(reason)") }
        shot("cisza-powody", settle: 1.2)
        app.tapElement("mini.silent.next")
        shot("cisza-kiedy", settle: 1.2)
        app.tapElement("mini.wait.when.hour")
        shot("cisza-telefon", settle: 1.2)
        app.tapElement("mini.close")

        app.openMiniGame("camera")
        shot("kamera-pusta", settle: 1.2)
        type("Wyszła bez słowa. Ma mnie dość. Trzasnęły drzwi.", into: "mini.camera.text", app)
        app.tapElement("mini.camera.start")
        shot("kamera-zdanie", settle: 1.5)
        for answer in ["fact", "head", "fact"] {
            app.tapElement("mini.camera.\(answer)")
            Thread.sleep(forTimeInterval: 0.6)
        }
        shot("kamera-film", settle: 1.2)
        app.tapElement("mini.camera.done")
        shot("kamera-koniec", settle: 1.2)
        app.tapElement("mini.close")

        app.openMiniGame("twoTruths")
        shot("prawdy-wybor", settle: 1.2)
        app.tapElement("mini.truths.1")
        shot("prawdy-ale", settle: 1.2)
        app.tapElement("mini.truths.join")
        shot("prawdy-i", settle: 1.2)
        app.tapElement("mini.harm.link")
        shot("pomoc-przemoc", settle: 1.2)
        app.tapElement("mini.help.back")
        app.tapElement("mini.truths.join")
        XCTAssertTrue(app.waitFor("mini.rate.lighter"))
        shot("prawdy-koniec", settle: 1.2)
    }

    @MainActor
    func testI_peopleSentenceRepair() {
        part = "i"
        let app = launch(["-region", "PL", "-timeScale", "1", "-seed", "keepsakes"], language: nil)
        app.openMiniGame("myPeople")
        shot("ludzie-zdjecie", settle: 1.2)
        app.tapElement("mini.people.photo")
        shot("ludzie-slowa", settle: 1.5)
        app.tapElement("mini.people.enough")
        shot("ludzie-koniec", settle: 1.2)
        app.tapElement("mini.close")

        app.openMiniGame("oneSentence")
        shot("zdanie-kola", settle: 1.2)
        app.tapElement("mini.sentence.this")
        shot("zdanie-gotowe", settle: 1.2)
        app.tapElement("mini.sentence.good")
        shot("zdanie-koniec", settle: 1.2)
        app.tapElement("mini.close")

        app.openMiniGame("repair")
        shot("naprawa-co", settle: 1.2)
        app.tapElement("mini.repair.what.1")
        shot("naprawa-moje", settle: 1.2)
        app.tapElement("mini.repair.mine.1")
        app.tapElement("mini.repair.fix.1")
        shot("naprawa-cala", settle: 2.5)
        app.tapElement("mini.repair.remind")
        shot("naprawa-kiedy", settle: 1.2)
    }

    @MainActor
    func testJ_weekVoiceName() {
        part = "j"
        let app = launch(["-region", "PL", "-timeScale", "1"], language: nil)
        app.openMiniGame("weekAhead")
        shot("tydzien-co", settle: 1.2)
        app.tapElement("mini.week.walk")
        app.tapElement("mini.week.forest")
        app.tapElement("mini.week.time.day")
        app.tapElement("mini.week.wind")
        shot("tydzien-pokusa", settle: 1.2)
        app.tapElement("mini.week.buy")
        shot("tydzien-pytanie", settle: 1.2)
        app.tapElement("mini.week.later")
        shot("tydzien-czeka", settle: 1.2)
        app.tapElement("mini.close")

        app.openMiniGame("voiceNote")
        shot("glosowka", settle: 1.2)
        app.tapElement("mini.voice.record")
        shot("glosowka-nagrywa", settle: 3)
        app.tapElement("mini.voice.record")
        shot("glosowka-wrocila", settle: 1.2)
        app.tapElement("mini.voice.next")
        shot("glosowka-koniec", settle: 1.2)
        app.tapElement("mini.close")

        app.openMiniGame("byName")
        type("Alex", into: "mini.name.field", app)
        app.tapElement("mini.name.next")
        shot("imie-czuje", settle: 2)
        app.tapElement("mini.name.sadness")
        shot("imie-potrzebuje", settle: 2)
        app.tapElement("mini.name.sleep")
        shot("imie-zrobi", settle: 2)
        app.tapElement("mini.name.water")
        shot("imie-koniec", settle: 1.2)
    }

    @MainActor
    func testK_boxWordTomorrow() {
        part = "k"
        let app = launch(["-region", "PL", "-timeScale", "1"], language: nil)
        app.openMiniGame("worryBox")
        shot("pudelko-puste", settle: 1.2)
        type("A co, jesli mnie zwolnia?", into: "mini.box.text", app)
        app.tapElement("mini.box.next")
        shot("pudelko-teraz", settle: 1.2)
        app.tapElement("mini.box.now.no")
        shot("pudelko-godzina", settle: 1.2)
        app.tapElement("mini.box.hour")
        shot("pudelko-zamkniete", settle: 2)
        app.tapElement("mini.remind.no")
        app.tapElement("mini.waiting.item")
        app.tapElement("mini.box.open")
        shot("pudelko-wrocilo", settle: 1.2)
        app.tapElement("mini.close")

        app.openMiniGame("justSound")
        shot("slowo-wybor", settle: 1.2)
        app.tapElement("mini.sound.word.failure")
        shot("slowo-start", settle: 1.2)
        let word = app.node("mini.sound.word")
        for _ in 0..<14 { word.tap() }
        shot("slowo-rozpada", settle: 0.2)
        app.tapElement("mini.close")

        app.openMiniGame("tomorrow")
        shot("jutro-start", settle: 1.5)
        app.tapElement("mini.tomorrow.example")
        app.tapElement("mini.tomorrow.example")
        shot("jutro-okna", settle: 1.5)
        app.tapElement("mini.tomorrow.enough")
        shot("jutro-spi", settle: 1.5)
        app.tapElement("mini.remind.no")
        XCTAssertTrue(app.waitFor("mini.waiting.item"))
        // Two things wait here, and which one comes back first depends on the hour.
        let waiting = app.descendants(matching: .any).matching(identifier: "mini.waiting.item")
        waiting.element(boundBy: 1).tap()
        if !app.node("mini.tomorrow.show").waitForExistence(timeout: 5) {
            app.tapElement("mini.close")
            XCTAssertTrue(app.waitFor("mini.waiting.item"))
            waiting.element(boundBy: 0).tap()
        }
        app.tapElement("mini.tomorrow.show")
        shot("jutro-lista", settle: 1.5)
    }

    @MainActor
    func testL_deskClockBook() {
        part = "l"
        let app = launch(["-region", "PL", "-timeScale", "1", "-seed", "guesses,clockRunning"], language: nil)
        app.openMiniGame("onlyOne")
        shot("jedno-puste", settle: 1.2)
        for _ in 0..<4 { app.tapElement("mini.one.example") }
        shot("jedno-stol", settle: 1.2)
        app.tapElement("mini.one.all")
        shot("jedno-ktora", settle: 1.2)
        app.tapElement("mini.one.note")
        shot("jedno-kiedy", settle: 1.2)
        app.tapElement("mini.one.rest")
        shot("jedno-przypomniec", settle: 1.2)
        app.tapElement("mini.remind.no")
        shot("jedno-zostalo", settle: 1.2)
        app.tapElement("mini.close")

        app.tapElement("mini.row.howLong")
        shot("ile-chodzi", settle: 1.2)
        app.tapElement("mini.long.done")
        shot("ile-wynik", settle: 2.5)
        app.tapElement("mini.done")
        app.tapElement("mini.row.howLong")
        shot("ile-zgaduj", settle: 1.2)
        app.tapElement("mini.close")

        app.tapElement("mini.row.bookmark")
        shot("zakladka-gdzie", settle: 1.2)
        app.tapElement("mini.mark.place.mail")
        app.tapElement("mini.mark.move.read")
        shot("zakladka-pociagnij", settle: 1.2)
        app.tapElement("mini.mark.close")
        shot("zakladka-zamknieta", settle: 2)
        app.tapElement("mini.mark.when.none")
        app.tapElement("mini.waiting.item")
        shot("zakladka-wraca", settle: 1.2)
    }

    @MainActor
    func testM_stageMomentGlass() {
        part = "m"
        let app = launch(["-region", "PL", "-timeScale", "1", "-seed", "goodMoments"], language: nil)
        app.openMiniGame("rehearsal")
        shot("proba-plany", settle: 1.2)
        app.tapElement("mini.stage.plan")
        shot("proba-kurtyna", settle: 0.9)
        let act = app.node("mini.stage.act")
        for _ in 0..<60 where !act.isEnabled { Thread.sleep(forTimeInterval: 0.1) }
        shot("proba-otwarta", settle: 0.8)
        act.tap()
        shot("proba-ruch", settle: 0.5)
        app.tapElement("mini.close")

        app.tapElement("mini.row.stayGood")
        shot("dobre-puste", settle: 1.2)
        for answer in [0, 2, 0, 0] {
            app.tapElement("mini.good.show")
            app.tapElement("mini.good.answer.\(answer)")
        }
        shot("dobre-koniec", settle: 1.5)
        app.tapElement("mini.good.album")
        app.tapElement("mini.good.nextOne")
        shot("dobre-album", settle: 1.2)
        app.tapElement("mini.close")

        app.tapElement("mini.row.niceGuess")
        shot("milo-wybor", settle: 1.2)
        app.tapElement("mini.nice.idea.shower")
        shot("milo-zgaduj", settle: 1.2)
        app.tapElement("mini.nice.this")
        shot("milo-idz", settle: 1.2)
        app.tapElement("mini.nice.back")
        for _ in 0..<4 { app.tapElement("mini.nice.more") }
        shot("milo-po", settle: 1.2)
        app.tapElement("mini.nice.that")
        shot("milo-wynik", settle: 2)
    }

    @MainActor
    func testN_widgets() {
        part = "n"
        _ = launch(["-widgetGallery", "-region", "PL", "-seed", "letterWaiting,miniFavourites"], language: nil)
        shot("widzety", settle: 1.5)
    }

    /// What comes after "the same", in all its three looks, and the last pearl next to the one on Start.
    @MainActor
    func testO_somethingElse() {
        part = "o"
        for turn in ["0", "1", "2"] {
            let app = launch(["-region", "PL", "-timeScale", "20", "-openMini", "slowerRhythm", "-miniOtherTurn", turn], language: nil)
            app.tapElement("mini.rhythm.lead")
            Thread.sleep(forTimeInterval: 8)
            app.tapElement("mini.rhythm.enough")
            app.tapElement("mini.rate.same")
            switch turn {
            case "0":
                shot("inne-rzeczy", settle: 1.8)
            case "1":
                shot("inne-worek", settle: 1.5)
                app.tapElement("mini.sack.reach")
                shot("inne-z-worka", settle: 1.5)
            default:
                shot("inne-bez-telefonu", settle: 1.5)
                app.tapElement("mini.away.done")
                shot("koniec", settle: 2)
                app.tapElement("mini.done")
                shot("start-po-koncu", settle: 2)
            }
            app.terminate()
        }
    }
    /// 32–38, each at its start, in the middle and at its end.
    @MainActor
    func testP_concepts() {
        part = "p"
        func open(_ game: String, _ extra: [String] = []) -> XCUIApplication {
            let app = launch(["-region", "PL", "-openMini", game] + extra, language: nil)
            XCTAssertTrue(app.waitFor("mini.title"))
            return app
        }
        var app = open("spotlight")
        shot("reflektor", settle: 1.5)
        app.tapElement("mini.light.move")
        shot("reflektor-widz", settle: 1.2)
        for _ in 0..<3 { app.tapElement("mini.light.move") }
        shot("reflektor-nikt", settle: 1.2)
        app.tapElement("mini.light.off")
        shot("reflektor-koniec", settle: 1.2)
        app.terminate()

        app = open("secondHalf")
        shot("polowa", settle: 1.5)
        app.tapElement("mini.half.tear")
        shot("polowa-czysta", settle: 1.5)
        app.tapElement("mini.half.option.0")
        shot("polowa-start", settle: 1.2)
        app.terminate()

        app = open("sieve")
        app.tapElement("mini.sieve.sample")
        shot("sitko-tekst")
        app.tapElement("mini.sieve.pour")
        shot("sitko-pelne", settle: 1.2)
        app.tapElement("mini.sieve.shake")
        shot("sitko-ziarno", settle: 2.5)
        app.tapElement("mini.sieve.next")
        shot("sitko-odpowiedz", settle: 1.2)
        app.terminate()

        app = open("hanger")
        for mask in ["smile", "hear", "still", "interrupt"] { app.tapElement("mini.hanger.mask.\(mask)") }
        shot("wieszak-wybor")
        app.tapElement("mini.hanger.have")
        shot("wieszak-pelny", settle: 1.2)
        app.tapElement("mini.hanger.hang")
        shot("wieszak-jedno", settle: 1.5)
        for _ in 0..<3 {
            app.tapElement("mini.hanger.hang")
            Thread.sleep(forTimeInterval: 0.9)
        }
        shot("wieszak-ty", settle: 1.2)
        app.terminate()
    }

    @MainActor
    func testQ_conceptsOfPeopleAndOneself() {
        part = "q"
        func open(_ game: String, _ extra: [String] = []) -> XCUIApplication {
            let app = launch(["-region", "PL", "-openMini", game] + extra, language: nil)
            XCTAssertTrue(app.waitFor("mini.title"))
            return app
        }
        var app = open("knock")
        shot("zapukaj", settle: 1.5)
        app.tapElement("mini.knock.no")
        shot("zapukaj-kartony", settle: 1.2)
        for _ in 0..<3 {
            app.tapElement("mini.knock.push")
            Thread.sleep(forTimeInterval: 0.8)
        }
        shot("zapukaj-drzwi")
        for _ in 0..<3 { app.tapElement("mini.knock.tap") }
        shot("zapukaj-otwarte", settle: 2.5)
        app.terminate()

        app = open("doorChain")
        shot("lancuszek-prosba", settle: 1.5)
        app.tapElement("mini.chain.option.0")
        shot("lancuszek-nie-dzis", settle: 1.2)
        app.tapElement("mini.chain.place.2")
        shot("lancuszek-troche", settle: 1.2)
        app.tapElement("mini.chain.copy")
        shot("lancuszek-koniec", settle: 1.2)
        app.terminate()

        app = open("thread")
        shot("nic", settle: 1.5)
        app.tapElement("mini.thread.option.1")
        app.tapElement("mini.thread.option.0")
        shot("nic-dwa", settle: 1.2)
        app.tapElement("mini.thread.option.0")
        app.tapElement("mini.thread.option.0")
        shot("nic-cztery", settle: 1.2)
        app.tapElement("mini.thread.pull")
        shot("nic-trzyma", settle: 1.5)
        app.tapElement("mini.thread.keep")
        shot("nic-koniec", settle: 1.2)
        app.terminate()

        app = open("thread", ["-seed", "thread"])
        shot("nic-zachowana", settle: 1.5)
    }

    /// The same in English: other words, other lengths.
    @MainActor
    func testR_conceptsInEnglish() {
        part = "r"
        for (game, steps) in [("secondHalf", ["mini.half.tear"]), ("sieve", ["mini.sieve.sample", "mini.sieve.pour", "mini.sieve.shake"]),
                              ("hanger", ["mini.hanger.mask.interrupt", "mini.hanger.have"]), ("knock", ["mini.knock.no"]),
                              ("doorChain", ["mini.chain.option.1"]), ("spotlight", ["mini.light.move"]), ("thread", ["mini.thread.option.0"])] {
            let app = launch(["-region", "GB", "-openMini", game])
            for step in steps { app.tapElement(step) }
            shot(game, settle: 2.5)
            app.terminate()
        }
    }
}
