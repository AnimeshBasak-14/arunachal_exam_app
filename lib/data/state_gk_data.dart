class StateGkChapter {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final List<String> highlights;
  final List<Map<String, String>> keyFacts;

  const StateGkChapter({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.highlights,
    required this.keyFacts,
  });
}

class StateGkData {
  static const List<StateGkChapter> chapters = [
    StateGkChapter(
      id: 'ch1',
      title: '1. Basic Introduction & State Symbols',
      subtitle: 'Official symbols, statehood, area, literacy & geography',
      category: 'Overview',
      highlights: [
        'Arunachal Pradesh ("Land of the Dawn-lit Mountains") is the largest state by area among the Seven Sisters of Northeast India.',
        'Established as a full-fledged State on 20th February 1987 (24th State of the Indian Union via 55th Constitutional Amendment Act).',
        'Capital & Largest City: Itanagar.',
        'Area: 83,743 sq. km (14th largest state in India).',
        'Population (2011 Census): 13,83,727 (Density: 17 persons/sq. km - lowest in India).',
        'Literacy Rate: 65.38% (Male: 72.55%, Female: 57.70%).',
        'Official Language: English.',
        'High Court: Gauhati High Court (Permanent Itanagar Bench).',
        'Legislature: Unicameral Legislative Assembly (60 seats).',
        'Governor: Lt. Gen. Kaiwalya Trivikram Parnaik (Retd).',
        'Chief Minister: Shri Pema Khandu.',
      ],
      keyFacts: [
        {'Symbol': 'State Animal', 'Value': 'Mithun (Bos frontalis)'},
        {'Symbol': 'State Bird', 'Value': 'Great Hornbill (Buceros bicornis)'},
        {'Symbol': 'State Fish', 'Value': 'Golden Mahseer (Tor putitora)'},
        {
          'Symbol': 'State Tree',
          'Value': 'Hollong (Dipterocarpus macrocarpus)'
        },
        {
          'Symbol': 'State Flower',
          'Value': 'Foxtail Orchid (Rhynchostylis retusa)'
        },
        {
          'Symbol': 'State Butterfly',
          'Value': 'Kaiser-e-Hind (Teinopalpus imperialis)'
        },
      ],
    ),
    StateGkChapter(
      id: 'ch2',
      title: '2. Historical & Constitutional Evolution',
      subtitle: 'From NEFT and NEFA to Union Territory and Statehood',
      category: 'History',
      highlights: [
        'Mentioned as "Prabhu Mountains" in the Kalika Purana and Mahabharata.',
        'Associated with sage Parashuram (atoned for sin at Parshuram Kund), Sage Vyasa, King Bhismaka, and Lord Krishna marrying Rukmini.',
        'Pre-1954: Known as North-East Frontier Tracts (NEFT) under the Ministry of External Affairs, advised by Lt. N.K. Rustomji ICS.',
        '1954: North East Frontier Regulation (Administration) Act of 1954 renamed the area to North-East Frontier Agency (NEFA).',
        '1969: Agency Council constituted as the apex advisory body (20 members, first sitting 3rd Dec 1969 inaugurated by Assam Governor B.K. Nehru).',
        '10-11 August 1970: In its 2nd session at Shillong, the Council chose the name "Arunachal Pradesh" over Udayachal and Brahma Mandal.',
        '1971: North Eastern Areas (Reorganisation) Act, 1971 separated NEFA from Assam and created the Union Territory of Arunachal Pradesh on 20th January 1972 under Chief Commissioner K.A.A. Raja.',
        '1st June 1974: State capital shifted from Shillong to Itanagar (inaugurated by President V.V. Giri).',
        '15th August 1975: Pradesh Council converted into a Provisional Legislative Assembly; Prem Khandu Thungon sworn in as 1st Chief Minister.',
        'February 1978: First general election to the Legislative Assembly was held.',
        '20th February 1987: Conferred full statehood as 24th State of India under 55th Amendment Act, 1986.',
        "Moje Riba (1890-1982) was the first President of the Indian National Congress in Arunachal Pradesh (then NEFA).",
        "15th August 1947: The national flag was first hoisted in Arunachal Pradesh at Dipa village, an event credited to the Riba of Dipa (written Moje Riba or Moji Riba in different sources).",
      ],
      keyFacts: [
        {'Event': 'NEFA Formed', 'Year': '1954 (Regulation Act)'},
        {
          'Event': 'Arunachal Named',
          'Year': '10-11 August 1970 (Agency Council)'
        },
        {'Event': 'UT Status Gained', 'Year': '20 January 1972'},
        {'Event': 'Capital Shifted to Itanagar', 'Year': '1 June 1974'},
        {'Event': 'Provisional Assembly', 'Year': '15 August 1975'},
        {
          'Event': 'Full Statehood Day',
          'Year': '20 February 1987 (55th Amendment)'
        },
      ],
    ),
    StateGkChapter(
      id: 'ch3',
      title: '3. Administrative Structure & 28 Districts',
      subtitle: 'Complete list of all 28 districts and their headquarters',
      category: 'Administration',
      highlights: [
        'Arunachal Pradesh consists of 28 administrative districts.',
        '27th District: Keyi Panyor (HQ: Yachuli) — carved out of Lower Subansiri on 1st March 2024.',
        '28th District: Bichom (HQ: Napangphung) — carved out of West Kameng & East Kameng on 7th March 2024 (youngest district).',
        'Largest District by Area: Dibang Valley.',
        'Most Populous District: Papum Pare (176,573).',
        'Least Populous District: Dibang Valley (8,004).',
        'Highest Population Density: Papum Pare (51/sq. km).',
        'Lowest Population Density: Dibang Valley (1 person/sq. km).',
      ],
      keyFacts: [
        {'District': 'Papum Pare', 'HQ': 'Yupia'},
        {'District': 'Anjaw (Easternmost)', 'HQ': 'Hawai'},
        {'District': 'Changlang', 'HQ': 'Changlang'},
        {'District': 'West Siang', 'HQ': 'Aalo'},
        {'District': 'East Siang', 'HQ': 'Pasighat'},
        {'District': 'Lower Subansiri', 'HQ': 'Ziro'},
        {'District': 'Upper Subansiri', 'HQ': 'Daporijo'},
        {'District': 'Upper Siang', 'HQ': 'Yingkiong'},
        {'District': 'East Kameng', 'HQ': 'Seppa'},
        {'District': 'West Kameng', 'HQ': 'Bomdila'},
        {'District': 'Tawang (Westernmost)', 'HQ': 'Tawang'},
        {'District': 'Tirap', 'HQ': 'Khonsa'},
        {'District': 'Longding', 'HQ': 'Longding'},
        {'District': 'Lohit', 'HQ': 'Tezu'},
        {'District': 'Kurung Kumey', 'HQ': 'Koloriang'},
        {'District': 'Lower Dibang Valley', 'HQ': 'Roing'},
        {'District': 'Upper Dibang Valley', 'HQ': 'Anini'},
        {'District': 'Namsai', 'HQ': 'Namsai'},
        {'District': 'Kra Daadi', 'HQ': 'Palin'},
        {'District': 'Siang', 'HQ': 'Boleng'},
        {'District': 'Lower Siang', 'HQ': 'Likabali'},
        {'District': 'Kamle', 'HQ': 'Raga'},
        {'District': 'Lepa Rada', 'HQ': 'Basar'},
        {'District': 'Shi-Yomi', 'HQ': 'Tato'},
        {'District': 'Pakke Kessang', 'HQ': 'Lemmi'},
        {'District': 'Keyi Panyor', 'HQ': 'Yachuli'},
        {'District': 'Bichom', 'HQ': 'Napangphung'},
      ],
    ),
    StateGkChapter(
      id: 'ch4',
      title: '4. Governors & Chief Ministers',
      subtitle: 'Complete chronological roster of constitutional heads',
      category: 'Governance',
      highlights: [
        'First Chief Commissioner (UT): K.A.A. Raja (1972-1975).',
        'First Lieutenant Governor: K.A.A. Raja (1975-1979).',
        'First Governor (Statehood): Shri Bhishma Narain Singh (20 Feb 1987 - 18 Mar 1987).',
        'Longest-Serving Governor: Gen. J.J. Singh (2008-2013).',
        'Current Governor: Lt. Gen. Kaiwalya Trivikram Parnaik (Took office 16 Feb 2023).',
        'First Chief Minister: Prem Khandu Thungon (13 Aug 1975 - 18 Sep 1979).',
        'Second Chief Minister: Tomo Riba (Sep 1979 - Nov 1979).',
        'Longest Serving CM: Gegong Apang (over 22 years across multiple terms).',
        'Current Chief Minister: Pema Khandu (July 2016 - Present).',
      ],
      keyFacts: [
        {'Tenure': '1987 (1st Gov)', 'Name': 'Shri Bhishma Narain Singh'},
        {'Tenure': '1987-1990', 'Name': 'Shri R.D. Pradhan'},
        {'Tenure': '2008-2013', 'Name': 'Gen. J.J. Singh'},
        {'Tenure': '2017-2023', 'Name': 'Brig. (Dr.) B.D. Mishra'},
        {'Tenure': '2023-Present', 'Name': 'Lt. Gen. K.T. Parnaik'},
        {'Tenure': '1975-1979 (1st CM)', 'Name': 'Prem Khandu Thungon'},
        {'Tenure': '1980-1999', 'Name': 'Gegong Apang'},
        {'Tenure': '1999-2003', 'Name': 'Mukut Mithi'},
        {'Tenure': '2007-2011', 'Name': 'Dorjee Khandu'},
        {'Tenure': '2011-2016', 'Name': 'Nabam Tuki'},
        {'Tenure': '2016-Present', 'Name': 'Pema Khandu'},
      ],
    ),
    StateGkChapter(
      id: 'ch5',
      title: '5. Legislature, Speakers & MPs',
      subtitle: 'Parliamentary representation, Assembly speakers & leaders',
      category: 'Polity',
      highlights: [
        'First Speaker of Provisional Assembly (UT): Shri Nokmey Namati (1975-1978).',
        'First Speaker of State Assembly: T.L. Rajkumar (1985-1990).',
        'Current Speaker of Legislative Assembly: Tesam Pongte (2024-Present).',
        'Current Deputy Speaker: Kardo Nyigyor (2024-Present).',
        'First MP from Arunachal (nominated 1952 & 1957): Chow Khamoon Gohain Namshum.',
        'Lok Sabha Constituencies (2 Seats): Arunachal West (Kiren Rijiju) and Arunachal East (Tapir Gao).',
        'Rajya Sabha (1 seat): Tai Tagak, BJP (elected unopposed June 2026; term 2026-2032). Previous member: Nabam Rebia.',
      ],
      keyFacts: [
        {'Office': 'First Speaker (UT)', 'Person': 'Nokmey Namati (1975-78)'},
        {'Office': 'First State Speaker', 'Person': 'T.L. Rajkumar (1985-90)'},
        {'Office': 'Current Speaker', 'Person': 'Tesam Pongte (2024-Present)'},
        {
          'Office': 'Current Deputy Speaker',
          'Person': 'Kardo Nyigyor (2024-Present)'
        },
        {
          'Office': 'Lok Sabha - West',
          'Person': 'Kiren Rijiju (Union Minister)'
        },
        {'Office': 'Lok Sabha - East', 'Person': 'Tapir Gao'},
        {'Office': 'Rajya Sabha Member', 'Person': 'Tai Tagak (2026-2032)'},
      ],
    ),
    StateGkChapter(
      id: 'ch6',
      title: '6. Geography: Rivers, Peaks, Passes & Lakes',
      subtitle: 'Physical geography, mountain ranges, river systems & dams',
      category: 'Geography',
      highlights: [
        'International Borders: 1,630 km total (China 1,030 km, Myanmar 440 km, Bhutan 160 km).',
        'Highest Peak: Kangto (7,090 m, West Kameng).',
        'Gorichen (about 6,488 m, revised from 6,858 m after a 1994 expedition): highest peak of the Tawang sector.',
        'Major River: Brahmaputra, locally known as Siang (origin: Tibet).',
        'Major Tributaries: Subansiri (largest tributary of Brahmaputra), Dibang (origin: Keya pass), Lohit (origin: Zayal Chu range), Kameng (formerly Bhareli), and Tirap (Barap river).',
        'Dibang Multipurpose Project (2,880 MW, NHPC): under construction; planned as India\'s tallest dam. Subansiri Lower (2,000 MW) is India\'s largest hydro project.',
        'Longest Bridge: Dhola-Sadiya Bridge (Bhupen Hazarika Setu, 9.15 km) spanning the Lohit River.',
        'Railway Stations: Naharlagun, Gumto, and Bhalukpong.',
      ],
      keyFacts: [
        {
          'Feature': 'Kangto Peak',
          'Detail': '7,090 m (Highest peak in Arunachal, West Kameng)'
        },
        {'Feature': 'Gorichen Peak', 'Detail': 'About 6,488 m (Tawang sector)'},
        {
          'Feature': 'Bum La Pass',
          'Detail':
              'India-China border pass in Tawang; Border Personnel Meeting point'
        },
        {
          'Feature': 'Khenzimane (Zemithang)',
          'Detail': 'The 14th Dalai Lama entered India here on 31 March 1959'
        },
        {
          'Feature': 'Sela Pass',
          'Detail': 'Border between West Kameng & Tawang (Sela Lake)'
        },
        {'Feature': 'Yonggyap Pass', 'Detail': 'Upper Siang border with China'},
        {
          'Feature': 'Ganga Lake (Gyakar Sinyi)',
          'Detail': 'Natural lake in Papum Pare near Itanagar'
        },
        {
          'Feature': 'Nuranang Waterfall',
          'Detail': 'Tawang (also known as Jang Falls)'
        },
        {
          'Feature': 'Dhola-Sadiya Bridge',
          'Detail': 'Spans Lohit River connecting Assam & Arunachal'
        },
      ],
    ),
    StateGkChapter(
      id: 'ch7',
      title: '7. National Parks & Wildlife Sanctuaries',
      subtitle: 'Biodiversity hotspots, tiger reserves & biosphere reserves',
      category: 'Environment',
      highlights: [
        'National Parks: 2 (Mouling National Park, Upper Siang - 1986; Namdapha National Park, Changlang - 1983).',
        'Namdapha is the only park in the world harboring four big cats: Tiger, Leopard, Snow Leopard, and Clouded Leopard.',
        'Tiger Reserves (3): Namdapha, Pakke (Pakke Kessang), and Kamlang (Lohit).',
        'Biosphere Reserve (1): Dihang-Dibang Biosphere Reserve (5,111.5 sq. km, est. 1998 in Dibang Valley, Upper Siang & West Siang).',
        'Largest Wildlife Sanctuary: Dibang Wildlife Sanctuary (Dibang Valley, 1991).',
        'Smallest Wildlife Sanctuary: Kane Wildlife Sanctuary (West Siang, 2007).',
        'Orchid Capital of India: Home to over 500 orchid species. Asia\'s 3rd largest Orchidarium is in Tipi (West Kameng). Sessa Orchid Sanctuary established in 1989.',
      ],
      keyFacts: [
        {
          'Sanctuary': 'Daying Ering Memorial (Lali)',
          'District / Year': 'East Siang (1978)'
        },
        {
          'Sanctuary': 'Itanagar Wildlife Sanctuary',
          'District / Year': 'Papum Pare (1978)'
        },
        {
          'Sanctuary': 'Pakke Tiger Reserve',
          'District / Year': 'Pakke Kessang (1977)'
        },
        {
          'Sanctuary': 'Eaglenest Sanctuary',
          'District / Year': 'West Kameng (1989)'
        },
        {
          'Sanctuary': 'Mehao Wildlife Sanctuary',
          'District / Year': 'Lower Dibang Valley (1980)'
        },
        {
          'Sanctuary': 'Tale Valley Sanctuary',
          'District / Year': 'Lower Subansiri (1995)'
        },
        {
          'Sanctuary': 'Sessa Orchid Sanctuary',
          'District / Year': 'West Kameng (1989)'
        },
      ],
    ),
    StateGkChapter(
      id: 'ch8',
      title: '8. Complete 20 GI Tags of Arunachal',
      subtitle:
          'Authentic Geographical Indications registered with Government of India',
      category: 'Economy & Culture',
      highlights: [
        'Arunachal Pradesh has secured 20 prestigious Geographical Indication (GI) tags across agricultural, handicraft, food, and manufactured products.',
        'First GI Tag: Arunachal Wakro Orange (Agricultural, 2014-15).',
        'First Textile GI: Idu Mishmi Textiles (Handicraft, 2019-20).',
        'Unique Food Stuff: Yak Churpi (Traditional fermented cheese from Arunachali yak milk in Tawang & West Kameng).',
        'Traditional Beverage: Marua Apo (Finger millet fermented drink).',
      ],
      keyFacts: [
        {'GI Product': '1. Wakro Orange', 'Category': 'Agricultural (2014-15)'},
        {
          'GI Product': '2. Idu Mishmi Textiles',
          'Category': 'Handicraft (2019-20)'
        },
        {
          'GI Product': '3. Khaw Tai (Khamti Rice)',
          'Category': 'Agricultural (2023-24)'
        },
        {'GI Product': '4. Yak Churpi', 'Category': 'Food Stuff (2023-24)'},
        {'GI Product': '5. Tangsa Textile', 'Category': 'Handicraft (2023-24)'},
        {
          'GI Product': '6. Handmade Carpet',
          'Category': 'Handicraft (2023-24)'
        },
        {
          'GI Product': '7. Wancho Wooden Craft',
          'Category': 'Handicraft (2023-24)'
        },
        {
          'GI Product': '8. Adi Kekir (Ginger)',
          'Category': 'Agricultural (2023-24)'
        },
        {
          'GI Product': '9. Apatani Textile',
          'Category': 'Handicraft (2023-24)'
        },
        {'GI Product': '10. Monpa Textile', 'Category': 'Handicraft (2023-24)'},
        {
          'GI Product': '11. Nyishi Textile',
          'Category': 'Handicraft (2023-24)'
        },
        {
          'GI Product': '12. Monpa Handmade Paper',
          'Category': 'Handicraft (2023-24)'
        },
        {'GI Product': '13. Adi Textile', 'Category': 'Handicraft (2023-24)'},
        {'GI Product': '14. Galo Textile', 'Category': 'Handicraft (2023-24)'},
        {
          'GI Product': '15. Adi Apong',
          'Category': 'Manufactured Goods (2014-15)'
        },
        {
          'GI Product': '16. Arunachal Dao (Sword)',
          'Category': 'Manufactured Goods (2019-20)'
        },
        {
          'GI Product': '17. Marua Apo',
          'Category': 'Manufactured Goods (2023-24)'
        },
        {
          'GI Product': '18. Khamti Handloom',
          'Category': 'Handicraft (2023-24)'
        },
        {
          'GI Product': '19. Singpho Phalap (Tea)',
          'Category': 'Agricultural (2023-24)'
        },
        {
          'GI Product': '20. Annyat Millet',
          'Category': 'Agricultural (2023-24)'
        },
      ],
    ),
    StateGkChapter(
      id: 'ch9',
      title: '9. Major Festivals & Tribes',
      subtitle:
          'Agricultural and religious festivals across all ethnic communities',
      category: 'Culture',
      highlights: [
        'Arunachal Pradesh is inhabited by 26 major tribes and over 100 sub-tribes.',
        'Solung: Celebrated by the Adi tribe in 1st week of September after sowing seeds to seek a bountiful harvest.',
        'Mopin: Galo festival in April; locals smear rice powder (Ette) on faces; Popir dance is performed.',
        'Losar: Monpa Buddhist New Year marking start of spring in Tawang and West Kameng.',
        'Boori Boot: Nyishi festival celebrated in February to welcome spring and prosperity.',
        'Dree: Biggest festival of the Apatani tribe celebrated on 5th July in Ziro Valley; Daminda dance performed.',
        'Nyethrii-Dow: Celebrated by the Hrusso (Aka) tribe in West Kameng in November.',
        'Chalo-Loku: Harvest festival of the Nocte tribe in Tirap in October-November.',
        'Longte Yullo: Oldest festival of the Nyishi tribe celebrated in April; notable for having NO animal sacrifice or ritual chanting.',
        'Oriah: Main festival of the Wancho tribe in Longding held in March-April.',
        'Reh: Celebrated on 1st February by the Idu Mishmi tribe; reverence to divine mother Nanyi Inyitaya.',
        'Sangken: Buddhist water festival celebrated by Khamti and Singpho tribes on 14-16 April.',
        'Si-Donyi: Celebrated by the Tagin tribe in January; reverence to Earth (Si) and Sun (Donyi).',
        'Nyokum-Yullo: Traditional agricultural festival of the Nyishi tribe celebrated on 26th February ("Nyok" = Earth, "Kum" = Togetherness).',
        'Tamladu: Ancient prayer festival of Digaru/Taraon Mishmi in Lohit on 15th February.',
      ],
      keyFacts: [
        {'Festival': 'Solung', 'Tribe / Date': 'Adi (1st week September)'},
        {
          'Festival': 'Mopin',
          'Tribe / Date': 'Galo (April - Rice powder smearing)'
        },
        {'Festival': 'Losar', 'Tribe / Date': 'Monpa (Lunar New Year)'},
        {'Festival': 'Dree', 'Tribe / Date': 'Apatani (5th July, Ziro)'},
        {'Festival': 'Boori Boot', 'Tribe / Date': 'Nyishi (February)'},
        {'Festival': 'Nyokum-Yullo', 'Tribe / Date': 'Nyishi (26th February)'},
        {'Festival': 'Reh', 'Tribe / Date': 'Idu Mishmi (1st February)'},
        {
          'Festival': 'Sangken',
          'Tribe / Date': 'Khamti & Singpho (14-16 April)'
        },
        {'Festival': 'Oriah', 'Tribe / Date': 'Wancho (March/April)'},
        {'Festival': 'Si-Donyi', 'Tribe / Date': 'Tagin (January)'},
      ],
    ),
    StateGkChapter(
      id: 'ch10',
      title: '10. Census 2011 & Demographics',
      subtitle:
          'District-wise population, religion, sex ratio and literacy data',
      category: 'Demographics',
      highlights: [
        'Total Population: 13,83,727 (Males: 7,13,912; Females: 6,69,815).',
        'Decadal Population Growth (2001-2011): 26.03%.',
        'Overall Sex Ratio: 938 females per 1000 males (Child Sex Ratio: 972).',
        'Overall Literacy: 65.38% (Male: 72.55%, Female: 57.70%).',
        'Highest Literacy District: Papum Pare (79.95%), followed by Lower Subansiri (74.35%) and East Siang (72.54%).',
        'Highest Population Growth Rate: Kurung Kumey (116.56%).',
        'Religious Demographics (2011 Census): Christian: 30.26% (418,732), Hindu: 29.04% (401,876), Indigenous Donyi-Polo & Other Religions: 26.20% (362,553), Buddhist: 11.77% (162,815), Muslim: 1.95% (27,045).',
      ],
      keyFacts: [
        {'Metric': 'Total Population', 'Value': '1,383,727 (14th in India)'},
        {
          'Metric': 'Population Density',
          'Value': '17 / sq. km (Lowest in India)'
        },
        {'Metric': 'Overall Literacy', 'Value': '65.38%'},
        {'Metric': 'Sex Ratio', 'Value': '938 / 1000'},
        {'Metric': 'Highest Literacy District', 'Value': 'Papum Pare (79.95%)'},
        {
          'Metric': 'Highest Density District',
          'Value': 'Papum Pare (51 / sq. km)'
        },
        {
          'Metric': 'Lowest Density District',
          'Value': 'Dibang Valley (1 / sq. km)'
        },
      ],
    ),
    StateGkChapter(
      id: 'ch11',
      title: '11. First in Arunachal, Books & Authors',
      subtitle:
          'Notable personalities, literary milestones and historical superlatives',
      category: 'Facts & Literature',
      highlights: [
        'First Lady IAS Officer: Indra Mallo Tana.',
        'First Male IAS Officer: Jomin Tayeng.',
        'First MP from Arunachal: Chow Khamoon Gohain Namshum (1952).',
        'First Mountaineer to summit Mt. Everest: Tapi Mra.',
        'First Woman from Northeast India to scale Mt. Everest: Tine Mena (9 May 2011, Echali, Upper Dibang Valley).',
        'World Record Everest Ascents: Anshu Jamsenpa (fastest double ascent within 5 days by a woman).',
        'First Nyishi Woman to scale Everest: Kabak Yano (May 2024).',
        'First Film in Arunachalee (Sherdukpen) language: "Crossing Bridges" directed by Sange Dorjee Thongdok (Won Rajat Kamal in 61st National Film Awards 2013).',
        'First Daily Newspaper: Echo of Arunachal.',
        'First Arunachalee to receive Sahitya Akademi Award: Yeshe Dorjee Thongchi (for "Mouna Onth Mukher Hirdoy" in 2005).',
        'Largest Monastery: Tawang Monastery (400 years old, largest in India, 2nd largest in the world after Potala Palace).',
      ],
      keyFacts: [
        {
          'Author': 'Mamang Dai',
          'Notable Work': 'The Black Hills, Arunachal Pradesh: The Hidden Land'
        },
        {
          'Author': 'Lummer Dai',
          'Notable Work': 'Paharar Sile Sile, Kanyar, Upar Mahal'
        },
        {
          'Author': 'Bani Danggen',
          'Notable Work': 'The Kebang: Indigenous Political Institution of Adis'
        },
        {
          'Author': 'Yeshe Dorjee Thongchi',
          'Notable Work': 'Mouna Onth Mukher Hirdoy (Sahitya Akademi)'
        },
        {
          'Author': 'Tony Koyu',
          'Notable Work': 'Ale Leki Lok Demay (Galo novel in Tani Script)'
        },
        {
          'Author': 'Joram Begi',
          'Notable Work': 'Educational Development in Arunachal Pradesh'
        },
      ],
    ),
    StateGkChapter(
      id: 'ch12',
      title: '12. General Science: Cell Biology & Genetics',
      subtitle: 'Cell organelles, DNA/RNA, mitosis, meiosis & key discoveries',
      category: 'Science',
      highlights: [
        'Cell: The basic structural and functional unit of all living organisms, discovered by Robert Hooke in 1665.',
        'Cell Theory: Proposed by Schleiden and Schwann in 1839; expanded by Rudolf Virchow ("Omnis cellula e cellula").',
        'Plasma Membrane: Semi-permeable fluid-mosaic lipid bilayer regulating transport.',
        'Mitochondria: "Powerhouse of the cell" generating cellular ATP via oxidative phosphorylation (contains its own circular DNA).',
        'Ribosomes: "Protein factories of the cell" discovered by George Palade (composed of rRNA and proteins).',
        'Lysosomes: "Suicide bags of the cell" containing hydrolytic enzymes, discovered in 1955 by Christian de Duve.',
        'Nucleus: Discovered by Robert Brown in 1831; houses chromosomes and genetic code.',
        'DNA vs. RNA: DNA has deoxyribose sugar and Thymine (A-T, G-C); RNA has ribose sugar and Uracil replacing Thymine.',
      ],
      keyFacts: [
        {
          'Organelle': 'Mitochondria',
          'Function': 'Powerhouse / ATP Generation'
        },
        {'Organelle': 'Ribosome', 'Function': 'Protein Synthesis'},
        {
          'Organelle': 'Lysosome',
          'Function': 'Suicidal Bag / Intracellular Digestion'
        },
        {'Organelle': 'Golgi Apparatus', 'Function': 'Packaging & Secretion'},
        {
          'Organelle': 'Chloroplast',
          'Function': 'Photosynthesis (Plant Cells only)'
        },
      ],
    ),
    StateGkChapter(
      id: 'ch13',
      title: '13. General Science: Human Physiology & Health',
      subtitle:
          'Organ systems, digestive enzymes, hormones, vitamins & deficiency diseases',
      category: 'Science',
      highlights: [
        'Digestive System: Pepsin breaks down proteins in stomach (pH ~1.5); Amylase digests carbohydrates in saliva; Bile (produced in liver, stored in gallbladder) emulsifies fats.',
        'Circulatory System: Humans have a four-chambered heart with complete double circulation. Normal blood pressure is 120/80 mm Hg.',
        'Blood Components: RBCs (erythrocytes, carry oxygen via hemoglobin, lifespan 120 days); WBCs (leukocytes, immune defense); Platelets (blood clotting).',
        'Endocrine Glands: Pituitary ("Master Gland" secretes Growth Hormone, TSH); Thyroid (secretes Thyroxine, requires Iodine); Pancreas (Islets of Langerhans secrete Insulin and Glucagon).',
        'Deficiency Diseases: Iodine deficiency causes Goitre; Vitamin C deficiency causes Scurvy; Iron deficiency causes Anemia.',
      ],
      keyFacts: [
        {
          'Vitamin': 'Vitamin A (Retinol)',
          'Deficiency Disease': 'Night Blindness / Xerophthalmia'
        },
        {'Vitamin': 'Vitamin B1 (Thiamine)', 'Deficiency Disease': 'Beriberi'},
        {'Vitamin': 'Vitamin B3 (Niacin)', 'Deficiency Disease': 'Pellagra'},
        {
          'Vitamin': 'Vitamin B12 (Cyanocobalamin)',
          'Deficiency Disease': 'Pernicious Anemia'
        },
        {
          'Vitamin': 'Vitamin C (Ascorbic Acid)',
          'Deficiency Disease': 'Scurvy / Bleeding Gums'
        },
        {
          'Vitamin': 'Vitamin D (Calciferol)',
          'Deficiency Disease': 'Rickets (Children) / Osteomalacia'
        },
        {
          'Vitamin': 'Vitamin K (Phylloquinone)',
          'Deficiency Disease': 'Impaired Blood Clotting / Hemorrhage'
        },
      ],
    ),
    StateGkChapter(
      id: 'ch14',
      title: '14. General Science: Physics & Chemistry Essentials',
      subtitle:
          'Newton\'s laws, SI units, light, sound, common chemical formulas & pH',
      category: 'Science',
      highlights: [
        'Newton\'s Laws: 1st Law (Inertia), 2nd Law (F = ma, definition of Force), 3rd Law (Action-Reaction).',
        'Universal Gravitation: Gravitational force F = G(m1*m2)/r^2, where G = 6.674 * 10^-11 N m^2/kg^2.',
        'Speed of Light: 3 * 10^8 m/s in vacuum; Sound cannot travel through vacuum and requires a material medium (fastest in solids).',
        'pH Scale: 0 to 14 (pH < 7 acidic, pH = 7 neutral, pH > 7 basic/alkaline). Human blood pH is ~7.4.',
        'Baking Soda: Sodium Hydrogen Carbonate (NaHCO3); Washing Soda: Hydrated Sodium Carbonate (Na2CO3.10H2O).',
        'Bleaching Powder: Calcium Hypochlorite (CaOCl2); Plaster of Paris: Calcium Sulfate Hemihydrate (CaSO4.1/2H2O).',
        'Greenhouse Gases: Carbon Dioxide (CO2), Methane (CH4), Nitrous Oxide (N2O), Water Vapor.',
      ],
      keyFacts: [
        {'Physical Quantity': 'Force', 'SI Unit': 'Newton (N)'},
        {'Physical Quantity': 'Work / Energy', 'SI Unit': 'Joule (J)'},
        {'Physical Quantity': 'Power', 'SI Unit': 'Watt (W)'},
        {'Physical Quantity': 'Pressure', 'SI Unit': 'Pascal (Pa)'},
        {'Physical Quantity': 'Frequency', 'SI Unit': 'Hertz (Hz)'},
        {'Physical Quantity': 'Electric Current', 'SI Unit': 'Ampere (A)'},
        {'Common Chemical': 'Baking Soda', 'Formula': 'NaHCO3'},
        {'Common Chemical': 'Washing Soda', 'Formula': 'Na2CO3.10H2O'},
        {'Common Chemical': 'Plaster of Paris', 'Formula': 'CaSO4.1/2H2O'},
        {'Common Chemical': 'Quicklime', 'Formula': 'CaO'},
      ],
    ),
  ];
}
