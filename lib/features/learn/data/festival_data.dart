/// The festivals of article ch9, one entry each, so the Learn feed can ask
/// three kinds of question: which tribe celebrates it, which festival a
/// tribe celebrates, and when it is celebrated.
class Festival {
  final String name;

  /// Who celebrates it, as shown in an answer ("Khamti and Singpho").
  final String tribe;

  /// When it falls, as the article says it. Null when it follows a calendar
  /// that is not a fixed date (Losar).
  final String? when;

  /// True when [when] is a single day or a short span, so no other festival
  /// shares it and "which festival falls on this date?" has one answer.
  final bool exactDate;
  const Festival(this.name, this.tribe, this.when, {this.exactDate = false});

  Map<String, dynamic> toJson() =>
      {'n': name, 't': tribe, 'w': when, 'e': exactDate};

  factory Festival.fromJson(Map<String, dynamic> j) =>
      Festival(j['n'] as String, j['t'] as String, j['w'] as String?,
          exactDate: j['e'] as bool? ?? false);
}

List<Festival> festivals = const [
  Festival('Solung', 'Adi', '1st week of September', exactDate: false),
  Festival('Mopin', 'Galo', 'April'),
  Festival('Losar', 'Monpa', null),
  Festival('Boori Boot', 'Nyishi', 'February'),
  Festival('Dree', 'Apatani', '5th July', exactDate: true),
  Festival('Nyethrii-Dow', 'Hrusso (Aka)', 'November'),
  Festival('Chalo-Loku', 'Nocte', 'October-November'),
  Festival('Longte Yullo', 'Nyishi', 'April'),
  Festival('Oriah', 'Wancho', 'March-April'),
  Festival('Reh', 'Idu Mishmi', '1st February', exactDate: true),
  Festival('Sangken', 'Khamti and Singpho', '14-16 April', exactDate: true),
  Festival('Si-Donyi', 'Tagin', 'January'),
  Festival('Nyokum-Yullo', 'Nyishi', '26th February', exactDate: true),
  Festival('Tamladu', 'Digaru (Taraon) Mishmi', '15th February',
      exactDate: true),
];
