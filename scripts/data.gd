class_name D

const TYPES := {
	"QUE": {"n": "Queen (mały pokój)", "base": 330, "tier": 0},
	"STD": {"n": "Standard", "base": 400, "tier": 1},
	"SUP": {"n": "Superior", "base": 470, "tier": 2},
	"PRM": {"n": "Superior Premium", "base": 560, "tier": 3},
	"APT": {"n": "Apartament", "base": 880, "tier": 4},
}
const ORDER := ["QUE", "STD", "SUP", "PRM", "APT"]
const LAYOUT := [["201","QUE"],["202","QUE"],["203","QUE"],["204","QUE"],["205","QUE"],["206","QUE"],["207","STD"],["208","STD"],["209","STD"],["210","STD"],["211","STD"],["212","STD"],["213","STD"],["214","STD"],["301","SUP"],["302","SUP"],["303","SUP"],["304","SUP"],["305","SUP"],["306","PRM"],["307","PRM"],["308","PRM"],["309","PRM"],["401","APT"]]
const OCC_GOAL := {"low": 0.6, "mid": 0.82, "high": 0.96}
const TIERS := ["Club", "Silver", "Gold", "Platinum", "Diamond"]
const AMEN := [["punkty bonusowe IHG (+1000)", 0], ["drink powitalny w barze", 45], ["talerz przekąsek w pokoju", 35]]
const AMEN_D := [["butelka prosecco w pokoju", 90], ["śniadanie w cenie pobytu (Diamond)", 0], ["śniadanie w pokoju dla dwojga", 120]]
const PAYN := {"card": "karta", "cash": "gotówka", "blik": "BLIK"}

# sezony: mul = mnożnik cen, nc/nw = zmiana liczby rezerwacji / walk-inów, over = nadsprzedaż Jolanty
const SEASONS := {
	"low": {"n": "NISKI SEZON", "mul": 0.8, "nc": -1, "nw": -1, "over": 0, "note": "Hotel świeci pustkami. Jolanta liczy każdy pokój i każde 10 zł."},
	"mid": {"n": "SEZON ŚREDNI", "mul": 1.0, "nc": 0, "nw": 0, "over": 0, "note": "Normalny tydzień. Ani pusto, ani szaleństwo."},
	"high": {"n": "WYSOKI SEZON", "mul": 1.25, "nc": 2, "nw": 1, "over": 2, "note": "Jarmark, tłumy, pełny hotel. Jolanta sprzedała więcej pokoi, niż mamy. Powodzenia."},
}
const WEEK1 := ["mid", "mid", "mid", "high", "high", "high", "low"]
const WDAY := [1.0, 1.0, 1.0, 1.05, 1.15, 1.15, 0.9]
const DAYN := ["poniedziałek", "wtorek", "środa", "czwartek", "piątek", "sobota", "niedziela"]
const DAYS3 := ["pon", "wt", "śr", "czw", "pt", "sob", "niedz"]
# udział gości służbowych w kolejnych dniach tygodnia (pon–nd)
const JET2 := [0.04, 0.04, 0.06, 0.12, 0.15, 0.15, 0.08]
const BIZ := [0.55, 0.55, 0.5, 0.3, 0.12, 0.08, 0.15]
const WDNOTE := [
	"Poniedziałek: rano rozjeżdżają się weekendowi, a po południu zjeżdżają goście służbowi.",
	"Wtorek: pełny tydzień pracy, dużo gości firmowych. Faktury, faktury, faktury.",
	"Środa: wciąż sporo służbowych, ale pierwsi turyści już się pojawiają.",
	"Czwartek: coraz więcej turystów, goście służbowi się zwijają.",
	"Piątek: weekend w Krakowie, turyści i jarmark.",
	"Sobota: pełnia turystów.",
	"Niedziela: wymeldowania całego hotelu, wieczorem pustawo. Za chwilę znów firmowa fala.",
]
const PIOTR_STORIES := [
	"Wczoraj w 305 goście zostawili pod łóżkiem dwanaście puszek po piwie, a w wannie coś, czego nawet nie umiem nazwać!",
	"Pani z 212 ponoć wyprała w umywalce cały garnitur męża i powiesiła na lampie. Tak, na tej Edisona!",
	"Był tu kiedyś taki jeden, co obsrał łóżko. Całe. Do tej pory mam sny.",
	"W 208 zostawili pizzę w szafie na tydzień. Szafa jeszcze pachnie. Dla mnie to wyzwanie zawodowe!",
	"Dziś rano w 301 ktoś ściągnął pościel i zrobił z niej coś na kształt namiotu. Z poduszkami jako ścianami!",
	"Wiesz, że w minibarze potrafią chować skarpetki? Skarpetki! W minibarze!",
	"Ten pan z Niemiec wyszedł o szóstej i zostawił w łazience cały zestaw do golenia i napis na lustrze pastą do zębów.",
	"Goście z wieczoru kawalerskiego zamówili sobie tort i rozmazali go na ścianie. Cegła nie lubi kremu, ja mówię!",
	"Kiedyś ktoś zostawił w pokoju żywego kraba. W Krakowie! Kraba!",
	"A Bożena znowu przy kasie ogląda te filmiki z kotami. Tylko ja nic nie mówię.",
]

# narodowości: dane w NationsA / NationsB, składane przez Nations.build()
static var NATS: Dictionary = Nations.build()
const HINTS := {
	"budget": ["Plecak, trampki, telefon z pękniętym ekranem.", "Zmęczony, w bluzie, liczy drobne w kieszeni.", "Torba sportowa, tani zegarek, rozglądający się wzrok."],
	"mid": ["Porządna kurtka, walizka na kółkach.", "Wygląda na kogoś, kto sam planował wyjazd w Excelu.", "Elegancka torba, telefon w dłoni i ślad zmęczenia."],
	"rich": ["Płaszcz z kaszmiru, zegarek wart więcej niż Twoje auto.", "Skórzana walizka, drogie perfumy, brak pośpiechu.", "Złota spinka do mankietu, jakby stał tu od zawsze."],
}
const REV := {
	"pl": {
		"lo": ["Fatalnie. Nie polecam nikomu.", "Ogromne rozczarowanie, spodziewałem się dużo więcej.", "Recepcja do poprawy. Czułem się zlekceważony.", "Za te pieniądze oczekiwałbym czegoś więcej."],
		"mid": ["Hotel w porządku, ale bez szału.", "Lokalizacja świetna, reszta przeciętnie.", "Może być, bywało lepiej.", "Czysto, ale obsługa mogłaby być milsza."],
		"hi": ["Bardzo miły pobyt, polecam!", "Świetna lokalizacja i sympatyczna obsługa.", "Fajny klimat hotelu, chętnie wrócimy.", "Cegła, zielone kafle, miła obsługa. Solidne 8."],
		"top": ["Rewelacja! Recepcja na najwyższym poziomie.", "Najlepszy hotel w Krakowie, na pewno wrócimy!", "Obsługa ponad wszelkie oczekiwania. 10/10.", "Industrialny klimat i super ludzie – wszystko świetne!"],
	},
	"en": {
		"lo": ["Terrible. Would not recommend.", "Very disappointed, the front desk was unhelpful.", "Not worth the money. Poor service.", "Felt ignored at reception."],
		"mid": ["Decent hotel, nothing special.", "Great location, average everything else.", "It was fine. Has been better.", "Clean, but the service could be friendlier."],
		"hi": ["Lovely stay, would recommend!", "Great location and friendly staff.", "Cool vibe, we would come back.", "Stylish and clean. Solid 8."],
		"top": ["Fantastic! The reception team was outstanding.", "Best hotel in Krakow, we will be back!", "Went above and beyond. 10/10.", "Love the brick and green tiles, and the people!"],
	},
}
# opinie zależne od temperamentu: temp -> przedział -> [PL...], EN w REV_T_EN
const REV_T := {
	"calm": {
		"lo": ["Spokojnie piszę, ale trzeba to powiedzieć: pobyt poniżej oczekiwań.", "Nie lubię narzekać, tutaj jednak nie mogę tego pominąć. Spodziewałem się znacznie więcej."],
		"mid": ["Pobyt poprawny. Bez zachwytów, bez skarg.", "Wszystko działało, obsługa uprzejma. Trójka z plusem.", "Normalny hotel, normalny pobyt. Jeszcze się zastanowię, czy wrócę."],
		"hi": ["Spokojny, udany pobyt. Polecam.", "Wszystko zgodnie z planem, obsługa życzliwa.", "Miło i bez niespodzianek. Dziękuję."],
		"top": ["Pobyt bez zarzutu. Dziękuję całemu zespołowi.", "Jedna z lepszych recepcji, z jakimi miałem do czynienia. Wrócę."],
	},
	"fussy": {
		"lo": ["Szczegóły, szczegóły, szczegóły. Za dużo drobnych potknięć, żeby je zignorować.", "Przy takiej cenie wymagam dopracowania. Tu go zabrakło. Mam listę uwag."],
		"mid": ["Wszystko niby w porządku, ale kilka drobiazgów mnie uwierało. Sprawdzałem rachunek dwa razy.", "Jest dobrze, ale nie idealnie. Zwróciłem uwagę na parę rzeczy i oby ktoś to przeczytał.", "Hotel ma potencjał. Trochę więcej dbałości o detale i byłoby wyraźnie wyżej."],
		"hi": ["Dopatrzyłem się detali i ku mojemu zdziwieniu nie było się do czego przyczepić.", "Pedantycznie sprawdziłem pokój i rachunek. Wszystko w porządku, a to rzadkie."],
		"top": ["Przyczepić się nie było do czego, a naprawdę szukałem. Brawo.", "Pełna profesjonalność. Rachunek co do złotówki."],
	},
	"liar": {
		"lo": ["Obsługa nie słuchała, co mówię. Rozczarowanie.", "Czułem się traktowany jak podejrzany. Nie wrócę.", "Nie polecam. Recepcja trzymała się swoich zasad za bardzo."],
		"mid": ["Całkiem okej, choć parę rzeczy mogło pójść inaczej.", "Hotel w porządku, recepcja trochę sztywna.", "Bywało lepiej, bywało gorzej. Tyle."],
		"hi": ["Fajny pobyt, miła ekipa.", "Polecam, zwłaszcza lokalizację. Recepcja ogarnięta.", "Było dobrze, naprawdę."],
		"top": ["Świetny hotel, świetna załoga! Mówię szczerze.", "Rewelacja, tak się powinno robić hotele."],
	},
	"forget": {
		"lo": ["Zgubiłem się w formalnościach i nikt mi nie pomógł się odnaleźć.", "Wyjechałem zmęczony i zdezorientowany. Chyba nie tak to miało wyglądać."],
		"mid": ["Niby było dobrze, choć niewiele pamiętam. Chyba o to chodzi.", "Pokój ładny, recepcja pomocna. Tylko gdzie ja odłożyłem klucz?", "Ogólnie okej. Dopiero w taksówce sprawdziłem, czy wszystko mam."],
		"hi": ["Przemiła obsługa, pomogli mi ogarnąć wszystko, o czym zapomniałem.", "Dziękuję za cierpliwość! Przydała się.", "Super klimat i cierpliwa recepcja. Wrócę, jeśli tylko zapamiętam adres."],
		"top": ["Pomogli mi ze wszystkim, o czym zapomniałem. Rewelacja!", "Recepcja zadbała nawet o to, o czym sam nie pamiętałem. Dziękuję!"],
	},
	"fiery": {
		"lo": ["SKANDAL. Wyszedłem wściekły i nie zamierzam tego ukrywać.", "Tak się nie traktuje gości! Nigdy więcej.", "Najgorsza recepcja, jaką widziałem. Ręce opadają."],
		"mid": ["Początek był nerwowy, potem się uspokoiło. Ostatecznie bez rewelacji.", "Parę razy podniosłem głos, ale obsługa wytrzymała. Przeciętnie.", "Było gorąco, ale obie strony ochłonęły. Trójka."],
		"hi": ["Najpierw się zdenerwowałem, a potem musiałem przyznać, że obsługa stanęła na wysokości.", "Charakter mam trudny, ale tu dali radę. Polecam!", "Dobre miejsce, choć od progu miałem pretensje. Szybko przeszły."],
		"top": ["Wow! Wszedłem z pretensjami, wyszedłem zachwycony.", "Wyjątkowo trudny dzień, a recepcja ratowała sytuację. Bez dwóch zdań najlepsi."],
	},
}
const REV_T_EN := {
	"calm": {
		"lo": ["I do not like to complain, but this stay was well below expectations."],
		"mid": ["Perfectly fine stay. No complaints, no raves.", "Everything worked and the staff were polite. A solid three."],
		"hi": ["A calm, pleasant stay. Recommended.", "No surprises, friendly staff. Thank you."],
		"top": ["Faultless stay. Thanks to the whole team.", "One of the better front desks I have dealt with."],
	},
	"fussy": {
		"lo": ["Too many small slips to ignore. For this price I expect polish.", "I have a list of notes, and I hope someone reads it."],
		"mid": ["Mostly fine, but a few details bothered me. I checked the bill twice.", "Has potential. A bit more care with the details would lift it."],
		"hi": ["I went looking for flaws and found almost none.", "Checked the room and the bill carefully. All correct, which is rare."],
		"top": ["I looked hard for something to criticise and could not find it.", "Fully professional. The bill was right to the last zloty."],
	},
	"liar": {
		"lo": ["Staff did not listen to what I said. Disappointing.", "Felt treated like a suspect. Will not return."],
		"mid": ["Quite okay, though a few things could have gone differently.", "Decent hotel, slightly stiff reception."],
		"hi": ["Nice stay, friendly crew.", "Recommended, especially the location."],
		"top": ["Great hotel, great team! I mean it.", "Fantastic, this is how hotels should be run."],
	},
	"forget": {
		"lo": ["Got lost in the formalities and nobody helped me find my way."],
		"mid": ["Seemed fine, though I barely remember. Probably a good sign.", "Lovely room, helpful desk. Now where did I put that key?"],
		"hi": ["Wonderful staff, they sorted out everything I had forgotten.", "Thank you for your patience, I needed it!"],
		"top": ["They helped with everything I forgot. Fantastic!", "The desk even remembered things I did not. Thank you!"],
	},
	"fiery": {
		"lo": ["OUTRAGEOUS. I left furious and I will not hide it.", "Guests should not be treated like this. Never again."],
		"mid": ["Tense start, calmer finish. Nothing special in the end.", "I raised my voice a couple of times and the staff held up. Average."],
		"hi": ["I got angry first, then had to admit the staff were great.", "I have a short fuse, but they handled it. Recommended!"],
		"top": ["Wow! Walked in angry, walked out delighted.", "A rough day and the desk saved it. The best, no question."],
	},
}
# tagi z przebiegiem rozmowy: tag -> [dobry PL, dobry EN, zły PL, zły EN] (każde to tablica wariantów)
const TAGS2 := {
	"wrong": [
		["Z rachunkiem byłem pewien swego, ale okazało się, że to ja się pomyliłem. Recepcja wyjaśniła to kulturalnie.", "Trochę mi głupio, bo reklamacja była nietrafiona. Dziękuję za cierpliwość.", "Zła pamięć, dobry rachunek. Obsługa uprzejmie to sprostowała.", "Polityka hotelu dotycząca dodatkowych opłat jest dość restrykcyjna, ale zasady były jasne i wyjaśnione bez nerwów."],
		["I was sure about the bill but it turns out I was wrong. The desk explained it politely.", "A bit embarrassing, my complaint was off the mark. Thank you for your patience.", "My memory, their correct bill. The staff set it straight kindly.", "The hotel's policy on extra charges is quite strict, but the rules were clear and explained calmly."],
		["Do dziś uważam, że obciążenie było nie na miejscu. Zasady zasadami, a gość został z niesmakiem.", "Rachunek zawierał pozycję, której nie uznaję. Recepcja się nie ugięła.", "Obciążono mnie za coś, z czym się nie zgadzam. Zostaje niesmak."],
		["I still think the charge was uncalled for. Rules are rules, but I left with a bad taste.", "The bill had an item I do not accept. The desk would not budge.", "Charged for something I disagree with. It leaves a sour taste."],
	],
	"strict": [
		["Polityka hotelu w sprawie palenia jest dość restrykcyjna, ale uczciwie o niej poinformowano.", "Opłata była zgodna z regulaminem. Szkoda, że o niej nie pamiętałem, ale recepcja zachowała się taktownie.", "Zasady rygorystyczne, obsługa spokojna. Wyciągnąłem wnioski."],
		["The smoking policy is rather strict, but it was clearly communicated.", "The fee followed the rules. My fault for forgetting, but the desk was tactful about it.", "Strict rules, calm staff. Lesson learned."],
		["Za wysokie kary i zbyt rygorystyczne zasady. Zniechęca do powrotu.", "Obciążenie opłatą uważam za przesadzone.", "Regulamin jak z koszar."],
		["Fines too high and the rules too strict. Puts me off coming back.", "I find the extra charge excessive.", "A rulebook like a barracks."],
	],
	"comm": [
		["Recepcja komunikatywna i elastyczna, poszli nam na rękę.", "Dobra komunikacja z recepcją, sprawa załatwiona od ręki.", "Miła niespodzianka: recepcjonista wysłuchał i znalazł rozwiązanie."],
		["Communicative, flexible reception, they met us halfway.", "Good communication with the desk, sorted on the spot.", "Pleasant surprise: the receptionist listened and found a solution."],
		["Z recepcją trudno było się dogadać.", "Rozmowa z recepcją nic nie dała. Brakowało dobrej woli.", "Brak elastyczności po stronie recepcji."],
		["Hard to get through to the desk.", "Talking to reception led nowhere. No goodwill.", "No flexibility on the front desk's side."],
	],
}
# tag: [poz PL, poz EN, neg PL, neg EN]
const TAGS := {
	"wait": ["Bez kolejek, od razu obsłużony.", "Quick check-in, no waiting.", "Strasznie długo czekałem na recepcji.", "I waited far too long at the front desk."],
	"price": ["Dostałem uczciwą cenę.", "Got a fair price.", "Ceny wzięte z kosmosu.", "Prices are sky-high."],
	"upgrade": ["Dostaliśmy upgrade – miła niespodzianka!", "We got a free upgrade – lovely surprise!", "Obiecany pokój nie był dostępny.", "The promised room was not available."],
	"rude": ["Recepcjonista bardzo uprzejmy.", "The receptionist was very polite.", "Recepcjonista był opryskliwy.", "The receptionist was rude."],
	"secure": ["Czuliśmy się bezpiecznie.", "Felt safe at this hotel.", "Wpuszczają byle kogo, czułem się niepewnie.", "Felt unsafe, anybody seems to get in."],
	"fair": ["Recepcja komunikatywna, wszystko wyjaśnione na miejscu.", "Communicative reception, everything was explained on the spot.", "Sprawę zbyto machnięciem ręki.", "My concern was brushed off."],
	"refund": ["Szybki zwrot i przeprosiny.", "Quick refund and an apology.", "Nikt nie chciał słuchać o zwrocie.", "Nobody wanted to hear about a refund."],
	"privacy": ["Dyskrecja i profesjonalizm na plus.", "Discretion and professionalism – big plus.", "Zero dyskrecji.", "Zero discretion."],
	"kind": ["Recepcja zrobiła więcej niż musiała – dziękujemy!", "The desk went above and beyond – thank you!", "Zero empatii.", "Zero empathy."],
	"noise": ["Cisza i spokój w nocy.", "Quiet and peaceful at night.", "Hałas całą noc, nikt nie zareagował.", "Noisy all night, nobody reacted."],
	"recog": ["Rozpoznali mój status lojalnościowy – miły gest!", "They recognized my loyalty status – nice touch!", "Zero uznania dla mojego statusu IHG.", "No recognition of my IHG status at all."],
	"dirty": ["Czyściutko w lobby.", "Spotless lobby.", "Brud w lobby, aż wstyd.", "The lobby was dirty."],
	"rumor": ["", "", "Ponoć w toalecie przy recepcji bywa brudno…", "I heard the lobby toilet is a mess…"],
	"small": ["", "", "Pokój Queen był maleńki, walizka ledwo się zmieściła.", "The Queen room was tiny, my luggage barely fit."],
	"smallsup": ["", "", "Jak na Superior pokój zaskakująco mały.", "Quite small for a Superior room."],
	"chat": ["Recepcjonista świetnie doradził, co zjeść i zobaczyć w Krakowie!", "The receptionist gave us brilliant local tips!", "", ""],
	"unfriendly": ["", "", "Recepcjonista zbył moje pytania, mało przyjazny.", "The receptionist brushed off my questions, rather unfriendly."],
	"pushy": ["", "", "Recepcja ciągle próbowała mi coś sprzedać.", "The front desk kept pushing extras on me."],
	"cheap": ["Super okazja cenowa!", "Great deal!", "", ""],
}
const JOL := {
	"great": ["„Rewelacja. Tak to się robi. Dyrektor generalny pytał, kto prowadzi recepcję.”", "„RevPAR piękny. Jeśli tak dalej, pogadamy o podwyżce. Pogadamy, nie obiecuję.”", "„Widzę liczby i widzę uśmiech. Dobra robota.”"],
	"ok": ["„Jest okej. Ale okej to nie jest budżet. Pokaż mi więcej ADR-u.”", "„Cel prawie. Prawie robi różnicę między premią a rozmową w moim gabinecie.”", "„Nieźle. Pamiętaj: pusty pokój to utracona sprzedaż, której nie odzyskasz.”"],
	"bad": ["„Sprzedajesz noce za cenę kawy. To nie jest hostel.”", "„Obłożenie słabe i ADR słaby. Wyjaśnij mi to w jednym zdaniu.”", "„Zostawiasz pieniądze na stole. A ja nie lubię sprzątać po cudzym stole.”"],
	"awful": ["„Przychód jest dramatycznie poniżej planu. Jutro rozmawiamy.”", "„Nie wiem, czy to recepcja, czy ten hotel jest pod urokiem Smoka Wawelskiego. Popraw to. Natychmiast.”"],
}
const JOLQ := {
	"pos": ["Jolanta: „Dobra decyzja. Tak właśnie wygląda zarządzanie przychodem.”", "Jolanta: „Widzę to w PMS-ie. Podoba mi się.”", "Jolanta: „Tak trzymać, ale nie spoczywaj.”"],
	"neg": ["Jolanta: „Czy ja dobrze widzę, co właśnie zrobiłeś?”", "Jolanta: „Porozmawiamy o tym po zmianie.”", "Jolanta: „To nie jest to, czego uczyliśmy na szkoleniu z revenue.”"],
}

const PORTERS := {
	"grz": {"n": "Grzegorz", "d": "wieloletni portier. Ma wszystko wyrąbane, ale naprawi każdą usterkę i potrafi uspokoić gości."},
	"bog": {"n": "Bogus", "d": "zaangażowany i chętny do pomocy, tylko czasem coś przy tym popsuje."},
	"pat": {"n": "Patryk", "d": "nowicjusz. Naprawy kończą się katastrofą, ale gada z gośćmi tak, że i tak są w miarę zadowoleni."},
	"mar": {"n": "Marcinek", "d": "krótki lont. Przy awanturnikach może dojść do rękoczynów, zanim zdążysz załatwić sprawę polubownie."},
}
