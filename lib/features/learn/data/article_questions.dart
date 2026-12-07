/// Hand-written practice questions, one list per article (chapter id).
/// Every answer comes from the article's own text, so Practise inside an
/// article asks about that article only. Wrong options are plausible but
/// wrong. Ids are `<chapter>.a<number>`.
class ArticleQuestion {
  final String chapter;
  final String question;
  final String right;
  final List<String> wrong;
  final String? why;
  const ArticleQuestion(this.chapter, this.question, this.right, this.wrong,
      [this.why]);

  Map<String, dynamic> toJson() => {
        'c': chapter,
        'q': question,
        'r': right,
        'w': wrong,
        if (why != null) 'y': why,
      };

  factory ArticleQuestion.fromJson(Map<String, dynamic> j) => ArticleQuestion(
      j['c'] as String,
      j['q'] as String,
      j['r'] as String,
      List<String>.from(j['w'] as List),
      j['y'] as String?);
}

/// The bundled questions; [loadLearnContent] swaps in a newer downloaded set.
List<ArticleQuestion> articleQuestions = const [
  // ── ch1 Basic introduction
  ArticleQuestion(
      'ch1',
      'Which state is the largest by area among the Seven Sisters?',
      'Arunachal Pradesh',
      ['Assam', 'Meghalaya', 'Manipur'],
      'Arunachal is the "Land of the Dawn-lit Mountains".'),
  ArticleQuestion(
      'ch1',
      'On which date did Arunachal Pradesh become a full state?',
      '20 February 1987',
      ['20 January 1972', '15 August 1975', '26 January 1950'],
      'It was the 24th state of India, under the 55th Amendment.'),
  ArticleQuestion('ch1', 'Arunachal Pradesh is which numbered state of India?',
      '24th', ['21st', '22nd', '25th']),
  ArticleQuestion(
      'ch1',
      'What is the population density of Arunachal Pradesh?',
      '17 persons per sq. km',
      [
        '51 persons per sq. km',
        '38 persons per sq. km',
        '104 persons per sq. km'
      ],
      'The lowest in India. Papum Pare, the densest district, has 51.'),
  ArticleQuestion('ch1', 'How many seats does the Legislative Assembly have?',
      '60', ['40', '50', '70']),
  ArticleQuestion(
      'ch1',
      'Which High Court has a permanent bench at Itanagar?',
      'Gauhati High Court',
      ['Calcutta High Court', 'Patna High Court', 'Meghalaya High Court']),
  ArticleQuestion(
      'ch1',
      'What is the area of Arunachal Pradesh?',
      '83,743 sq. km',
      ['78,438 sq. km', '83,473 sq. km', '90,320 sq. km'],
      'It is the 14th largest state.'),
  ArticleQuestion('ch1', 'What is the official language of Arunachal Pradesh?',
      'English', ['Hindi', 'Assamese', 'Nyishi']),
  ArticleQuestion(
      'ch1',
      'What was the overall literacy rate of Arunachal Pradesh in 2011?',
      '65.38%',
      ['72.55%', '57.70%', '79.95%'],
      'Male literacy was 72.55% and female 57.70%.'),
  ArticleQuestion(
      'ch1',
      'The Great Hornbill is Arunachal\'s state...',
      'bird',
      ['animal', 'fish', 'butterfly'],
      'The state animal is the Mithun and the state fish the Golden Mahseer.'),
  ArticleQuestion('ch1', 'Which is the state tree of Arunachal Pradesh?',
      'Hollong', ['Teak', 'Sal', 'Deodar']),

  // ── ch2 History
  ArticleQuestion(
      'ch2',
      'Which Act renamed the area the North-East Frontier Agency (NEFA) in 1954?',
      'North East Frontier Regulation (Administration) Act', [
    'North Eastern Areas (Reorganisation) Act',
    'Bengal Eastern Frontier Regulation',
    'Government of India Act'
  ]),
  ArticleQuestion(
      'ch2',
      'Which name did the Agency Council choose in August 1970?',
      'Arunachal Pradesh',
      ['Udayachal', 'Brahma Mandal', 'Prabhu Parvat'],
      'It was chosen over Udayachal and Brahma Mandal at Shillong.'),
  ArticleQuestion(
      'ch2',
      'Who was the first Chief Commissioner when Arunachal became a Union Territory in 1972?',
      'K.A.A. Raja',
      ['B.K. Nehru', 'N.K. Rustomji', 'V.V. Giri']),
  ArticleQuestion(
      'ch2',
      'Who inaugurated the shift of the capital to Itanagar in 1974?',
      'President V.V. Giri',
      ['Rajendra Prasad', 'Fakhruddin Ali Ahmed', 'B.K. Nehru']),
  ArticleQuestion('ch2', 'Where was the capital before it moved to Itanagar?',
      'Shillong', ['Guwahati', 'Dispur', 'Tezpur']),
  ArticleQuestion(
      'ch2',
      'Who was sworn in as the first Chief Minister on 15 August 1975?',
      'Prem Khandu Thungon',
      ['Tomo Riba', 'Gegong Apang', 'Pema Khandu']),
  ArticleQuestion('ch2', 'When was the first general election to the Assembly?',
      'February 1978', ['August 1975', 'January 1972', 'February 1987']),
  ArticleQuestion(
      'ch2',
      'Who is credited with hoisting the national flag at Dipa on 15 August 1947?',
      'Moje (Moji) Riba',
      ['Tomo Riba', 'Chow Khamoon Gohain', 'K.A.A. Raja'],
      'He was also the first President of the Congress in NEFA.'),
  ArticleQuestion(
      'ch2',
      'In legend, Lord Krishna married which princess of Bhismaka\'s kingdom?',
      'Rukmini',
      ['Radha', 'Satyabhama', 'Draupadi']),
  ArticleQuestion(
      'ch2',
      'At which place did sage Parashuram atone for his sin?',
      'Parshuram Kund',
      ['Tawang', 'Malinithan', 'Ita Fort']),
  ArticleQuestion(
      'ch2',
      'Who advised the North-East Frontier Tracts before 1954?',
      'N.K. Rustomji',
      ['K.A.A. Raja', 'B.K. Nehru', 'V.V. Giri']),
  ArticleQuestion(
      'ch2',
      'Which Assam Governor inaugurated the first sitting of the Agency Council in 1969?',
      'B.K. Nehru',
      ['V.V. Giri', 'K.A.A. Raja', 'N.K. Rustomji']),
  ArticleQuestion(
      'ch2',
      'How many members did the Agency Council have in 1969?',
      '20',
      ['15', '30', '60']),

  // ── ch3 Districts
  ArticleQuestion('ch3', 'Which district is the easternmost in Arunachal?',
      'Anjaw', ['Changlang', 'Lohit', 'Namsai'], 'Its headquarters is Hawai.'),
  ArticleQuestion('ch3', 'Which district is the westernmost in Arunachal?',
      'Tawang', ['West Kameng', 'East Kameng', 'Kurung Kumey']),
  ArticleQuestion(
      'ch3',
      'Which is the youngest district, created on 7 March 2024?',
      'Bichom',
      ['Keyi Panyor', 'Pakke Kessang', 'Shi-Yomi'],
      'It is the 28th district, with its headquarters at Napangphung.'),
  ArticleQuestion(
      'ch3',
      'Which district became the 27th on 1 March 2024?',
      'Keyi Panyor',
      ['Bichom', 'Lepa Rada', 'Kamle'],
      'Its headquarters is Yachuli.'),
  ArticleQuestion('ch3', 'Which district is the largest by area?',
      'Dibang Valley', ['Lohit', 'Papum Pare', 'West Siang']),
  ArticleQuestion('ch3', 'Which district has the most people?', 'Papum Pare',
      ['Lohit', 'East Siang', 'Changlang'], 'It has 176,573 people.'),
  ArticleQuestion(
      'ch3',
      'Which district has the fewest people (8,004)?',
      'Dibang Valley',
      ['Anjaw', 'Kra Daadi', 'Upper Subansiri'],
      'It also has the lowest density: 1 person per sq. km.'),
  ArticleQuestion('ch3', 'How many districts does Arunachal Pradesh have?',
      '28', ['25', '26', '30']),
  ArticleQuestion('ch3', 'Keyi Panyor was carved out of which district?',
      'Lower Subansiri', ['West Kameng', 'East Siang', 'Papum Pare']),
  ArticleQuestion('ch3', 'Bichom was carved out of which two districts?',
      'West Kameng and East Kameng', [
    'Lower Subansiri and Papum Pare',
    'East Siang and Upper Siang',
    'Tawang and West Kameng'
  ]),

  // ── ch4 Governors and Chief Ministers
  ArticleQuestion(
      'ch4',
      'Who was the first Chief Minister of Arunachal Pradesh?',
      'Prem Khandu Thungon',
      ['Tomo Riba', 'Gegong Apang', 'Dorjee Khandu']),
  ArticleQuestion('ch4', 'Who was the second Chief Minister, in 1979?',
      'Tomo Riba', ['Prem Khandu Thungon', 'Mukut Mithi', 'Nabam Tuki']),
  ArticleQuestion(
      'ch4',
      'Which Chief Minister served the longest (over 22 years)?',
      'Gegong Apang',
      ['Mukut Mithi', 'Dorjee Khandu', 'Pema Khandu']),
  ArticleQuestion('ch4', 'Who was the first Governor after statehood in 1987?',
      'Bhishma Narain Singh', ['R.D. Pradhan', 'J.J. Singh', 'B.D. Mishra']),
  ArticleQuestion(
      'ch4',
      'Which Governor served the longest, from 2008 to 2013?',
      'Gen. J.J. Singh',
      ['B.D. Mishra', 'K.T. Parnaik', 'R.D. Pradhan']),
  ArticleQuestion(
      'ch4',
      'Who was the first Chief Commissioner and later the first Lieutenant Governor?',
      'K.A.A. Raja',
      ['B.K. Nehru', 'Bhishma Narain Singh', 'R.D. Pradhan']),
  ArticleQuestion('ch4', 'Who followed Nabam Tuki as Chief Minister in 2016?',
      'Pema Khandu', ['Dorjee Khandu', 'Mukut Mithi', 'Gegong Apang']),
  ArticleQuestion('ch4', 'Who was Chief Minister from 1999 to 2003?',
      'Mukut Mithi', ['Gegong Apang', 'Dorjee Khandu', 'Nabam Tuki']),
  ArticleQuestion('ch4', 'Who took office as Governor on 16 February 2023?',
      'Lt. Gen. K.T. Parnaik', ['B.D. Mishra', 'J.J. Singh', 'R.D. Pradhan']),

  // ── ch5 Legislature
  ArticleQuestion('ch5', 'How many Lok Sabha seats does Arunachal have?', '2',
      ['1', '3', '4']),
  ArticleQuestion('ch5', 'How many Rajya Sabha seats does Arunachal have?', '1',
      ['2', '3', '4']),
  ArticleQuestion(
      'ch5',
      'Who was the first MP from Arunachal, nominated in 1952?',
      'Chow Khamoon Gohain Namshum',
      ['Tapir Gao', 'Kiren Rijiju', 'Nokmey Namati']),
  ArticleQuestion('ch5', 'Who is the Lok Sabha member for Arunachal East?',
      'Tapir Gao', ['Kiren Rijiju', 'Tai Tagak', 'Nabam Rebia']),
  ArticleQuestion('ch5', 'Who is the Lok Sabha member for Arunachal West?',
      'Kiren Rijiju', ['Tapir Gao', 'Tai Tagak', 'Nabam Rebia']),
  ArticleQuestion(
      'ch5',
      'Who was the first Speaker of the State Assembly (1985-90)?',
      'T.L. Rajkumar',
      ['Nokmey Namati', 'Tesam Pongte', 'Kardo Nyigyor']),
  ArticleQuestion(
      'ch5',
      'Who was the first Speaker of the Provisional Assembly (1975-78)?',
      'Nokmey Namati',
      ['T.L. Rajkumar', 'Tesam Pongte', 'Kardo Nyigyor']),
  ArticleQuestion(
      'ch5',
      'Who was elected unopposed to the Rajya Sabha in June 2026?',
      'Tai Tagak',
      ['Nabam Rebia', 'Tapir Gao', 'Kiren Rijiju'],
      'The previous member was Nabam Rebia.'),

  // ── ch6 Geography
  ArticleQuestion(
      'ch6',
      'Which is the highest peak in Arunachal Pradesh?',
      'Kangto (7,090 m)',
      ['Gorichen (6,488 m)', 'Kanchenjunga', 'Mount Everest'],
      'Gorichen is the highest peak of the Tawang sector.'),
  ArticleQuestion(
      'ch6',
      'The Bhupen Hazarika Setu (9.15 km) spans which river?',
      'Lohit',
      ['Siang', 'Subansiri', 'Kameng'],
      'It is also called the Dhola-Sadiya Bridge.'),
  ArticleQuestion(
      'ch6',
      'Which is the largest tributary of the Brahmaputra here?',
      'Subansiri',
      ['Dibang', 'Lohit', 'Kameng']),
  ArticleQuestion('ch6', 'What is the Brahmaputra called in Arunachal Pradesh?',
      'Siang', ['Lohit', 'Dibang', 'Tirap']),
  ArticleQuestion('ch6', 'The Dibang river rises near which pass?', 'Keya Pass',
      ['Bum La', 'Sela', 'Yonggyap']),
  ArticleQuestion(
      'ch6',
      'Which is India\'s largest hydro project?',
      'Subansiri Lower (2,000 MW)',
      ['Dibang (2,880 MW)', 'Ranganadi', 'Kameng'],
      'The Dibang project is planned as India\'s tallest dam.'),
  ArticleQuestion('ch6', 'Which country has the longest border with Arunachal?',
      'China (1,030 km)', ['Myanmar (440 km)', 'Bhutan (160 km)', 'Nepal']),
  ArticleQuestion(
      'ch6',
      'Where did the 14th Dalai Lama enter India on 31 March 1959?',
      'Khenzimane, Zemithang',
      ['Bum La', 'Sela Pass', 'Yonggyap Pass']),
  ArticleQuestion('ch6', 'Nuranang Falls is also known as...', 'Jang Falls',
      ['Hornbill Falls', 'Ganga Falls', 'Bishop Falls'], 'It is in Tawang.'),
  ArticleQuestion(
      'ch6',
      'Which of these is a railway station in Arunachal Pradesh?',
      'Naharlagun',
      ['Dibrugarh', 'Tinsukia', 'North Lakhimpur']),
  ArticleQuestion('ch6', 'Ganga Lake (Gyakar Sinyi) is near which city?',
      'Itanagar', ['Tawang', 'Ziro', 'Pasighat']),
  ArticleQuestion(
      'ch6',
      'Which pass is a Border Personnel Meeting point with China?',
      'Bum La',
      ['Sela', 'Yonggyap', 'Keya']),

  // ── ch7 Parks and wildlife
  ArticleQuestion('ch7', 'How many national parks does Arunachal have?', '2',
      ['1', '3', '4'], 'Mouling (1986) and Namdapha (1983).'),
  ArticleQuestion(
      'ch7',
      'Which park is the only one in the world with four big cats?',
      'Namdapha',
      ['Mouling', 'Pakke', 'Kamlang'],
      'Tiger, leopard, snow leopard and clouded leopard.'),
  ArticleQuestion('ch7', 'Which is the largest wildlife sanctuary?',
      'Dibang Wildlife Sanctuary', ['Kane', 'Eaglenest', 'Mehao']),
  ArticleQuestion(
      'ch7',
      'Which is the smallest wildlife sanctuary (West Siang, 2007)?',
      'Kane Wildlife Sanctuary',
      ['Dibang', 'Eaglenest', 'Mehao']),
  ArticleQuestion('ch7', 'How many tiger reserves does Arunachal have?', '3',
      ['1', '2', '5'], 'Namdapha, Pakke and Kamlang.'),
  ArticleQuestion(
      'ch7',
      'Which is Arunachal\'s biosphere reserve?',
      'Dihang-Dibang',
      ['Manas', 'Nokrek', 'Kaziranga'],
      'It covers 5,111.5 sq. km and was set up in 1998.'),
  ArticleQuestion('ch7', 'Asia\'s 3rd largest orchidarium is at which place?',
      'Tipi, West Kameng', ['Ziro', 'Itanagar', 'Tawang']),
  ArticleQuestion('ch7', 'Namdapha National Park is in which district?',
      'Changlang', ['Lohit', 'Tirap', 'West Siang']),
  ArticleQuestion(
      'ch7',
      'How many orchid species does Arunachal have, earning it the title Orchid Capital of India?',
      'Over 500',
      ['About 100', 'About 200', 'About 300']),

  // ── ch8 GI tags
  ArticleQuestion(
      'ch8',
      'Which was Arunachal\'s first GI tag?',
      'Arunachal Wakro Orange',
      ['Idu Mishmi Textiles', 'Yak Churpi', 'Adi Apong'],
      'It was an agricultural GI, in 2014-15.'),
  ArticleQuestion(
      'ch8',
      'Which was the first textile GI tag?',
      'Idu Mishmi Textiles',
      ['Apatani Textile', 'Monpa Textile', 'Tangsa Textile'],
      'It came in 2019-20.'),
  ArticleQuestion('ch8', 'How many GI tags has Arunachal Pradesh secured?',
      '20', ['15', '18', '25']),
  ArticleQuestion(
      'ch8',
      'Yak Churpi is a fermented cheese made from the milk of...',
      'yak',
      ['cow', 'mithun', 'goat']),
  ArticleQuestion('ch8', 'Marua Apo is a drink fermented from...',
      'finger millet', ['rice', 'maize', 'barley']),
  ArticleQuestion('ch8', 'Adi Kekir is a GI-tagged...', 'ginger',
      ['rice', 'tea', 'orange']),
  ArticleQuestion('ch8', 'Singpho Phalap is a GI-tagged...', 'tea',
      ['rice', 'ginger', 'millet']),

  // ── ch9 Festivals (the festival-by-tribe-by-date questions are built from
  // festival_data.dart)
  ArticleQuestion(
      'ch9',
      'Which Nyishi festival has no animal sacrifice or ritual chanting?',
      'Longte Yullo',
      ['Boori Boot', 'Nyokum-Yullo', 'Solung'],
      'It is the oldest Nyishi festival, held in April.'),
  ArticleQuestion('ch9', 'Which festival is the Buddhist water festival?',
      'Sangken', ['Losar', 'Mopin', 'Reh']),
  ArticleQuestion('ch9', 'Which dance is performed at Dree?', 'Daminda',
      ['Popir', 'Aji Lhamu', 'Ponung']),
  ArticleQuestion(
      'ch9',
      'What do people smear on their faces at Mopin?',
      'Rice powder (Ette)',
      ['Turmeric', 'Charcoal', 'Mud'],
      'The Galo also perform the Popir dance.'),
  ArticleQuestion('ch9', 'Reh honours which divine mother?', 'Nanyi Inyitaya',
      ['Donyi', 'Nyokum', 'Si']),
  ArticleQuestion('ch9', 'In Si-Donyi, Si and Donyi stand for...',
      'Earth and Sun', ['Sun and Moon', 'Earth and Sky', 'Fire and Water']),
  ArticleQuestion('ch9', 'In Nyokum-Yullo, "Nyok" means...', 'Earth',
      ['Togetherness', 'Harvest', 'Spring'], '"Kum" means togetherness.'),
  ArticleQuestion('ch9', 'How many major tribes live in Arunachal Pradesh?',
      '26', ['20', '30', '100'], 'There are also over 100 sub-tribes.'),
  ArticleQuestion('ch9', 'Losar is the New Year of which Buddhist people?',
      'Monpa', ['Nyishi', 'Adi', 'Apatani']),

  // ── ch10 Census
  ArticleQuestion(
      'ch10',
      'Which district has the highest literacy rate?',
      'Papum Pare (79.95%)',
      ['Lower Subansiri (74.35%)', 'East Siang (72.54%)', 'Tawang'],
      'Lower Subansiri and East Siang come next.'),
  ArticleQuestion(
      'ch10',
      'Which district had the highest population growth, 2001-2011?',
      'Kurung Kumey (116.56%)',
      ['Papum Pare', 'Lohit', 'Changlang']),
  ArticleQuestion(
      'ch10',
      'What was the overall sex ratio in 2011?',
      '938 females per 1000 males',
      [
        '972 females per 1000 males',
        '1000 females per 1000 males',
        '902 females per 1000 males'
      ],
      'The child sex ratio was 972.'),
  ArticleQuestion(
      'ch10',
      'Which religion had the largest share in the 2011 Census?',
      'Christian (30.26%)',
      ['Hindu (29.04%)', 'Donyi-Polo (26.20%)', 'Buddhist (11.77%)']),
  ArticleQuestion(
      'ch10',
      'What was the decadal growth of population, 2001-2011?',
      '26.03%',
      ['16.03%', '36.03%', '12.50%']),
  ArticleQuestion('ch10', 'What was the total population in 2011?', '13,83,727',
      ['7,13,912', '6,69,815', '17,65,730']),

  // ── ch11 Firsts, books and authors
  ArticleQuestion('ch11', 'Who was the first woman IAS officer from Arunachal?',
      'Indra Mallo Tana', ['Tine Mena', 'Anshu Jamsenpa', 'Kabak Yano']),
  ArticleQuestion('ch11', 'Who was the first male IAS officer from Arunachal?',
      'Jomin Tayeng', ['Tapi Mra', 'Tony Koyu', 'Joram Begi']),
  ArticleQuestion(
      'ch11',
      'Who was the first Arunachali to summit Mount Everest?',
      'Tapi Mra',
      ['Jomin Tayeng', 'Tony Koyu', 'Joram Begi']),
  ArticleQuestion(
      'ch11',
      'Who was the first woman from Northeast India to scale Everest (9 May 2011)?',
      'Tine Mena',
      ['Anshu Jamsenpa', 'Kabak Yano', 'Indra Mallo Tana']),
  ArticleQuestion(
      'ch11',
      'Who made the fastest double Everest ascent by a woman, within 5 days?',
      'Anshu Jamsenpa',
      ['Tine Mena', 'Kabak Yano', 'Indra Mallo Tana']),
  ArticleQuestion(
      'ch11',
      'Who was the first Nyishi woman to scale Everest?',
      'Kabak Yano',
      ['Tine Mena', 'Anshu Jamsenpa', 'Indra Mallo Tana'],
      'She climbed in May 2024.'),
  ArticleQuestion(
      'ch11',
      'Who directed "Crossing Bridges", the first film in the Sherdukpen language?',
      'Sange Dorjee Thongdok',
      ['Tony Koyu', 'Mamang Dai', 'Yeshe Dorjee Thongchi'],
      'It won the Rajat Kamal at the 61st National Film Awards (2013).'),
  ArticleQuestion(
      'ch11',
      'Which is the first daily newspaper of Arunachal?',
      'Echo of Arunachal',
      ['Arunachal Courier', 'Dawn Herald', 'Eastern Sentinel']),
  ArticleQuestion(
      'ch11',
      'Who was the first Arunachali to win the Sahitya Akademi Award (2005)?',
      'Yeshe Dorjee Thongchi',
      ['Mamang Dai', 'Tony Koyu', 'Bani Danggen']),
  ArticleQuestion(
      'ch11',
      'Tawang Monastery is the second largest in the world after...',
      'Potala Palace',
      ['Jokhang', 'Tashilhunpo', 'Rumtek'],
      'It is the largest in India and about 400 years old.'),
  ArticleQuestion(
      'ch11', 'Which book did Mamang Dai write?', 'The Black Hills', [
    'The Kebang',
    'Ale Leki Lok Demay',
    'Educational Development in Arunachal Pradesh'
  ]),

  // ── ch12 Cell biology
  ArticleQuestion('ch12', 'Who discovered the cell in 1665?', 'Robert Hooke',
      ['Robert Brown', 'Rudolf Virchow', 'Schleiden']),
  ArticleQuestion('ch12', 'Who discovered the nucleus in 1831?', 'Robert Brown',
      ['Robert Hooke', 'George Palade', 'Christian de Duve']),
  ArticleQuestion('ch12', '"Omnis cellula e cellula" is attributed to...',
      'Rudolf Virchow', ['Schleiden', 'Schwann', 'Robert Hooke']),
  ArticleQuestion(
      'ch12',
      'Which organelle is called the "suicide bag" of the cell?',
      'Lysosome',
      ['Mitochondria', 'Ribosome', 'Golgi apparatus'],
      'Christian de Duve discovered it in 1955.'),
  ArticleQuestion('ch12', 'Who discovered the ribosome, the "protein factory"?',
      'George Palade', ['Christian de Duve', 'Robert Brown', 'Robert Hooke']),
  ArticleQuestion(
      'ch12',
      'Which sugar and base does RNA have in place of DNA\'s deoxyribose and thymine?',
      'Ribose and uracil',
      ['Deoxyribose and uracil', 'Ribose and thymine', 'Ribose and adenine']),
  ArticleQuestion('ch12', 'Which organelle has its own circular DNA?',
      'Mitochondria', ['Ribosome', 'Lysosome', 'Golgi apparatus']),

  // ── ch13 Physiology
  ArticleQuestion('ch13', 'Where does pepsin digest proteins?', 'Stomach',
      ['Mouth', 'Small intestine', 'Liver'], 'The stomach pH is about 1.5.'),
  ArticleQuestion('ch13', 'What is normal blood pressure?', '120/80 mm Hg',
      ['140/90 mm Hg', '100/60 mm Hg', '90/60 mm Hg']),
  ArticleQuestion('ch13', 'How long do red blood cells live?', '120 days',
      ['30 days', '60 days', '365 days']),
  ArticleQuestion('ch13', 'Which gland is the "Master Gland"?', 'Pituitary',
      ['Thyroid', 'Pancreas', 'Adrenal']),
  ArticleQuestion('ch13', 'Iodine deficiency causes...', 'Goitre',
      ['Scurvy', 'Anemia', 'Rickets']),
  ArticleQuestion('ch13', 'Which hormone needs iodine?', 'Thyroxine',
      ['Insulin', 'Glucagon', 'Growth hormone']),
  ArticleQuestion('ch13', 'Where is bile stored?', 'Gallbladder',
      ['Liver', 'Stomach', 'Pancreas'], 'It is made in the liver.'),
  ArticleQuestion('ch13', 'What do platelets do?', 'Help blood clot',
      ['Carry oxygen', 'Fight infection', 'Digest food']),

  // ── ch14 Physics and chemistry
  ArticleQuestion('ch14', 'What is Newton\'s second law?', 'F = ma',
      ['Inertia', 'Action and reaction', 'F = G(m1 m2)/r²']),
  ArticleQuestion('ch14', 'What is the pH of human blood?', 'About 7.4',
      ['About 7.0', 'About 6.5', 'About 8.5']),
  ArticleQuestion('ch14', 'What is the speed of light in vacuum?',
      '3 × 10⁸ m/s', ['3 × 10⁶ m/s', '3 × 10¹⁰ m/s', '3 × 10⁵ m/s']),
  ArticleQuestion('ch14', 'Which of these is NOT a greenhouse gas?', 'Oxygen',
      ['Carbon dioxide', 'Methane', 'Nitrous oxide']),
  ArticleQuestion('ch14', 'In which medium does sound travel fastest?',
      'Solids', ['Liquids', 'Gases', 'Vacuum']),
  ArticleQuestion(
      'ch14',
      'Which chemical is bleaching powder?',
      'Calcium hypochlorite',
      ['Sodium carbonate', 'Calcium sulfate', 'Sodium hydrogen carbonate']),

  // ── pol1 Making of the Constitution
  ArticleQuestion(
      'pol1',
      'Who chaired the Drafting Committee?',
      'B.R. Ambedkar',
      ['Rajendra Prasad', 'Jawaharlal Nehru', 'Vallabhbhai Patel']),
  ArticleQuestion(
      'pol1',
      'Who was the permanent Chairman of the Constituent Assembly?',
      'Rajendra Prasad',
      ['B.R. Ambedkar', 'Jawaharlal Nehru', 'Vallabhbhai Patel']),
  ArticleQuestion(
      'pol1',
      'When did the Constitution come into force?',
      '26 January 1950',
      ['26 November 1949', '15 August 1947', '9 December 1946']),
  ArticleQuestion(
      'pol1',
      'How many Articles did the original Constitution have?',
      '395',
      ['448', '370', '22']),
  ArticleQuestion(
      'pol1',
      'How many Schedules does the Constitution have today?',
      '12',
      ['8', '10', '9'],
      'It began with 8.'),
  ArticleQuestion(
      'pol1',
      'Which Amendment changed the Preamble?',
      '42nd (1976)',
      ['44th (1978)', '52nd (1985)', '73rd (1992)'],
      'It added "Socialist", "Secular" and "Integrity".'),
  ArticleQuestion(
      'pol1',
      'Which of these states is NOT under the Sixth Schedule?',
      'Arunachal Pradesh',
      ['Assam', 'Meghalaya', 'Tripura']),
  ArticleQuestion('pol1', 'On what date is Constitution Day observed?',
      '26 November', ['26 January', '15 August', '9 December']),

  // ── pol2 Key Articles
  ArticleQuestion(
      'pol2',
      'Which Articles make up Fundamental Rights (Part III)?',
      '12 to 35',
      ['36 to 51', '51A only', '1 to 11']),
  ArticleQuestion(
      'pol2',
      'Which Article did Ambedkar call the "heart and soul" of the Constitution?',
      'Article 32',
      ['Article 14', 'Article 21', 'Article 19']),
  ArticleQuestion('pol2', 'What is the maximum strength of the Rajya Sabha?',
      '250', ['245', '238', '552'], '238 elected and 12 nominated.'),
  ArticleQuestion('pol2', 'Who is the ex-officio Chairman of the Rajya Sabha?',
      'Vice-President', ['President', 'Prime Minister', 'Speaker']),
  ArticleQuestion(
      'pol2',
      'Article 21A gives the Right to Education for which ages?',
      '6 to 14',
      ['3 to 6', '5 to 18', '14 to 18']),
  ArticleQuestion('pol2', 'Which committee advised adding Fundamental Duties?',
      'Swaran Singh Committee', [
    'Sarkaria Commission',
    'Balwant Rai Mehta Committee',
    'Ashok Mehta Committee'
  ]),
  ArticleQuestion('pol2', 'How many Fundamental Duties are there?', '11',
      ['8', '10', '12'], 'The 11th was added by the 86th Amendment (2002).'),

  // ── pol3 Landmark Amendments
  ArticleQuestion('pol3', 'Which Amendment is called the "Mini Constitution"?',
      '42nd (1976)', ['44th (1978)', '52nd (1985)', '61st (1988)']),
  ArticleQuestion(
      'pol3',
      'Under which Article is the Right to Property now a legal right?',
      'Article 300A',
      ['Article 19', 'Article 21', 'Article 32']),
  ArticleQuestion(
      'pol3',
      'The "Nari Shakti Vandan Adhiniyam" is which Amendment?',
      '106th (2023)',
      ['101st (2016)', '103rd (2019)', '86th (2002)']),
  ArticleQuestion(
      'pol3',
      'The 73rd and 74th Amendments gave constitutional status to...',
      'Panchayats and Municipalities',
      ['Political parties', 'High Courts', 'Cooperative societies']),

  // ── his1 Freedom struggle
  ArticleQuestion('his1', 'Where did the Revolt of 1857 begin?', 'Meerut',
      ['Delhi', 'Kanpur', 'Lucknow']),
  ArticleQuestion('his1', 'Who founded the Indian National Congress in 1885?',
      'A.O. Hume', ['W.C. Bonnerjee', 'Dadabhai Naoroji', 'Lord Curzon']),
  ArticleQuestion('his1', 'Who presided over the first Congress session?',
      'W.C. Bonnerjee', ['A.O. Hume', 'Dadabhai Naoroji', 'Jawaharlal Nehru']),
  ArticleQuestion('his1', 'Which Viceroy partitioned Bengal in 1905?',
      'Lord Curzon', ['Lord Minto', 'Lord Ripon', 'Lord Dalhousie']),
  ArticleQuestion(
      'his1',
      'Who presided over the Lahore session of 1929, which declared Purna Swaraj?',
      'Jawaharlal Nehru',
      ['Mahatma Gandhi', 'Subhas Chandra Bose', 'Motilal Nehru']),
  ArticleQuestion(
      'his1',
      'Where was the Quit India Movement launched?',
      'Gowalia Tank, Bombay',
      ['Sabarmati', 'Dandi', 'Chauri Chaura'],
      'On 8 August 1942, with the call "Do or Die".'),
  ArticleQuestion(
      'his1',
      'Where did Subhas Chandra Bose proclaim the Provisional Government of Azad Hind?',
      'Singapore',
      ['Rangoon', 'Berlin', 'Tokyo']),

  // ── his2 Northeast frontier
  ArticleQuestion(
      'his2',
      'Which treaty ended the First Anglo-Burmese War and brought Assam under the British?',
      'Treaty of Yandabo (1826)',
      ['Treaty of Sugauli', 'Treaty of Amritsar', 'Treaty of Allahabad']),
  ArticleQuestion(
      'his2',
      'The Inner Line Permit system comes from which Regulation?',
      'Bengal Eastern Frontier Regulation, 1873', [
    'North East Frontier Regulation, 1954',
    'North Eastern Areas Act, 1971',
    'Simla Convention, 1914'
  ]),
  ArticleQuestion(
      'his2',
      'The Anglo-Abor Expedition followed the killing of which British officer?',
      'Noel Williamson',
      ['Henry McMahon', 'N.K. Rustomji', 'J.P. Mills']),
  ArticleQuestion('his2', 'The McMahon Line was drawn at which convention?',
      'Simla Convention (1913-14)', [
    'Yandabo Convention (1826)',
    'Delhi Durbar (1911)',
    'Lahore Convention (1929)'
  ]),
  ArticleQuestion(
      'his2',
      'Which of these was a major battle site of the 1962 Sino-Indian War?',
      'Walong',
      ['Kargil', 'Haldighati', 'Plassey']),
  ArticleQuestion('his2', 'When was the Sino-Indian War fought?',
      '20 October to 21 November 1962', [
    '1 March to 1 April 1962',
    '20 October to 21 November 1965',
    '15 August to 15 September 1962'
  ]),

  // ── geo1 Geography of India
  ArticleQuestion(
      'geo1',
      'Which meridian is the basis of Indian Standard Time?',
      '82°30′E',
      ['77°E', '90°E', '68°E'],
      'It passes near Mirzapur; IST is UTC+5:30.'),
  ArticleQuestion(
      'geo1',
      'How many states does the Tropic of Cancer pass through?',
      '8',
      ['6', '10', '12']),
  ArticleQuestion('geo1', 'What is the Brahmaputra called in Tibet?',
      'Yarlung Tsangpo', ['Siang', 'Jamuna', 'Dihang']),
  ArticleQuestion(
      'geo1',
      'Which two rivers join the Siang near Sadiya?',
      'Dibang and Lohit',
      ['Subansiri and Kameng', 'Tirap and Dihing', 'Teesta and Manas']),
  ArticleQuestion(
      'geo1',
      'The Siliguri Corridor is also called...',
      'Chicken\'s Neck',
      ['Tiger\'s Gate', 'Dragon\'s Tail', 'Eagle\'s Beak'],
      'It is about 20-22 km wide.'),
  ArticleQuestion('geo1', 'Which is India\'s largest river island?', 'Majuli',
      ['Loktak', 'Sagar', 'Diu']),
  ArticleQuestion('geo1', 'Which place is among the wettest on Earth?',
      'Mawsynram', ['Majuli', 'Kohima', 'Shillong'], 'It is in Meghalaya.'),

  // ── eco1 Economy
  ArticleQuestion('eco1', 'When was the Reserve Bank of India set up?',
      '1 April 1935', ['1 April 1949', '15 August 1947', '1 July 1969']),
  ArticleQuestion('eco1', 'Which body replaced the Planning Commission?',
      'NITI Aayog', ['Finance Commission', 'GST Council', 'NPCI']),
  ArticleQuestion('eco1', 'Under which Article is the GST Council set up?',
      'Article 279A', ['Article 280', 'Article 112', 'Article 324']),
  ArticleQuestion(
      'eco1',
      'The Second Five-Year Plan was based on whose model?',
      'Mahalanobis',
      ['Harrod-Domar', 'Gandhian', 'Hilton Young'],
      'It stressed heavy industry.'),
  ArticleQuestion('eco1', 'How many banks were nationalised in 1969?', '14',
      ['6', '20', '27']),
  ArticleQuestion('eco1', 'Which body launched UPI in 2016?', 'NPCI',
      ['RBI', 'SEBI', 'NABARD']),
  ArticleQuestion('eco1', 'Which was the last Five-Year Plan?',
      'The Twelfth (2012-17)', ['The Tenth', 'The Eleventh', 'The Thirteenth']),

  // ── env1 Environment
  ArticleQuestion(
      'env1',
      'How many biodiversity hotspots does India have?',
      '4',
      ['2', '3', '6'],
      'Arunachal is in the Himalaya and Indo-Burma hotspots.'),
  ArticleQuestion(
      'env1',
      'Which was the first tiger reserve under Project Tiger?',
      'Jim Corbett',
      ['Kaziranga', 'Namdapha', 'Ranthambore']),
  ArticleQuestion(
      'env1',
      'The Environment (Protection) Act, 1986 followed which disaster?',
      'Bhopal gas tragedy',
      ['Chernobyl', 'Uttarakhand floods', 'Tehri dam failure']),
  ArticleQuestion('env1', 'When was the National Green Tribunal set up?',
      '2010', ['2002', '1986', '2015']),
  ArticleQuestion('env1', 'In which layer does the ozone layer lie?',
      'Stratosphere', ['Troposphere', 'Mesosphere', 'Thermosphere']),
  ArticleQuestion('env1', 'Which treaty phases out ozone-depleting substances?',
      'Montreal Protocol (1987)', [
    'Kyoto Protocol (1997)',
    'Paris Agreement (2015)',
    'Ramsar Convention (1971)'
  ]),
];
