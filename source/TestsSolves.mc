import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

// Testy zapisu ułożeń i średnich (.\build.ps1 -Test).

(:test)
function testAverageDropsBestAndWorst(logger as Test.Logger) as Boolean {
    Test.assertEqual(11000, Stats.average([10000, 12000, 11000, 13000, 9000] as Array<Number>));
    // średnia zaokrąglona do setnych: 37041 / 3 = 12347 ms -> 12.35
    Test.assertEqual(12350, Stats.average([12345, 12346, 12350, 1000, 20000] as Array<Number>));
    return true;
}

(:test)
function testAverageWithDnf(logger as Test.Logger) as Boolean {
    // jeden DNF = najgorszy czas, zostaje odrzucony
    Test.assertEqual(11000, Stats.average([10000, DNF_TIME, 12000, 11000, 9000] as Array<Number>));
    // dwa DNF w ao5 = DNF
    Test.assertEqual(DNF_TIME, Stats.average([10000, DNF_TIME, 12000, DNF_TIME, 9000] as Array<Number>));
    // ao12: jeden DNF odrzucony, liczy się 10 środkowych
    var twelve = [DNF_TIME, 1000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 12000] as Array<Number>;
    Test.assertEqual(10200, Stats.average(twelve));
    Test.assertEqual("DNF", Stats.format(DNF_TIME));
    Test.assertEqual("-", Stats.format(null));
    return true;
}

(:test)
function testPenaltiesChangeEffectiveTime(logger as Test.Logger) as Boolean {
    Test.assertEqual(10000, Stats.effective(10000, PENALTY_NONE));
    Test.assertEqual(12000, Stats.effective(10000, PENALTY_PLUS2));
    Test.assertEqual(DNF_TIME, Stats.effective(10000, PENALTY_DNF));
    return true;
}

(:test)
function testCurrentAveragesFromStore(logger as Test.Logger) as Boolean {
    var store = freshStore(1000);
    for (var i = 0; i < 4; i++) {
        store.add(10000, PENALTY_NONE, i, 0);
    }
    var averages = Stats.currentAverages(store);
    Test.assert(averages[0] == null);                   // za mało na ao5
    store.add(20000, PENALTY_NONE, 4, 0);
    averages = Stats.currentAverages(store);
    Test.assertEqual(10000, averages[0]);
    Test.assert(averages[1] == null);                   // za mało na ao12

    // +2 na ostatnim: 20000 -> 22000, nadal odrzucony jako najgorszy
    var last = store.latestId() as Number;
    store.setPenalty(last, PENALTY_PLUS2);
    Test.assertEqual(10000, Stats.currentAverages(store)[0]);

    // dwa DNF wśród ostatnich pięciu
    store.setPenalty(last, PENALTY_DNF);
    store.setPenalty(last - 1, PENALTY_DNF);
    Test.assertEqual(DNF_TIME, Stats.currentAverages(store)[0]);

    // usunięte ułożenia nie liczą się do średniej
    store.remove(last);
    store.remove(last - 1);
    Test.assert(Stats.currentAverages(store)[0] == null);

    for (var i = 0; i < 9; i++) {
        store.add(11000, PENALTY_NONE, i, 0);
    }
    averages = Stats.currentAverages(store);
    Test.assertEqual(11000, averages[0]);
    Test.assertEqual(10800, averages[1]); // 12 czasów: 3 x 10000 i 9 x 11000 -> (2 x 10000 + 8 x 11000) / 10
    store.clear();
    return true;
}

(:test)
function testSolvesSurviveRestart(logger as Test.Logger) as Boolean {
    var store = freshStore(1000);
    store.add(12340, PENALTY_NONE, 17, 1700000000);
    var second = store.add(15000, PENALTY_NONE, 2999, 1700000100);
    var third = store.add(9000, PENALTY_NONE, 5, 1700000200);
    store.setPenalty(second, PENALTY_PLUS2);
    store.remove(third);

    var loaded = new SolveStore("test_solves", 1000);
    Test.assertEqual(second, loaded.latestId());
    Test.assertEqual(15000, loaded.time(second));
    Test.assertEqual(PENALTY_PLUS2, loaded.penalty(second));
    Test.assertEqual(2999, loaded.scramble(second));
    Test.assertEqual(1700000100, loaded.date(second));
    Test.assert(!loaded.contains(third));
    var first = loaded.previousId(second) as Number;
    Test.assertEqual(12340, loaded.time(first));
    Test.assertEqual(17, loaded.scramble(first));
    Test.assert(loaded.previousId(first) == null);

    loaded.clear();
    Test.assert(new SolveStore("test_solves", 1000).isEmpty());
    return true;
}

(:test)
function testStoreKeepsLast1000Solves(logger as Test.Logger) as Boolean {
    Test.assertEqual(1000, MAX_SOLVES);
    var store = freshStore(MAX_SOLVES);
    for (var i = 0; i < 1150; i++) {
        store.add(10000 + i, PENALTY_NONE, i % 3000, i);
    }
    Test.assertEqual(150, store.firstId());
    Test.assertEqual(1150, store.endId());
    Test.assertEqual(11149, store.time(store.latestId() as Number));
    Test.assert(!store.contains(149));
    Test.assertEqual(10150, store.time(150));
    // paczka 0 (ułożenia 0..99) została skasowana, paczka 1 jeszcze ma 150..199
    Test.assert(Application.Storage.getValue("test_solves_0") == null);
    Test.assert(Application.Storage.getValue("test_solves_1") != null);

    var reloaded = new SolveStore("test_solves", MAX_SOLVES);
    var count = 0;
    var id = reloaded.latestId();
    while (id != null) {
        count++;
        id = reloaded.previousId(id);
    }
    Test.assertEqual(1000, count);
    reloaded.clear();
    Test.assert(Application.Storage.getValue("test_solves_11") == null);
    return true;
}

(:test)
function testBestAverages(logger as Test.Logger) as Boolean {
    var store = freshStore(1000);
    Application.Storage.deleteValue("test_best");
    var best = new BestAverages(store, "test_best");
    var times = [12000, 11000, 13000, 9000, 10000, 15000, 8000, 8000, 8000, 30000, 14000, 12000, 11000] as Array<Number>;
    for (var i = 0; i < times.size(); i++) {
        store.add(times[i], PENALTY_NONE, i, 0);
        var averages = Stats.currentAverages(store);
        best.onAdded(averages[0], averages[1]);
    }
    var best5 = best.best5;
    var best12 = best.best12;
    // najlepsze ao5: 10000, 15000, 8000, 8000, 8000 -> (10000 + 8000 + 8000) / 3 = 8.67
    Test.assertEqual(8670, best5);
    Test.assert(best12 != null);

    // po przeliczeniu od zera to samo
    best.recomputeNow();
    Test.assertEqual(best5, best.best5);
    Test.assertEqual(best12, best.best12);

    // zapamiętane po ponownym uruchomieniu
    var loaded = new BestAverages(store, "test_best");
    Test.assertEqual(best5, loaded.best5);
    Test.assertEqual(best12, loaded.best12);

    // dwa DNF w najlepszych piątkach: przeliczenie znajduje pierwszą (12, 11, 13, 9, 10 -> 11.00)
    store.setPenalty(6, PENALTY_DNF);
    store.setPenalty(7, PENALTY_DNF);
    best.recomputeNow();
    Test.assertEqual(11000, best.best5);

    store.clear();
    best.reset();
    Test.assert(best.best5 == null);
    Application.Storage.deleteValue("test_best");
    return true;
}

function freshStore(maxSolves as Number) as SolveStore {
    var store = new SolveStore("test_solves", maxSolves);
    store.clear();
    return store;
}
