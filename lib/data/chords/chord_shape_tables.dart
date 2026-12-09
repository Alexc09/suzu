// The facts behind the chord shapes: familiar open shapes and shapes that slide along the neck. Data
// only. Frets run from the lowest string (ukulele: G C E A). Fingers: 1 index … 4 little finger,
// 0 = open or not played; the same finger on two strings is one finger laid flat (a barre).
// `test/data/chords/chord_shapes_test.dart` checks every shape: only notes of the chord, at most
// 4 fingers.

/// A shape near the nut. `x` in [frets] = string not played.
typedef OpenShape = ({String frets, String fingers});

/// A shape that slides. [frets] count from the first finger's place; null = not played. [root]:
/// guitar = the string whose fret is the chord's place, ukulele = the chord it gives at the nut.
typedef MovableShape = ({int root, List<int?> frets, String fingers});

/// By root and kind of chord.
const Map<(int, String), OpenShape> guitarOpenShapes = {
  (0, ''): (frets: 'x32010', fingers: '032010'),
  (9, ''): (frets: 'x02220', fingers: '001230'),
  (7, ''): (frets: '320003', fingers: '210003'),
  (4, ''): (frets: '022100', fingers: '023100'),
  (2, ''): (frets: 'xx0232', fingers: '000132'),
  (9, 'm'): (frets: 'x02210', fingers: '002310'),
  (4, 'm'): (frets: '022000', fingers: '023000'),
  (2, 'm'): (frets: 'xx0231', fingers: '000231'),
  (9, '7'): (frets: 'x02020', fingers: '002030'),
  (4, '7'): (frets: '020100', fingers: '020100'),
  (2, '7'): (frets: 'xx0212', fingers: '000213'),
  (7, '7'): (frets: '320001', fingers: '320001'),
  (0, '7'): (frets: 'x32310', fingers: '032410'),
  (11, '7'): (frets: 'x21202', fingers: '021304'),
  (0, 'M7'): (frets: 'x32000', fingers: '032000'),
  (5, 'M7'): (frets: 'xx3210', fingers: '003210'),
  (9, 'M7'): (frets: 'x02120', fingers: '002130'),
  (2, 'M7'): (frets: 'xx0222', fingers: '000123'),
  (4, 'M7'): (frets: '021100', fingers: '031200'),
  (7, 'M7'): (frets: '320002', fingers: '320001'),
  (9, 'm7'): (frets: 'x02010', fingers: '002010'),
  (4, 'm7'): (frets: '020000', fingers: '020000'),
  (2, 'm7'): (frets: 'xx0211', fingers: '000211'),
  (9, 'sus2'): (frets: 'x02200', fingers: '001200'),
  (2, 'sus2'): (frets: 'xx0230', fingers: '000130'),
  (9, 'sus4'): (frets: 'x02230', fingers: '001230'),
  (2, 'sus4'): (frets: 'xx0233', fingers: '000134'),
  (4, 'sus4'): (frets: '022200', fingers: '023400'),
  (0, 'sus4'): (frets: 'x33011', fingers: '034011'),
  (9, '6'): (frets: 'x02222', fingers: '001111'),
  (4, '6'): (frets: '022120', fingers: '023140'),
  (2, '6'): (frets: 'xx0202', fingers: '000203'),
  (0, '6'): (frets: 'x32210', fingers: '042310'),
  (7, '6'): (frets: '320000', fingers: '210000'),
  (9, 'm6'): (frets: 'x02212', fingers: '002314'),
  (4, 'm6'): (frets: '022020', fingers: '023040'),
  (2, 'm6'): (frets: 'xx0201', fingers: '000201'),
  (4, '7(9)'): (frets: '020102', fingers: '020103'),
  (0, 'add9'): (frets: 'x32030', fingers: '021030'),
  (9, 'add9'): (frets: 'x02420', fingers: '001420'),
};

/// Guitar shapes with another note in the bass (C/E), by root, kind of chord and bass note. Any other
/// one is shown without its bass note.
const Map<(int, String, int), OpenShape> guitarBassShapes = {
  (0, '', 4): (frets: '032010', fingers: '032010'),
  (0, '', 7): (frets: '332010', fingers: '342010'),
  (0, '', 11): (frets: 'x22010', fingers: '023010'),
  (0, '', 10): (frets: 'x12010', fingers: '013020'),
  (0, 'M7', 4): (frets: '032000', fingers: '032000'),
  (2, '', 6): (frets: '200232', fingers: '100243'),
  (2, '', 9): (frets: 'x00232', fingers: '000132'),
  (2, '', 0): (frets: 'x30232', fingers: '030142'),
  (2, '7', 6): (frets: '2x0212', fingers: '200314'),
  (2, 'm', 0): (frets: 'x30231', fingers: '030241'),
  (2, 'm', 9): (frets: 'x00231', fingers: '000231'),
  (2, 'm', 5): (frets: 'xx3231', fingers: '003241'),
  (2, 'm7', 0): (frets: 'x30211', fingers: '030211'),
  (4, '', 8): (frets: '4x2100', fingers: '402100'),
  (4, '', 11): (frets: 'x22100', fingers: '023100'),
  (4, '', 2): (frets: 'xx0100', fingers: '000100'),
  (4, '7', 8): (frets: '4x0100', fingers: '400100'),
  (4, 'm', 2): (frets: 'xx0000', fingers: '000000'),
  (4, 'm', 7): (frets: '322000', fingers: '312000'),
  (4, 'm', 11): (frets: 'x22000', fingers: '012000'),
  (4, 'm7', 2): (frets: 'xx0000', fingers: '000000'),
  (5, '', 0): (frets: 'x33211', fingers: '034211'),
  (5, '', 9): (frets: 'x03211', fingers: '003211'),
  (5, '', 4): (frets: 'xx2211', fingers: '002311'),
  (5, 'M7', 0): (frets: 'x33210', fingers: '034210'),
  (5, 'M7', 9): (frets: 'x03210', fingers: '003210'),
  (6, 'm', 4): (frets: '044222', fingers: '034111'),
  (6, 'm7', 4): (frets: '042222', fingers: '031111'),
  (7, '', 11): (frets: 'x20003', fingers: '010003'),
  (7, '', 2): (frets: 'xx0003', fingers: '000003'),
  (7, '', 5): (frets: '1x0003', fingers: '100003'),
  (7, '', 6): (frets: '2x0003', fingers: '100002'),
  (7, '7', 11): (frets: 'x20001', fingers: '020001'),
  (7, 'M7', 11): (frets: 'x20002', fingers: '010002'),
  (9, '', 1): (frets: 'x42220', fingers: '041230'),
  (9, '', 4): (frets: '002220', fingers: '001230'),
  (9, '', 7): (frets: '302220', fingers: '401230'),
  (9, 'm', 7): (frets: '302210', fingers: '402310'),
  (9, 'm', 4): (frets: '002210', fingers: '002310'),
  (9, 'm', 0): (frets: 'x32210', fingers: '042310'),
  (9, 'm7', 7): (frets: '302010', fingers: '302010'),
  (9, 'm7', 4): (frets: '002010', fingers: '002010'),
  (10, '', 2): (frets: 'xx0331', fingers: '000341'),
  (10, '', 5): (frets: 'xx3331', fingers: '002341'),
  (11, 'm', 9): (frets: 'x04432', fingers: '003421'),
  (11, 'm', 2): (frets: 'xx0432', fingers: '000321'),
  (1, 'm', 11): (frets: 'x22120', fingers: '023140'),
};

/// By root and kind of chord.
const Map<(int, String), OpenShape> ukuleleOpenShapes = {
  (0, ''): (frets: '0003', fingers: '0003'),
  (7, ''): (frets: '0232', fingers: '0132'),
  (2, ''): (frets: '2220', fingers: '1230'),
  (9, ''): (frets: '2100', fingers: '2100'),
  (5, ''): (frets: '2010', fingers: '2010'),
  (4, ''): (frets: '4442', fingers: '2341'),
  (10, ''): (frets: '3211', fingers: '3211'),
  (9, 'm'): (frets: '2000', fingers: '2000'),
  (2, 'm'): (frets: '2210', fingers: '2310'),
  (4, 'm'): (frets: '0432', fingers: '0321'),
  (7, 'm'): (frets: '0231', fingers: '0231'),
  (0, 'm'): (frets: '0333', fingers: '0123'),
  (5, 'm'): (frets: '1013', fingers: '1024'),
  (11, 'm'): (frets: '4222', fingers: '3111'),
  (0, '7'): (frets: '0001', fingers: '0001'),
  (7, '7'): (frets: '0212', fingers: '0213'),
  (2, '7'): (frets: '2223', fingers: '1112'),
  (9, '7'): (frets: '0100', fingers: '0100'),
  (4, '7'): (frets: '1202', fingers: '1203'),
  (5, '7'): (frets: '2313', fingers: '2314'),
  (11, '7'): (frets: '2322', fingers: '1211'),
  (0, 'M7'): (frets: '0002', fingers: '0002'),
  (5, 'M7'): (frets: '2413', fingers: '2413'),
  (9, 'm7'): (frets: '0000', fingers: '0000'),
  (4, 'm7'): (frets: '0202', fingers: '0203'),
  (2, 'm7'): (frets: '2213', fingers: '2314'),
};

/// By kind of chord.
const Map<String, List<MovableShape>> guitarMovableShapes = {
  '': [
    (root: 0, frets: [0, 2, 2, 1, 0, 0], fingers: '134211'),
    (root: 1, frets: [null, 0, 2, 2, 2, 0], fingers: '012341'),
  ],
  'm': [
    (root: 0, frets: [0, 2, 2, 0, 0, 0], fingers: '134111'),
    (root: 1, frets: [null, 0, 2, 2, 1, 0], fingers: '013421'),
  ],
  '7': [
    (root: 0, frets: [0, 2, 0, 1, 0, 0], fingers: '131211'),
    (root: 1, frets: [null, 0, 2, 0, 2, 0], fingers: '013141'),
  ],
  'M7': [
    (root: 0, frets: [0, null, 1, 1, 0, null], fingers: '103420'),
    (root: 1, frets: [null, 0, 2, 1, 2, 0], fingers: '013241'),
  ],
  'm7': [
    (root: 0, frets: [0, 2, 0, 0, 0, 0], fingers: '131111'),
    (root: 1, frets: [null, 0, 2, 0, 1, 0], fingers: '013121'),
  ],
  'dim': [
    (root: 0, frets: [0, 1, 2, 0, null, null], fingers: '123100'),
    (root: 1, frets: [null, 0, 1, 2, 1, null], fingers: '012430'),
  ],
  'dim7': [
    (root: 0, frets: [0, null, -1, 0, -1, null], fingers: '201310'),
    (root: 1, frets: [null, 0, 1, -1, 1, null], fingers: '023140'),
  ],
  'm7-5': [
    (root: 0, frets: [0, null, 0, 0, -1, null], fingers: '203410'),
    (root: 1, frets: [null, 0, 1, 0, 1, null], fingers: '013240'),
  ],
  'aug': [
    (root: 0, frets: [0, null, 2, 1, 1, null], fingers: '104230'),
    (root: 1, frets: [null, 0, 3, 2, 2, null], fingers: '014230'),
  ],
  'sus2': [
    (root: 0, frets: [0, 2, null, -1, 0, null], fingers: '240130'),
    (root: 1, frets: [null, 0, 2, 2, 0, 0], fingers: '013411'),
  ],
  'sus4': [
    (root: 0, frets: [0, 2, 2, 2, 0, 0], fingers: '123411'),
    (root: 1, frets: [null, 0, 2, 2, 3, 0], fingers: '012341'),
  ],
  '6': [
    (root: 0, frets: [0, null, -1, 1, 0, null], fingers: '201430'),
    (root: 1, frets: [null, 0, 2, 2, 2, 2], fingers: '013333'),
  ],
  'm6': [
    (root: 0, frets: [0, null, -1, 0, 0, null], fingers: '201340'),
    (root: 1, frets: [null, 0, null, -1, 1, 0], fingers: '020143'),
  ],
  '7(9)': [
    (root: 0, frets: [0, 2, 0, 1, 0, 2], fingers: '131214'),
    (root: 1, frets: [null, 0, -1, 0, 0, 0], fingers: '021333'),
  ],
  'add9': [
    (root: 1, frets: [null, 0, -1, -3, 0, -3], fingers: '032141'),
    (root: 2, frets: [null, null, 0, -1, -2, 0], fingers: '003214'),
  ],
  '5': [
    (root: 0, frets: [0, 2, 2, null, null, null], fingers: '134000'),
    (root: 1, frets: [null, 0, 2, 2, null, null], fingers: '013400'),
  ],
  '-5': [
    (root: 1, frets: [null, 0, 1, 2, 2, null], fingers: '012340'),
  ],
  '7-5': [
    (root: 1, frets: [null, 0, 1, 0, 2, null], fingers: '012130'),
  ],
};

/// By kind of chord.
const Map<String, List<MovableShape>> ukuleleMovableShapes = {
  '': [
    (root: 9, frets: [2, 1, 0, 0], fingers: '3211'),
    (root: 0, frets: [0, 0, 0, 3], fingers: '1114'),
    (root: 7, frets: [0, 2, 3, 2], fingers: '1243'),
    (root: 5, frets: [2, 0, 1, 0], fingers: '3121'),
    (root: 2, frets: [2, 2, 2, 0], fingers: '2341'),
  ],
  'm': [
    (root: 9, frets: [2, 0, 0, 0], fingers: '3111'),
    (root: 2, frets: [2, 2, 1, 0], fingers: '3421'),
    (root: 7, frets: [0, 2, 3, 1], fingers: '1342'),
  ],
  '7': [
    (root: 0, frets: [0, 0, 0, 1], fingers: '1112'),
    (root: 9, frets: [0, 1, 0, 0], fingers: '1211'),
    (root: 7, frets: [0, 2, 1, 2], fingers: '1324'),
    (root: 4, frets: [1, 2, 0, 2], fingers: '2314'),
  ],
  'M7': [
    (root: 0, frets: [0, 0, 0, 2], fingers: '1113'),
    (root: 9, frets: [1, 1, 0, 0], fingers: '2311'),
    (root: 7, frets: [0, 2, 2, 2], fingers: '1333'),
  ],
  'm7': [
    (root: 9, frets: [0, 0, 0, 0], fingers: '1111'),
    (root: 4, frets: [0, 2, 0, 2], fingers: '1314'),
    (root: 7, frets: [0, 2, 1, 1], fingers: '1322'),
  ],
  'dim': [
    (root: 10, frets: [3, 1, 0, 1], fingers: '4213'),
    (root: 7, frets: [0, 1, 3, 1], fingers: '1243'),
  ],
  'dim7': [
    (root: 7, frets: [0, 1, 0, 1], fingers: '1213'),
    (root: 1, frets: [0, 1, 0, 1], fingers: '1213'),
    (root: 4, frets: [0, 1, 0, 1], fingers: '1213'),
    (root: 10, frets: [0, 1, 0, 1], fingers: '1213'),
  ],
  'm7-5': [
    (root: 7, frets: [0, 1, 1, 1], fingers: '1234'),
    (root: 4, frets: [0, 2, 0, 1], fingers: '1312'),
    (root: 1, frets: [0, 1, 0, 2], fingers: '1213'),
    (root: 10, frets: [1, 1, 0, 1], fingers: '2314'),
  ],
  'aug': [
    (root: 0, frets: [1, 0, 0, 3], fingers: '2114'),
    (root: 4, frets: [1, 0, 0, 3], fingers: '2114'),
    (root: 8, frets: [1, 0, 0, 3], fingers: '2114'),
    (root: 7, frets: [0, 3, 3, 2], fingers: '1342'),
    (root: 11, frets: [0, 3, 3, 2], fingers: '1342'),
    (root: 3, frets: [0, 3, 3, 2], fingers: '1342'),
    (root: 9, frets: [2, 1, 1, 0], fingers: '4231'),
    (root: 1, frets: [2, 1, 1, 0], fingers: '4231'),
    (root: 5, frets: [2, 1, 1, 0], fingers: '4231'),
  ],
  'sus2': [
    (root: 0, frets: [0, 2, 3, 3], fingers: '1234'),
    (root: 7, frets: [0, 2, 3, 0], fingers: '1341'),
    (root: 2, frets: [2, 2, 0, 0], fingers: '3411'),
    (root: 5, frets: [0, 0, 1, 3], fingers: '1124'),
  ],
  'sus4': [
    (root: 7, frets: [0, 2, 3, 3], fingers: '1234'),
    (root: 2, frets: [0, 2, 3, 0], fingers: '1341'),
    (root: 9, frets: [2, 2, 0, 0], fingers: '3411'),
    (root: 0, frets: [0, 0, 1, 3], fingers: '1124'),
  ],
  '6': [
    (root: 0, frets: [0, 0, 0, 0], fingers: '1111'),
    (root: 7, frets: [0, 2, 0, 2], fingers: '1314'),
    (root: 10, frets: [0, 2, 1, 1], fingers: '1322'),
  ],
  'm6': [
    (root: 10, frets: [0, 1, 1, 1], fingers: '1234'),
    (root: 7, frets: [0, 2, 0, 1], fingers: '1312'),
    (root: 4, frets: [0, 1, 0, 2], fingers: '1213'),
    (root: 1, frets: [1, 1, 0, 1], fingers: '2314'),
  ],
  '7(9)': [
    (root: 0, frets: [3, 2, 0, 3], fingers: '3214'),
    (root: 8, frets: [1, 0, 2, 1], fingers: '2143'),
    (root: 5, frets: [0, 3, 1, 0], fingers: '1421'),
  ],
  'add9': [
    (root: 0, frets: [0, 2, 0, 3], fingers: '1314'),
    (root: 5, frets: [0, 0, 1, 0], fingers: '1121'),
    (root: 9, frets: [2, 1, 0, 2], fingers: '3214'),
  ],
  '5': [
    (root: 0, frets: [0, 0, 3, 3], fingers: '1134'),
    (root: 7, frets: [0, 2, 3, null], fingers: '1340'),
  ],
  '-5': [
    (root: 10, frets: [3, 2, 0, 1], fingers: '4312'),
  ],
};
