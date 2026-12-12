import Toybox.Lang;

module Util {

    function gcd(a as Number, b as Number) as Number {
        while (b != 0) {
            var t = a % b;
            a = b;
            b = t;
        }
        return a;
    }

    // Dzieli tekst po spacjach, pomija puste fragmenty.
    function splitWords(text as String) as Array<String> {
        var words = [] as Array<String>;
        var rest = text;
        while (true) {
            var i = rest.find(" ");
            if (i == null) {
                if (rest.length() > 0) {
                    words.add(rest);
                }
                break;
            }
            if (i > 0) {
                words.add(rest.substring(0, i) as String);
            }
            rest = rest.substring(i + 1, rest.length()) as String;
        }
        return words;
    }

    // 12345 ms -> "12.34", 62345 ms -> "1:02.34". Setne części ucinane, jak w WCA.
    function formatTime(ms as Number) as String {
        if (ms < 0) {
            ms = 0;
        }
        var centis = (ms / 10) % 100;
        var totalSeconds = ms / 1000;
        var minutes = totalSeconds / 60;
        var seconds = totalSeconds % 60;
        if (minutes > 0) {
            return minutes.format("%d") + ":" + seconds.format("%02d") + "." + centis.format("%02d");
        }
        return seconds.format("%d") + "." + centis.format("%02d");
    }
}
