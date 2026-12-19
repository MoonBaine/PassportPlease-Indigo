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

const NATS := {
	"PL": {"w": 36, "flag": "PL", "code": "POL", "cn": "Polska", "m": ["Marek","Tomasz","Piotr","Krzysztof","Jakub","Michał","Andrzej","Paweł"], "f": ["Anna","Katarzyna","Magdalena","Ewa","Joanna","Agnieszka","Monika"], "s": [["Kowalski","Kowalska"],["Nowak","Nowak"],["Wiśniewski","Wiśniewska"],["Wójcik","Wójcik"],["Lewandowski","Lewandowska"],["Zieliński","Zielińska"],["Dąbrowski","Dąbrowska"]]},
	"GB": {"w": 12, "flag": "GB", "code": "GBR", "cn": "United Kingdom", "m": ["James","Oliver","Daniel","Harry","Tom"], "f": ["Emily","Charlotte","Olivia","Hannah"], "s": [["Smith"],["Walker"],["Taylor"],["Brown"]]},
	"US": {"w": 10, "flag": "US", "code": "USA", "cn": "United States", "m": ["Michael","Robert","Ethan","David"], "f": ["Jessica","Sarah","Linda","Emma"], "s": [["Miller"],["Johnson"],["Anderson"],["Cohen"]]},
	"DE": {"w": 12, "flag": "DE", "code": "DEU", "cn": "Deutschland", "m": ["Lukas","Jürgen","Stefan","Matthias"], "f": ["Anja","Katrin","Sabine","Lena"], "s": [["Müller"],["Schneider"],["Becker"],["Hoffmann"]]},
	"IT": {"w": 8, "flag": "IT", "code": "ITA", "cn": "Italia", "m": ["Marco","Giovanni","Luca"], "f": ["Giulia","Francesca","Chiara"], "s": [["Rossi"],["Bianchi"],["Romano"],["Conti"]]},
	"FR": {"w": 8, "flag": "FR", "code": "FRA", "cn": "France", "m": ["Julien","Antoine","Pierre"], "f": ["Camille","Élodie","Margaux"], "s": [["Dubois"],["Moreau"],["Laurent"],["Petit"]]},
	"UA": {"w": 7, "flag": "UA", "code": "UKR", "cn": "Україна", "m": ["Andrii","Oleksandr","Taras"], "f": ["Oksana","Iryna","Olha"], "s": [["Shevchenko"],["Melnyk"],["Bondarenko"]]},
	"IN": {"w": 0, "flag": "IN", "code": "IND", "cn": "India", "m": ["Rohan","Arjun","Vikram","Karan"], "f": ["Priya","Ananya","Neha","Isha"], "s": [["Mehta"],["Kulkarni"],["Sharma"],["Iyer"]]},
	"ES": {"w": 7, "flag": "ES", "code": "ESP", "cn": "España", "m": ["Javier","Carlos","Diego"], "f": ["Lucía","Marta","Carmen"], "s": [["García"],["Fernández"],["López"],["Ruiz"]]},
}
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
# tag: [poz PL, poz EN, neg PL, neg EN]
const TAGS := {
	"wait": ["Bez kolejek, od razu obsłużony.", "Quick check-in, no waiting.", "Strasznie długo czekałem na recepcji.", "I waited far too long at the front desk."],
	"price": ["Dostałem uczciwą cenę.", "Got a fair price.", "Ceny wzięte z kosmosu.", "Prices are sky-high."],
	"upgrade": ["Dostaliśmy upgrade – miła niespodzianka!", "We got a free upgrade – lovely surprise!", "Obiecany pokój nie był dostępny.", "The promised room was not available."],
	"rude": ["Recepcjonista bardzo uprzejmy.", "The receptionist was very polite.", "Recepcjonista był opryskliwy.", "The receptionist was rude."],
	"secure": ["Czuliśmy się bezpiecznie.", "Felt safe at this hotel.", "Wpuszczają byle kogo, czułem się niepewnie.", "Felt unsafe, anybody seems to get in."],
	"fair": ["Sprawiedliwie potraktowano reklamację.", "My complaint was handled fairly.", "Reklamację zbyto machnięciem ręki.", "My complaint was brushed off."],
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
