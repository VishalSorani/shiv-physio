/// Writes Gujarati text in English letters, e.g. "રાજ પટેલ" → "Raj Patel".
///
/// Used by the PDFs: the PDF library cannot join Gujarati letters, so
/// Gujarati names and notes would print broken. Other text is kept as is.
class GujaratiRomanizer {
  GujaratiRomanizer._();

  static const Map<String, String> _consonants = {
    'ક': 'k', 'ખ': 'kh', 'ગ': 'g', 'ઘ': 'gh', 'ઙ': 'n', //
    'ચ': 'ch', 'છ': 'chh', 'જ': 'j', 'ઝ': 'jh', 'ઞ': 'n',
    'ટ': 't', 'ઠ': 'th', 'ડ': 'd', 'ઢ': 'dh', 'ણ': 'n',
    'ત': 't', 'થ': 'th', 'દ': 'd', 'ધ': 'dh', 'ન': 'n',
    'પ': 'p', 'ફ': 'f', 'બ': 'b', 'ભ': 'bh', 'મ': 'm',
    'ય': 'y', 'ર': 'r', 'લ': 'l', 'ળ': 'l', 'વ': 'v',
    'શ': 'sh', 'ષ': 'sh', 'સ': 's', 'હ': 'h',
  };

  static const Map<String, String> _vowels = {
    'અ': 'a', 'આ': 'a', 'ઇ': 'i', 'ઈ': 'i', 'ઉ': 'u', 'ઊ': 'u', //
    'ઋ': 'ru', 'ઌ': 'lu', 'ઍ': 'e', 'એ': 'e', 'ઐ': 'ai', 'ઑ': 'o',
    'ઓ': 'o', 'ઔ': 'au',
  };

  static const Map<String, String> _signs = {
    'ા': 'a', 'િ': 'i', 'ી': 'i', 'ુ': 'u', 'ૂ': 'u', 'ૃ': 'ru', //
    'ૄ': 'ru', 'ૅ': 'e', 'ે': 'e', 'ૈ': 'ai', 'ૉ': 'o', 'ો': 'o',
    'ૌ': 'au',
  };

  static const String _virama = '્';
  static const String _nukta = '઼';

  static bool _isGujarati(int rune) => rune >= 0x0A80 && rune <= 0x0AFF;

  /// [text] with every Gujarati word in English letters.
  static String romanize(String text) {
    if (!text.runes.any(_isGujarati)) return text;
    final out = StringBuffer();
    final word = StringBuffer();
    var words = 0;
    void flush() {
      if (word.isEmpty) return;
      out.write(_word(word.toString()));
      word.clear();
      words++;
    }

    for (final rune in text.runes) {
      if (_isGujarati(rune) && !_isGujaratiDigit(rune)) {
        word.writeCharCode(rune);
      } else {
        flush();
        out.write(
          _isGujaratiDigit(rune)
              ? String.fromCharCode(rune - 0x0AE6 + 0x30)
              : String.fromCharCode(rune),
        );
      }
    }
    flush();
    final result = out.toString();
    // Short texts are names or places: every word starts with a capital.
    // Sentences are notes: only the first letter.
    final isName =
        words <= 4 &&
        result.trim().split(RegExp(r'\s+')).length <= 4 &&
        !result.contains(RegExp(r'[.!?]'));
    return isName ? _titleCase(result) : _capitalFirst(result);
  }

  static bool _isGujaratiDigit(int rune) => rune >= 0x0AE6 && rune <= 0x0AEF;

  /// One Gujarati word: letters grouped into syllables, then the silent
  /// "a" dropped as it is when speaking ("કમલેશ" → "kamlesh", not
  /// "kamalesha").
  static String _word(String word) {
    final units = <_Syllable>[];
    var joining = false; // The last letter had a virama
    for (final ch in word.split('')) {
      final consonant = _consonants[ch];
      if (consonant != null) {
        if (joining && units.isNotEmpty) {
          units.last
            ..consonants += consonant
            ..vowel = 'a'
            ..inherent = true
            ..cluster = true;
        } else {
          units.add(_Syllable(consonant));
        }
        joining = false;
      } else if (ch == _virama) {
        if (units.isNotEmpty) {
          units.last
            ..vowel = ''
            ..inherent = false;
        }
        joining = true;
      } else if (_signs[ch] case final sign?) {
        if (units.isNotEmpty) {
          units.last
            ..vowel = sign
            ..inherent = false;
        } else {
          units.add(_Syllable.vowel(sign));
        }
        joining = false;
      } else if (_vowels[ch] case final vowel?) {
        units.add(_Syllable.vowel(vowel));
        joining = false;
      } else if (ch == 'ં' || ch == 'ઁ') {
        _tail(units, 'n');
      } else if (ch == 'ઃ') {
        _tail(units, 'h');
      } else if (ch == 'ૐ') {
        units.add(_Syllable.vowel('om'));
        joining = false;
      } else if (ch == _nukta || ch == 'ઽ') {
        // No sound of its own
      }
    }

    // Drop the silent "a", from the end of the word to its start
    for (var i = units.length - 1; i >= 0; i--) {
      final u = units[i];
      if (!u.inherent || u.cluster || u.tail.isNotEmpty) continue;
      if (i == units.length - 1) {
        if (units.length > 1) u.vowel = '';
        continue;
      }
      if (i == 0) continue;
      final next = units[i + 1];
      final prev = units[i - 1];
      if (next.consonants.isNotEmpty &&
          next.vowel.isNotEmpty &&
          prev.vowel.isNotEmpty) {
        u.vowel = '';
      }
    }
    return units.map((u) => '${u.consonants}${u.vowel}${u.tail}').join();
  }

  static void _tail(List<_Syllable> units, String sound) {
    if (units.isEmpty) {
      units.add(_Syllable.vowel(sound));
    } else {
      units.last.tail += sound;
    }
  }

  static String _titleCase(String s) => s.replaceAllMapped(
    RegExp(r'(^|[\s(/,.-])([a-z])'),
    (m) => '${m[1]}${m[2]!.toUpperCase()}',
  );

  static String _capitalFirst(String s) => s.replaceFirstMapped(
    RegExp(r'^(\s*)([a-z])'),
    (m) => '${m[1]}${m[2]!.toUpperCase()}',
  );
}

class _Syllable {
  String consonants;
  String vowel;

  /// The vowel is the "a" every letter has unless a sign changes it.
  bool inherent;

  /// Two or more letters joined, like "ન્દ્ર"; their "a" is spoken.
  bool cluster = false;

  /// "n" or "h" after the vowel.
  String tail = '';

  _Syllable(this.consonants) : vowel = 'a', inherent = true;

  _Syllable.vowel(this.vowel) : consonants = '', inherent = false;
}
