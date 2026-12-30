class EscPosBuilder {
  final List<int> _buffer = [];
  final int columns;

  EscPosBuilder({this.columns = 32});

  EscPosBuilder init() {
    _buffer.addAll([0x1B, 0x40]); // ESC @
    return this;
  }

  /// Seleciona tabela de caracteres ESC/POS (ex.: 2 = CP850, 3 = CP860).
  EscPosBuilder codePage(int table) {
    _buffer.addAll([0x1B, 0x74, table & 0xFF]);
    return this;
  }

  EscPosBuilder alignLeft() {
    _buffer.addAll([0x1B, 0x61, 0x00]);
    return this;
  }

  EscPosBuilder alignCenter() {
    _buffer.addAll([0x1B, 0x61, 0x01]);
    return this;
  }

  EscPosBuilder bold(bool enabled) {
    _buffer.addAll([0x1B, 0x45, enabled ? 0x01 : 0x00]);
    return this;
  }

  EscPosBuilder text(String value, {bool useCp850 = true}) {
    for (final rune in value.runes) {
      if (rune < 0x80) {
        _buffer.add(rune);
        continue;
      }
      if (useCp850) {
        final mapped = _cp850Map[rune];
        if (mapped != null) {
          _buffer.add(mapped);
          continue;
        }
      }
      final fallback = _asciiFallback[rune];
      if (fallback != null) {
        _buffer.addAll(fallback.codeUnits);
      } else {
        _buffer.add(0x3F); // '?'
      }
    }
    return this;
  }

  EscPosBuilder line([String value = '', bool useCp850 = true]) {
    text(value, useCp850: useCp850);
    _buffer.add(0x0A);
    return this;
  }

  EscPosBuilder divider([String char = '-']) {
    final unit = char.isEmpty ? '-' : char.substring(0, 1);
    return line(unit * columns, false);
  }

  EscPosBuilder leftRight(String left, String right, {bool useCp850 = true}) {
    final safeRight = right.length >= columns
        ? right.substring(right.length - columns)
        : right;
    final availableForLeft = columns - safeRight.length - 1;
    final safeLeft = availableForLeft <= 0
        ? ''
        : (left.length > availableForLeft
            ? left.substring(0, availableForLeft)
            : left);
    final spaces = (columns - safeLeft.length - safeRight.length).clamp(1, columns);
    return line('$safeLeft${' ' * spaces}$safeRight',  useCp850);
  }

  EscPosBuilder feed(int lines) {
    _buffer.addAll([0x1B, 0x64, lines.clamp(0, 255)]);
    return this;
  }

  List<int> build() => List<int>.from(_buffer);

  static const Map<int, int> _cp850Map = {
    0x00C7: 0x80, // Ç
    0x00FC: 0x81, // ü
    0x00E9: 0x82, // é
    0x00E2: 0x83, // â
    0x00E3: 0xC6, // ã (variação comum em firmwares locais)
    0x00E0: 0x85, // à
    0x00E7: 0x87, // ç
    0x00EA: 0x88, // ê
    0x00ED: 0xA1, // í
    0x00F3: 0xA2, // ó
    0x00F4: 0x93, // ô
    0x00F5: 0xE4, // õ (variação OEM)
    0x00FA: 0xA3, // ú
    0x00C3: 0xC7, // Ã
    0x00D3: 0xE0, // Ó
    0x00C9: 0x90, // É
  };

  static const Map<int, String> _asciiFallback = {
    0x00C7: 'C',
    0x00E7: 'c',
    0x00E3: 'a',
    0x00C3: 'A',
    0x00F5: 'o',
    0x00D5: 'O',
    0x00E1: 'a',
    0x00E0: 'a',
    0x00E2: 'a',
    0x00E9: 'e',
    0x00EA: 'e',
    0x00ED: 'i',
    0x00F3: 'o',
    0x00F4: 'o',
    0x00FA: 'u',
    0x00FC: 'u',
  };
}