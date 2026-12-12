import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

// Testy jednostkowe: .\build.ps1 -Test (kod (:test) nie trafia do zwykłej aplikacji).

(:test)
function testPoolVisitsEveryIndexOnceThenStartsNewCycle(logger as Test.Logger) as Boolean {
    Application.Storage.deleteValue("test_pool");
    var pool = new ScramblePool(12, "test_pool");
    var seen = {} as Dictionary<Number, Boolean>;
    for (var i = 0; i < 12; i++) {
        var index = pool.draw();
        Test.assert(index >= 0 && index < 12);
        Test.assertMessage(!seen.hasKey(index), "powtórzony numer " + index);
        seen.put(index, true);
    }
    Test.assertEqual(12, pool.used());
    var cycle = pool.cycle();
    pool.draw();
    Test.assertEqual(cycle + 1, pool.cycle());
    Test.assertEqual(1, pool.used());
    Application.Storage.deleteValue("test_pool");
    return true;
}

(:test)
function testPoolKeepsProgressBetweenLaunches(logger as Test.Logger) as Boolean {
    Application.Storage.deleteValue("test_pool");
    var first = new ScramblePool(3000, "test_pool");
    var a = first.draw();
    var b = first.draw();
    var again = new ScramblePool(3000, "test_pool");
    Test.assertEqual(2, again.used());
    Test.assertEqual(first.cycle(), again.cycle());
    var c = again.draw();
    Test.assert(c != a && c != b);
    Application.Storage.deleteValue("test_pool");
    return true;
}

(:test)
function testPoolDataHasAllScrambles(logger as Test.Logger) as Boolean {
    Test.assertEqual(3000, PoolData.SIZE);
    Test.assert(ScramblePool.textAt(0).length() > 10);
    Test.assert(ScramblePool.textAt(1234).length() > 10);
    Test.assert(ScramblePool.textAt(PoolData.SIZE - 1).length() > 10);
    return true;
}

(:test)
function testDeckPrevNextWalksHistory(logger as Test.Logger) as Boolean {
    clearDeck();
    var pool = new ScramblePool(3000, "test_pool");
    var deck = new ScrambleDeck(pool, "test_deck");
    Test.assert(!deck.hasPrev());
    var first = deck.currentIndex();
    deck.next();
    var second = deck.currentIndex();
    Test.assert(second != first);
    Test.assert(deck.prev());
    Test.assertEqual(first, deck.currentIndex());
    Test.assert(!deck.prev());
    deck.next();
    Test.assertEqual(second, deck.currentIndex()); // do przodu po historii, bez losowania
    Test.assertEqual(2, pool.used());
    deck.next();
    Test.assertEqual(3, pool.used());               // na końcu historii losuje nowy
    clearDeck();
    return true;
}

(:test)
function testDeckHistoryIsCapped(logger as Test.Logger) as Boolean {
    clearDeck();
    var pool = new ScramblePool(3000, "test_pool");
    var deck = new ScrambleDeck(pool, "test_deck");
    for (var i = 0; i < ScrambleDeck.MAX_HISTORY + 10; i++) {
        deck.next();
    }
    var steps = 0;
    while (deck.prev()) {
        steps++;
    }
    Test.assertEqual(ScrambleDeck.MAX_HISTORY - 1, steps);
    clearDeck();
    return true;
}

(:test)
function testEarlyReleaseDoesNothing(logger as Test.Logger) as Boolean {
    var t = new SolveTimer();
    t.press(0);
    Test.assertEqual(EVT_NONE, t.tick(500));
    Test.assertEqual(EVT_NONE, t.release(900));
    Test.assertEqual(STATE_IDLE, t.state);
    Test.assert(!t.holding);
    return true;
}

(:test)
function testHoldOneSecondThenReleaseStartsAndTapStops(logger as Test.Logger) as Boolean {
    var t = new SolveTimer();
    t.press(1000);
    Test.assertEqual(EVT_NONE, t.tick(1900));
    Test.assertEqual(EVT_READY, t.tick(2000));
    Test.assert(t.ready);
    Test.assertEqual(EVT_STARTED, t.release(2500));
    Test.assertEqual(STATE_RUNNING, t.state);
    Test.assertEqual(EVT_STOPPED, t.stop(2500 + 12345));
    Test.assertEqual(12345, t.lastTime);
    Test.assertEqual(PENALTY_NONE, t.lastPenalty);
    Test.assertEqual(STATE_IDLE, t.state);
    return true;
}

(:test)
function testInspectionFlowAndPenalties(logger as Test.Logger) as Boolean {
    var t = new SolveTimer();
    t.inspection = true;
    t.press(0);
    Test.assert(!t.holding); // w spoczynku z inspekcją dotyk nie "ładuje" startu
    Test.assertEqual(EVT_INSPECTION, t.release(100));
    Test.assertEqual(STATE_INSPECTING, t.state);
    Test.assertEqual(EVT_CALL_8, t.tick(8100));
    Test.assertEqual(EVT_CALL_12, t.tick(12100));
    t.press(14800);
    Test.assertEqual(EVT_READY, t.tick(15800));
    Test.assertEqual(EVT_STARTED, t.release(15900)); // 15.8 s inspekcji -> +2
    t.stop(25900);
    Test.assertEqual(PENALTY_PLUS2, t.lastPenalty);
    Test.assertEqual(10000, t.lastTime);

    Test.assertEqual(PENALTY_NONE, SolveTimer.penaltyFor(15000));
    Test.assertEqual(PENALTY_PLUS2, SolveTimer.penaltyFor(16999));
    Test.assertEqual(PENALTY_DNF, SolveTimer.penaltyFor(17000));
    return true;
}

(:test)
function testCancelInspection(logger as Test.Logger) as Boolean {
    var t = new SolveTimer();
    t.inspection = true;
    t.press(0);
    t.release(50);
    t.cancelInspection();
    Test.assertEqual(STATE_IDLE, t.state);
    Test.assert(!t.isBusy());
    return true;
}

(:test)
function testFormatTime(logger as Test.Logger) as Boolean {
    Test.assertEqual("0.00", Util.formatTime(0));
    Test.assertEqual("0.99", Util.formatTime(999));
    Test.assertEqual("12.34", Util.formatTime(12345));
    Test.assertEqual("59.99", Util.formatTime(59999));
    Test.assertEqual("1:02.34", Util.formatTime(62345));
    return true;
}

(:test)
function testSplitWords(logger as Test.Logger) as Boolean {
    var words = Util.splitWords("R U' F2");
    Test.assertEqual(3, words.size());
    Test.assertEqual("F2", words[2]);
    Test.assertEqual(2, Util.splitWords("  R   U ").size());
    Test.assertEqual(0, Util.splitWords("").size());
    return true;
}

// Pomocnicza (bez (:test), bo taka funkcja musiałaby być testem).
function clearDeck() as Void {
    Application.Storage.deleteValue("test_pool");
    Application.Storage.deleteValue("test_deck_h");
    Application.Storage.deleteValue("test_deck_p");
}
