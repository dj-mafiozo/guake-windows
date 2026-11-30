{$StackFrames On}
/// <summary>Przetwarza przyrostowo UTF-8 i VT do komórek ekranu, bufora alternatywnego oraz historii.</summary>
Unit Guake.VT;

Interface

  Uses
    System.SysUtils, System.Classes, System.Generics.Collections;

  Type
    /// <summary>Komórka terminala z grafemem, kolorami i atrybutami VT.</summary>
    /// <remarks>Szeroki grafem ma komórkę początkową i kontynuację; znacznik SoftWrapped na końcu wiersza łączy akapit.</remarks>
    TTerminalCell = Record
      /// <summary>Tekst grafemu UTF-16; w komórce kontynuacji jest pusty.</summary>
      Text           : String;
      /// <summary>Adres OSC 8 przypisany do komórki lub przyszłego tekstu.</summary>
      Hyperlink      : String;
      /// <summary>Połączenie końca fizycznego wiersza z następnym w jeden akapit.</summary>
      SoftWrapped    : Boolean;
      /// <summary>Komórka wypełnienia przed szerokim znakiem przeniesionym do następnego wiersza.</summary>
      WrapPadding    : Boolean;
      /// <summary>Zakodowany kolor tekstu komórki.</summary>
      /// <value>Indeks palety, oznaczony kolor RGB albo znacznik domyślnego tekstu -1.</value>
      Foreground     : Integer;
      /// <summary>Zakodowany kolor tła komórki.</summary>
      /// <value>Indeks palety, oznaczony kolor RGB albo znacznik domyślnego tła -2.</value>
      Background     : Integer;
      /// <summary>Atrybut pogrubienia tekstu komórki.</summary>
      Bold           : Boolean;
      /// <summary>Atrybut pochylenia tekstu komórki.</summary>
      Italic         : Boolean;
      /// <summary>Włączenie podkreślenia komórki.</summary>
      Underline      : Boolean;
      /// <summary>Wariant podkreślenia SGR 4:0–5.</summary>
      UnderlineStyle : Byte;
      /// <summary>Kolor podkreślenia; wartość domyślna korzysta z koloru tekstu.</summary>
      UnderlineColor : Integer;
      /// <summary>Przyciemnienie tekstu przez SGR 2.</summary>
      Faint          : Boolean;
      /// <summary>Ukrycie glifu i dekoracji bez usuwania tekstu z modelu.</summary>
      Conceal        : Boolean;
      /// <summary>Atrybut migania tekstu komórki SGR 5/6.</summary>
      Blink          : Boolean;
      /// <summary>Atrybut przekreślenia tekstu.</summary>
      Strike         : Boolean;
      /// <summary>Atrybut linii nad tekstem.</summary>
      Overline       : Boolean;
      /// <summary>Zamiana kolorów tekstu i tła komórki.</summary>
      Inverse        : Boolean;
      /// <summary>Ochrona całego grafemu przed DECSEL/DECSED, niezależna od SGR.</summary>
      EraseProtected : Boolean;
      /// <summary>Znacznik komórki kontynuacji szerokiego grafemu.</summary>
      Continuation   : Boolean;
    End;

/// <summary>Fizyczny wiersz komórek terminala, łącznie z kontynuacjami szerokich grafemów.</summary>

    TTerminalLine = TArray<TTerminalCell>;

/// <summary>Siatka fizycznych wierszy aktywnego lub zachowanego ekranu.</summary>

    TTerminalScreen = TArray<TTerminalLine>;

/// <summary>Cztery oznaczenia zestawów G0–G3 używanych do mapowania GL.</summary>

    TTerminalCharsets = Array[0..3] Of Char;

/// <summary>Stan kursora DEC zapisywany osobno dla każdego ekranu.</summary>
/// <remarks>Obejmuje pozycję, atrybuty, zestawy, origin, autowrap i oczekujące zawinięcie.</remarks>

    TTerminalSavedCursor = Record
      /// <summary>Kolumna kursora liczona od zera.</summary>
      x           : Integer;
      /// <summary>Wiersz kursora liczony od zera.</summary>
      y           : Integer;
      /// <summary>Zapisane atrybuty przyszłych komórek kursora DEC.</summary>
      Attributes  : TTerminalCell;
      /// <summary>Oznaczenia G0–G3 przypisane do zapisanego lub bieżącego stanu.</summary>
      Charsets    : TTerminalCharsets;
      /// <summary>Indeks aktywnego zestawu GL z zakresu 0–3.</summary>
      GL          : Integer;
      /// <summary>Jednorazowy wybór zestawu G2/G3; -1 oznacza brak przełączenia.</summary>
      SingleShift : Integer;
      /// <summary>Tryb pozycji kursora względem regionu DECOM.</summary>
      Origin      : Boolean;
      /// <summary>Stan automatycznego zawijania DECAWM.</summary>
      AutoWrap    : Boolean;
      /// <summary>Oczekujące zawinięcie po zapełnieniu ostatniej kolumny.</summary>
      WrapPending : Boolean;
    End;

/// <summary>Stan parsera tekstu, ESC, CSI, OSC, DCS, oznaczania zestawu lub pomijanego ciągu.</summary>
/// <remarks><list type="bullet"><item><description>Tekst i UTF-8 zachowują stan między fragmentami wejścia.</description></item><item><description>ESC, CSI, OSC i DCS kończą się zgodnie z rozpoznanym terminatorem.</description></item><item><description>Nieobsługiwane ciągi są pomijane do terminatora bez drukowania ich zawartości.</description></item></list></remarks>

    TVTState = (vsGround, vsEscape, vsCSI, vsOSC, vsOSCEscape, vsIgnore, vsIgnoreEscape, vsCharset, vsEscapeIntermediate, vsDCS, vsDCSEscape);

/// <summary>Przyrostowy emulator VT z dwoma ekranami i historią Unicode.</summary>
/// <remarks>Obiekt należy do sesji; odczyt i modyfikacje modelu odbywają się w wątku VCL. Zwrócone tablice komórek są pożyczone.</remarks>
/// <threadsafety static="false" instance="false"/>
/// <permission cref="System.Classes.MainThreadID">Obiekt jest używany przez główny wątek VCL; nie udostępnia własnej synchronizacji zmian stanu.</permission>

    TTerminalBuffer = Class
      Private
        /// <summary>Aktywna siatka komórek terminala.</summary>
        fScreen             : TTerminalScreen;
        /// <summary>Siatka ukrytego ekranu głównego podczas pracy alternatywnej.</summary>
        fPrimary            : TTerminalScreen;
        /// <summary>Własna lista fizycznych wierszy historii ekranu głównego.</summary>
        fHistory            : TList<TTerminalLine>;
        /// <summary>Ograniczony stos tytułów zapisanych przez CSI 22 t.</summary>
        fTitleStack         : TList<String>;
        /// <summary>Własne zapisy wartości trybów dla XTSAVE/XTRESTORE.</summary>
        fSavedModes         : TDictionary<Integer, Boolean>;
        /// <summary>Maska aktywnych przystanków tabulacji według kolumn.</summary>
        fTabStops           : TArray<Boolean>;
        /// <summary>Bieżąca dodatnia liczba kolumn ekranu.</summary>
        fColumns            : Integer;
        /// <summary>Bieżąca dodatnia liczba widocznych wierszy ekranu.</summary>
        fRows               : Integer;
        /// <summary>Kolumna kursora liczona od zera.</summary>
        fX                  : Integer;
        /// <summary>Wiersz kursora liczony od zera.</summary>
        fY                  : Integer;
        /// <summary>Niezależne zapisy kursora DEC ekranu głównego i alternatywnego.</summary>
        fDECSaved           : Array[Boolean] Of TTerminalSavedCursor;
        /// <summary>Oznaczenia G0–G3 przypisane do zapisanego lub bieżącego stanu.</summary>
        fCharsets           : TTerminalCharsets;
        /// <summary>Indeks G0–G3 aktualnie oznaczanego zestawu znaków.</summary>
        fCharsetSlot        : Integer;
        /// <summary>Indeks aktywnego zestawu GL z zakresu 0–3.</summary>
        fGL                 : Integer;
        /// <summary>Jednorazowy wybór zestawu G2/G3; -1 oznacza brak przełączenia.</summary>
        fSingleShift        : Integer;
        /// <summary>Zachowana kolumna ukrytego ekranu głównego liczona od zera.</summary>
        fPrimaryX           : Integer;
        /// <summary>Zachowany wiersz ukrytego ekranu głównego liczony od zera.</summary>
        fPrimaryY           : Integer;
        /// <summary>Oczekujące zawinięcie ukrytego ekranu głównego.</summary>
        fPrimaryWrapPending : Boolean;
        /// <summary>Górny margines regionu przewijania liczony od zera.</summary>
        fTop                : Integer;
        /// <summary>Dolny margines regionu przewijania liczony od zera.</summary>
        fBottom             : Integer;
        /// <summary>Limit wierszy historii; wartość ujemna oznacza brak limitu.</summary>
        fHistoryLimit       : Integer;
        /// <summary>Bieżące atrybuty stosowane do przyszłych komórek i kasowania.</summary>
        fAttr               : TTerminalCell;
        /// <summary>Bieżący stan parsera sekwencji VT.</summary>
        fState              : TVTState;
        /// <summary>Fragment budowanej sekwencji CSI, OSC lub DCS.</summary>
        fSequence           : String;
        /// <summary>Znacznik odrzucenia sekwencji po przekroczeniu limitu lub błędzie.</summary>
        fSequenceInvalid    : Boolean;
        /// <summary>Monotoniczny licznik odebranych kontrolek BEL.</summary>
        fBellCount          : UInt64;
        /// <summary>Bieżący tytuł okna zgłoszony przez OSC.</summary>
        fTitle              : String;
        /// <summary>Adres OSC 8 przypisany do komórki lub przyszłego tekstu.</summary>
        fHyperlink          : String;
        /// <summary>Ostatni URI katalogu zgłoszony przez OSC 7.</summary>
        fDirectory          : String;
        /// <summary>Kolejka odpowiedzi emulatora do wysłania procesowi potomnemu.</summary>
        fResponses          : String;
        /// <summary>Budowany punkt kodowy z kolejnych bajtów UTF-8.</summary>
        fUtf8               : Cardinal;
        /// <summary>Liczba oczekiwanych bajtów kontynuacji UTF-8.</summary>
        fRemaining          : Integer;
        /// <summary>Najmniejszy dozwolony punkt kodowy bieżącej sekwencji UTF-8.</summary>
        fMinimum            : Cardinal;
        /// <summary>Oczekujące zawinięcie po zapełnieniu ostatniej kolumny.</summary>
        fWrapPending        : Boolean;
        /// <summary>Stan automatycznego zawijania DECAWM.</summary>
        fAutoWrap           : Boolean;
        /// <summary>Tryb pozycji kursora względem regionu DECOM.</summary>
        fOrigin             : Boolean;
        /// <summary>Stan wstawiania znaków IRM zamiast nadpisywania komórek.</summary>
        fInsert             : Boolean;
        /// <summary>Wybór aktywnego ekranu alternatywnego.</summary>
        fAlternate          : Boolean;
        /// <summary>Stan widoczności kursora DECTCEM.</summary>
        fCursorVisible      : Boolean;
        /// <summary>Kod DECSCUSR: 0 korzysta z preferencji, 1–6 wybiera kształt i miganie.</summary>
        fCursorStyle        : Integer;
        /// <summary>Stan aplikacyjnego kodowania klawiszy kursora DECCKM.</summary>
        fApplicationCursor  : Boolean;
        /// <summary>Stan aplikacyjnego kodowania numpada DECKPAM/66.</summary>
        fApplicationKeypad  : Boolean;
        /// <summary>Stan raportowania uzyskania i utraty fokusu przez tryb 1004.</summary>
        fFocusReporting     : Boolean;
        /// <summary>Tryb LNM zmieniający LF i kodowanie Enter.</summary>
        fNewLineMode        : Boolean;
        /// <summary>Stan oznaczania wklejanego tekstu sekwencjami trybu 2004.</summary>
        fBracketedPaste     : Boolean;
        /// <summary>Efektywny tryb śledzenia: 0, 9, 1000, 1002 albo 1003.</summary>
        fMouseMode          : Integer;
        /// <summary>Niezależny bit trybu X10 raportującego wyłącznie naciśnięcia.</summary>
        fMouseX10           : Boolean;
        /// <summary>Niezależny bit śledzenia przycisków myszy 1000.</summary>
        fMouseButtons       : Boolean;
        /// <summary>Niezależny bit śledzenia ruchu z przyciskiem 1002.</summary>
        fMouseButtonMotion  : Boolean;
        /// <summary>Niezależny bit śledzenia każdego ruchu myszy 1003.</summary>
        fMouseAnyMotion     : Boolean;
        /// <summary>Rewizja unieważniająca pozycję myszy po negocjacji i resecie.</summary>
        fMouseRevision      : Int64;
        /// <summary>Stan kodowania myszy SGR 1006.</summary>
        fSGRMouse           : Boolean;
        /// <summary>Stan kodowania współrzędnych UTF-8 1005.</summary>
        fUtf8Mouse          : Boolean;
        /// <summary>Stan kodowania współrzędnych URXVT 1015.</summary>
        fUrxvtMouse         : Boolean;
        /// <summary>Stan pikselowego kodowania współrzędnych SGR 1016.</summary>
        fPixelMouse         : Boolean;
        /// <summary>Stan tłumaczenia kółka na klawisze kursora w trybie 1007.</summary>
        fAlternateScroll    : Boolean;
        /// <summary>Rewizja modelu zwiększana po zmianach widocznego stanu.</summary>
        fRevision           : Int64;
        /// <summary>Ostatni surowy znak graficzny do użycia przez REP; zero oznacza brak.</summary>
        fLastGraphic        : Cardinal;
        /// <summary>Tworzy spację z bieżącymi atrybutami kasowania bez ochrony.</summary>
        /// <returns>Pusta komórka z bieżącymi kolorami.</returns>
        Function  Blank                                                   : TTerminalCell;
        /// <summary>Zastępuje zakres komórek spacjami z bieżącymi atrybutami.</summary>
        /// <param name="Line">Wiersz przekazany przez referencję do wypełnienia pustymi komórkami.</param>
        /// <param name="First">Pierwsza kolumna domkniętego zakresu, liczona od zera.</param>
        /// <param name="Last">Ostatnia kolumna domkniętego zakresu, liczona od zera.</param>
        Procedure ClearLine       (Var Line : TTerminalLine; First, Last : Integer);
        /// <summary>Kasuje całe znaki przecięte zakresem z opcjonalną ochroną DECSCA.</summary>
        /// <param name="Line">Wiersz przekazany przez referencję do wymazania wskazanego zakresu.</param>
        /// <param name="First">Pierwsza kolumna domkniętego zakresu, liczona od zera.</param>
        /// <param name="Last">Ostatnia kolumna domkniętego zakresu, liczona od zera.</param>
        /// <param name="Selective">True zachowuje znaki chronione przez DECSCA.</param>
        Procedure EraseLine       (Var Line : TTerminalLine; First, Last : Integer; Selective : Boolean);
        /// <summary>Wstawia lub usuwa kolumny, naprawiając szerokie znaki i zachowując akapit.</summary>
        /// <param name="Count">Liczba przesuwanych kolumn terminala, ograniczana do pozostałej części wiersza.</param>
        /// <param name="Insert">True wstawia kolumny; False usuwa je i przesuwa resztę wiersza.</param>
        Procedure ShiftColumns    (Count : Integer; Insert : Boolean);
        /// <summary>Tworzy pustą prostokątną siatkę zadanej geometrii.</summary>
        /// <param name="Screen">Tablica ekranu przekazana przez referencję do utworzenia w aktualnych wymiarach terminala.</param>
        /// <param name="Columns">Liczba kolumn terminala, dodatnia; nie obejmuje historii.</param>
        /// <param name="Rows">Liczba widocznych wierszy terminala, dodatnia.</param>
        Procedure AllocateScreen  (Var Screen : TTerminalScreen; Columns, Rows : Integer);
        /// <summary>Przetwarza punkt kodowy według stanu parsera VT.</summary>
        /// <param name="Code">Punkt kodowy Unicode lub kod kontrolny przekazany do parsera.</param>
        Procedure ProcessCode     (Code : Cardinal);
        /// <summary>Dopisuje znak lub rozszerza grafem z uwzględnieniem szerokości, wstawiania i zawijania.</summary>
        /// <param name="Code">Punkt kodowy Unicode lub kod kontrolny przekazany do parsera.</param>
        Procedure PutCode         (Code : Cardinal);
        /// <summary>Zapisuje pozycję, atrybuty, zestawy i tryby DEC bieżącego ekranu.</summary>
        Procedure SaveCursorState;
        /// <summary>Przywraca stan DEC, ograniczając współrzędne do geometrii i marginesów.</summary>
        Procedure RestoreCursorState;
        /// <summary>Mapuje znak GL przez G0–G3 i zużywa single shift.</summary>
        /// <param name="Code">Punkt kodowy Unicode lub kod kontrolny przekazany do parsera.</param>
        /// <returns>Punkt Unicode po mapowaniu; poza GL bez zmiany.</returns>
        Function  TranslateGraphic(Code : Cardinal)                       : Cardinal;
        /// <summary>Przechodzi do wiersza lub przewija region z uwzględnieniem LNM.</summary>
        Procedure LineFeed;
        /// <summary>Przesuwa kursor między przystankami bez drukowania i przekraczania krawędzi.</summary>
        /// <param name="Count">Liczba przystanków tabulacji do przejścia.</param>
        /// <param name="ForwardTab">True przesuwa do następnych przystanków; False do poprzednich.</param>
        Procedure MoveTab         (Count : Integer; ForwardTab : Boolean);
        /// <summary>Przewija region i dopisuje odpowiednie wiersze ekranu głównego do historii.</summary>
        /// <param name="Up">True przewija region w górę; False w dół.</param>
        /// <param name="Count">Liczba fizycznych wierszy przesunięcia regionu przewijania.</param>
        Procedure Scroll          (Up : Boolean; Count : Integer);
        /// <summary>Zamyka połączenie akapitu na granicy regionu lub historii.</summary>
        /// <param name="Row">Wiersz ekranu liczony od zera; -1 wskazuje ostatni wiersz historii ekranu głównego.</param>
        Procedure BreakLineAfter  (Row : Integer);
        /// <summary>Wykonuje rozpoznane CSI, odrzucając nieobsługiwane prefiksy i podparametry.</summary>
        /// <param name="Final">Znak końcowy rozpoznanej sekwencji sterującej.</param>
        Procedure ExecuteCSI      (Final : Char);
        /// <summary>Przywraca tryby; twardy reset usuwa także ekran, historię i stos tytułów.</summary>
        /// <param name="HardReset">True usuwa również zawartość i historię; False zachowuje je przy resecie trybów.</param>
        Procedure ResetTerminal   (HardReset : Boolean);
        /// <summary>Wypełnia aktywny ekran komórkami E i zeruje pozycję oraz marginesy DECALN.</summary>
        Procedure ScreenAlignmentPattern;
        /// <summary>Stosuje DECSET, DECRST i odtworzenie trybu przez wspólne skutki uboczne.</summary>
        /// <param name="Mode">Numer prywatnego trybu DECSET lub DECRST.</param>
        /// <param name="Enabled">True włącza wskazaną funkcję; False ją wyłącza.</param>
        Procedure ApplyPrivateMode(Mode : Integer; Enabled : Boolean);
        /// <summary>Odczytuje stan zaimplementowanego trybu dla DECRQM.</summary>
        /// <param name="Mode">Numer badanego trybu ANSI albo DEC, zależnie od PrivateMode.</param>
        /// <param name="PrivateMode">True oznacza prywatny wariant sekwencji DEC.</param>
        /// <returns>1 dla ustawionego, 2 dla wyzerowanego, 0 dla nieobsługiwanego.</returns>
        Function  ModeStatus      (Mode : Integer; PrivateMode : Boolean) : Integer;
        /// <summary>Zmienia atrybuty przyszłych komórek z zachowaniem grup parametrów.</summary>
        Procedure ExecuteSGR;
        /// <summary>Wykonuje C0 bez kończenia otaczającej sekwencji.</summary>
        /// <param name="Code">Punkt kodowy Unicode lub kod kontrolny przekazany do parsera.</param>
        Procedure ExecuteControl  (Code : Cardinal);
        /// <summary>Przetwarza tytuł, katalog lub odnośnik ukończonego OSC.</summary>
        Procedure ExecuteOSC;
        /// <summary>Odpowiada na DECRQSS, zwracając raport negatywny dla nieznanego identyfikatora.</summary>
        Procedure ExecuteDCS;
        /// <summary>Buduje kanoniczny zapis obsługiwanych atrybutów dla DECRQSS.</summary>
        /// <returns>Lista parametrów bieżących atrybutów i kolorów.</returns>
        Function  SGRState                                                : String;
        /// <summary>Przełącza bufory z zachowaniem pozycji i oczekującego zawinięcia.</summary>
        /// <param name="Alternate">True wybiera ekran alternatywny; False ekran główny.</param>
        /// <param name="SaveCursor">True zapisuje lub odtwarza stan kursora podczas przełączenia ekranów.</param>
        Procedure SwitchScreen    (Alternate : Boolean; SaveCursor : Boolean);
        /// <summary>Odczytuje komórkę historii lub ekranu z kontrolą zakresu.</summary>
        /// <param name="x">Kolumna liczona od zera.</param>
        /// <param name="y">Wiersz obejmujący historię liczona od zera.</param>
        /// <returns>Komórka albo spacja poza zakresem.</returns>
        Function  GetCell         (x, y : Integer)                        : TTerminalCell;
        /// <summary>Oblicza liczbę wierszy dostępnych dla widoku.</summary>
        /// <returns>Wiersze ekranu z historią; na alternatywnym bez historii.</returns>
        Function  GetTotalLines                                           : Integer;
      Public
        /// <summary>Tworzy ekrany modelu VT, historię i stan przyrostowego dekodera UTF-8.</summary>
        /// <param name="Columns">Liczba kolumn terminala, dodatnia; nie obejmuje historii.</param>
        /// <param name="Rows">Liczba widocznych wierszy terminala, dodatnia.</param>
        /// <param name="HistoryLimit">Maksymalna liczba wierszy historii; wartość ujemna oznacza brak ograniczenia.</param>
        /// <exception cref="EArgumentOutOfRangeException">Liczba kolumn lub wierszy nie mieści się w zakresie 1–32767.</exception>
        Constructor Create           (Columns, Rows : Integer; HistoryLimit : Integer = 1000);
        /// <summary>Zwalnia kolekcję historii i stan modelu terminala.</summary>
        Destructor  Destroy; Override;
        /// <summary>Dekoduje fragmenty UTF-8 z zachowaniem stanu dekodera i VT.</summary>
        /// <param name="Bytes">Bajty strumienia; pusta tablica nie dostarcza nowych danych.</param>
        Procedure   Feed             (Const Bytes : TBytes);
        /// <summary>Koduje Unicode do UTF-8 i przekazuje do wspólnego parsera.</summary>
        /// <param name="Text">Tekst Unicode przetwarzany przez operację; pusty ciąg nie zawiera znaków do przetworzenia.</param>
        Procedure   FeedText         (Const Text : String);
        /// <summary>Zmienia geometrię terminala w kolumnach i wierszach.</summary>
        /// <param name="Columns">Liczba kolumn terminala, dodatnia; nie obejmuje historii.</param>
        /// <param name="Rows">Liczba widocznych wierszy terminala, dodatnia.</param>
        /// <exception cref="EArgumentOutOfRangeException">Liczba kolumn lub wierszy nie mieści się w zakresie 1–32767.</exception>
        Procedure   Resize           (Columns, Rows : Integer);
        /// <summary>Wykonuje twardy reset modelu, usuwając ekran, historię i stan parsera.</summary>
        Procedure   Reset;
        /// <summary>Zmienia limit i usuwa nadmiarowe najstarsze wiersze.</summary>
        /// <param name="Value">Maksymalna liczba fizycznych wierszy historii; liczba ujemna oznacza brak limitu.</param>
        /// <remarks>Ujemny <paramref name="Value"/> wyłącza ograniczenie; zero zachowuje wyłącznie widoczny ekran.</remarks>
        Procedure   SetHistoryLimit  (Value : Integer);
        /// <summary>Odbiera i opróżnia kolejkę odpowiedzi terminala.</summary>
        /// <returns>Odpowiedzi albo pusty ciąg; odczyt ich nie powtarza.</returns>
        /// <seealso cref="Feed"/>
        Function    TakeResponses                                                          : String;
        /// <summary>Udostępnia fizyczny wiersz bez kopiowania tablicy.</summary>
        /// <param name="Index">Indeks fizycznego wiersza historii i ekranu liczony od zera; poza zakresem zwracane jest nil.</param>
        /// <returns>Pożyczona tablica albo nil poza zakresem; nie modyfikować.</returns>
        /// <remarks>Nie modyfikować zwróconej tablicy. Przed zachowaniem migawki należy ją skopiować, ponieważ następne przetwarzanie może zmienić jej zawartość.</remarks>
        Function    LineCells        (Index : Integer)                                     : TTerminalLine;
        /// <summary>Odczytuje fizyczny wiersz bez końcowych pustych komórek.</summary>
        /// <param name="Index">Indeks fizycznego wiersza historii i ekranu liczony od zera; poza zakresem zwracany jest pusty ciąg.</param>
        /// <returns>Tekst bez kontynuacji i wypełnienia zawinięcia.</returns>
        Function    LineText         (Index : Integer)                                     : String;
        /// <summary>Łączy zawinięte wiersze i wyznacza indeks UTF-16 komórki.</summary>
        /// <param name="Column">Kolumna liczona od zera.</param>
        /// <param name="Row">Wiersz obejmujący historię liczona od zera.</param>
        /// <param name="CharacterIndex">Indeks UTF-16 znaku w logicznym wierszu; parametr wynikowy wskazuje klikniętą komórkę.</param>
        /// <returns>Wiersz albo pusty ciąg przy błędnym zakresie lub ponad 65536 jednostek UTF-16.</returns>
        Function    LogicalLineText  (Column, Row : Integer; Out CharacterIndex : Integer) : String;
        /// <summary>Odczytuje historię i ekran z logicznymi granicami wierszy.</summary>
        /// <returns>Unicode bez końcowych pustych wierszy.</returns>
        Function    Text                                                                   : String;
        /// <summary>Zapisuje tekst ekranu głównego i dostępnej historii z zachowaniem logicznych zawinięć.</summary>
        /// <returns>Tekst Unicode bez atrybutów i końcowych pustych wierszy; ekran alternatywny nie zastępuje historii głównej.</returns>
        Function    SavedText                                                              : String;
        /// <summary>Odtwarza zapisany tekst jako historię przed świeżym ekranem procesu.</summary>
        /// <param name="Value">Tekst Unicode; kontrolki poza tabulatorem i końcami wierszy są pomijane, nie są wykonywane jako VT.</param>
        /// <remarks>Uwzględnia aktualną szerokość i limit przewijania; nie odtwarza kolorów ani stanu procesu.</remarks>
        Procedure   RestoreScrollback(Const Value : String);
        /// <summary>Odczytuje domknięty zakres komórek bez kontynuacji szerokich znaków.</summary>
        /// <param name="StartX">Początkowa kolumna zaznaczenia liczona od zera.</param>
        /// <param name="StartY">Początkowy fizyczny wiersz zaznaczenia liczony od zera, wraz z historią.</param>
        /// <param name="EndX">Końcowa kolumna zaznaczenia liczona od zera; granica należy do zakresu.</param>
        /// <param name="EndY">Końcowy fizyczny wiersz zaznaczenia liczony od zera; granica należy do zakresu.</param>
        /// <returns>Tekst z końcami linii tylko między niepołączonymi wierszami.</returns>
        Function    RangeText        (StartX, StartY, EndX, EndY : Integer)                : String;
        /// <summary>Komórka ekranu lub historii pod wskazanymi współrzędnymi.</summary>
        /// <value>Kopia komórki; współrzędne są liczone od zera.</value>
        /// <param name="x">Pozioma współrzędna w pikselach układu kontrolki.</param>
        /// <param name="y">Pionowa współrzędna w pikselach układu kontrolki.</param>
        Property Cell[x, y : Integer] : TTerminalCell Read GetCell;
        /// <summary>Liczba kolumn aktywnego ekranu terminala.</summary>
        /// <value>Zakres 1–32767, bez kolumn dodatkowych dla historii.</value>
        Property Columns              : Integer Read fColumns;
        /// <summary>Liczba widocznych wierszy aktywnego ekranu.</summary>
        /// <value>Zakres 1–32767; historia nie jest wliczana.</value>
        Property Rows                 : Integer Read fRows;
        /// <summary>Kolumna kursora w widocznym ekranie.</summary>
        /// <value>Indeks liczony od zera; nie obejmuje historii.</value>
        Property CursorX              : Integer Read fX;
        /// <summary>Wiersz kursora w widocznym ekranie.</summary>
        /// <value>Indeks liczony od zera; nie obejmuje historii.</value>
        Property CursorY              : Integer Read fY;
        /// <summary>Łączna liczba fizycznych wierszy historii i widocznego ekranu.</summary>
        /// <value>Wartość nieujemna zależna od limitu historii.</value>
        Property TotalLines           : Integer Read GetTotalLines;
        /// <summary>Styl kursora ustalony sekwencją DECSCUSR.</summary>
        /// <value>0 wybiera preferencje, 1–6 określa kształt i miganie; wspólny dla obu ekranów.</value>
        Property CursorStyle          : Integer Read fCursorStyle;
        /// <summary>Stan widoczności kursora DECTCEM.</summary>
        /// <value>True pozwala rendererowi prezentować kursor; nie określa fazy migania.</value>
        Property CursorVisible        : Boolean Read fCursorVisible;
        /// <summary>Określa, czy parser używa ekranu alternatywnego.</summary>
        /// <value>True oznacza ekran alternatywny bez historii ekranu głównego.</value>
        Property AlternateScreen      : Boolean Read fAlternate;
        /// <summary>Stan aplikacyjnego kodowania klawiszy kursora DECCKM.</summary>
        /// <value>True wybiera aplikacyjne kodowanie klawiszy kursora DECCKM.</value>
        Property ApplicationCursor    : Boolean Read fApplicationCursor;
        /// <summary>Stan aplikacyjnego kodowania numpada DECKPAM/66.</summary>
        /// <value>True wybiera aplikacyjne kodowanie klawiszy numerycznych DECKPAM.</value>
        Property ApplicationKeypad    : Boolean Read fApplicationKeypad;
        /// <summary>Stan raportowania uzyskania i utraty fokusu przez tryb 1004.</summary>
        /// <value>True powoduje raportowanie aktywacji i utraty fokusu w trybie 1004.</value>
        Property FocusReporting       : Boolean Read fFocusReporting;
        /// <summary>Tryb LNM zmieniający LF i kodowanie Enter.</summary>
        /// <value>True włącza ANSI LNM przy kodowaniu Enter i wykonywaniu LF.</value>
        Property NewLineMode          : Boolean Read fNewLineMode;
        /// <summary>Stan oznaczania wklejanego tekstu sekwencjami trybu 2004.</summary>
        /// <value>True wymaga obramowania wklejanego tekstu znacznikami trybu 2004.</value>
        Property BracketedPaste       : Boolean Read fBracketedPaste;
        /// <summary>Rewizja unieważniająca pozycję myszy po negocjacji i resecie.</summary>
        /// <value>Licznik zmian protokołu myszy służący do unieważniania pamięci pozycji w widoku.</value>
        Property MouseRevision        : Int64 Read fMouseRevision;
        /// <summary>Efektywny tryb śledzenia: 0, 9, 1000, 1002 albo 1003.</summary>
        /// <value>0 wyłącza śledzenie; 9, 1000, 1002 i 1003 wybierają obsługiwany tryb raportowania.</value>
        Property MouseMode            : Integer Read fMouseMode;
        /// <summary>Stan kodowania współrzędnych UTF-8 1005.</summary>
        /// <value>True włącza kodowanie współrzędnych 1005; SGR ma pierwszeństwo.</value>
        Property Utf8Mouse            : Boolean Read fUtf8Mouse;
        /// <summary>Stan kodowania współrzędnych URXVT 1015.</summary>
        /// <value>True włącza format współrzędnych URXVT 1015.</value>
        Property UrxvtMouse           : Boolean Read fUrxvtMouse;
        /// <summary>Stan pikselowego kodowania współrzędnych SGR 1016.</summary>
        /// <value>True wybiera piksele zamiast komórek w raportach SGR 1016.</value>
        Property PixelMouse           : Boolean Read fPixelMouse;
        /// <summary>Stan tłumaczenia kółka na klawisze kursora w trybie 1007.</summary>
        /// <value>True tłumaczy kółko na klawisze kursora w ekranie alternatywnym w trybie 1007.</value>
        Property AlternateScroll      : Boolean Read fAlternateScroll;
        /// <summary>Stan kodowania myszy SGR 1006.</summary>
        /// <value>True włącza raporty myszy SGR 1006.</value>
        Property SGRMouse             : Boolean Read fSGRMouse;
        /// <summary>Monotoniczny licznik odebranych kontrolek BEL.</summary>
        /// <value>Licznik odebranych znaków BEL, pozwalający zużyć każde zgłoszenie tylko raz.</value>
        Property BellCount            : UInt64 Read fBellCount;
        /// <summary>Bieżący tytuł okna zgłoszony przez OSC.</summary>
        /// <value>Ostatni tytuł zgłoszony sekwencją OSC; pusty ciąg przed jego ustawieniem.</value>
        Property Title                : String Read fTitle;
        /// <summary>Ostatni katalog zgłoszony sekwencją OSC 7.</summary>
        /// <value>URI file lub pusty ciąg, gdy powłoka nie zgłosiła katalogu.</value>
        Property DirectoryURI         : String Read fDirectory;
        /// <summary>Rewizja modelu zwiększana po zmianach widocznego stanu.</summary>
        /// <value>Licznik zmian modelu używany do unieważniania pamięci podręcznej renderera.</value>
        Property Revision             : Int64 Read fRevision;
    End;

Implementation

  Uses
    System.Math, System.StrUtils, Guake.Unicode;

  Function TTerminalBuffer.Blank : TTerminalCell;
    Begin
      Result                := fAttr;
      Result.Text           := ' ';
      Result.Continuation   := False;
      Result.EraseProtected := False;
    End;

  Procedure TTerminalBuffer.ClearLine(Var Line : TTerminalLine; First, Last : Integer);
    Var
      i : Integer;
    Begin
      For i     := Max(0, First) To Min(High(Line), Last) Do
        Line[i] := Blank;
    End;

/// <summary>Kasuje całe znaki przecięte zakresem z opcjonalną ochroną DECSCA.</summary>
/// <param name="Line">Wiersz przekazany przez referencję do wymazania wskazanego zakresu.</param>
/// <param name="First">Pierwsza kolumna domkniętego zakresu, liczona od zera.</param>
/// <param name="Last">Ostatnia kolumna domkniętego zakresu, liczona od zera.</param>
/// <param name="Selective">True zachowuje znaki chronione przez DECSCA.</param>

  Procedure TTerminalBuffer.EraseLine(Var Line : TTerminalLine; First, Last : Integer; Selective : Boolean);
    Var
      x, Start, Finish, i : Integer;
      KeepCharacter       : Boolean;
    Begin
      First := Max(0, First);
      Last  := Min(High(Line), Last);
      x     := First;
      While x <= Last Do
        Begin
          Start := x;
          While (Start > 0) And Line[Start].Continuation Do
            Dec(Start);
          Finish := Start;
          While (Finish < High(Line)) And Line[Finish + 1].Continuation Do
            Inc(Finish);
          KeepCharacter   := False;
          For i           := Start To Finish Do
            KeepCharacter := KeepCharacter Or Line[i].EraseProtected;
          If Not Selective Or Not KeepCharacter Then
            For i     := Start To Finish Do
              Line[i] := Blank;
          x           := Finish + 1;
        End;
    End;

/// <summary>Wstawia lub usuwa kolumny, naprawiając szerokie znaki i zachowując akapit.</summary>
/// <param name="Count">Liczba przesuwanych kolumn terminala, ograniczana do pozostałej części wiersza.</param>
/// <param name="Insert">True wstawia kolumny; False usuwa je i przesuwa resztę wiersza.</param>

  Procedure TTerminalBuffer.ShiftColumns(Count : Integer; Insert : Boolean);
    Var
      x       : Integer;
      Wrapped : Boolean;
    Begin
      Count := EnsureRange(Count, 0, fColumns - fX);
      If Count = 0 Then
        Exit;
      Wrapped := fScreen[fY][fColumns - 1].SoftWrapped;
      If Insert Then
        Begin
          If fScreen[fY][fX].Continuation Then
            EraseLine(fScreen[fY], fX, fX, False);
          If fScreen[fY][fColumns - Count].Continuation Then
            EraseLine(fScreen[fY], fColumns - Count, fColumns - Count, False);
          For x            := fColumns - 1 Downto fX + Count Do
            fScreen[fY][x] := fScreen[fY][x - Count];
          ClearLine(fScreen[fY], fX, fX + Count - 1);
        End
      Else
        Begin
          EraseLine(fScreen[fY], fX, fX + Count - 1, False);
          For x            := fX To fColumns - Count - 1 Do
            fScreen[fY][x] := fScreen[fY][x + Count];
          ClearLine(fScreen[fY], fColumns - Count, fColumns - 1);
        End;
      // Wrapping belongs to the physical row, not to the cell being shifted.
      For x := 0 To fColumns - 1 Do
        Begin
          fScreen[fY][x].SoftWrapped := False;
          fScreen[fY][x].WrapPadding := False;
        End;
      fScreen[fY][fColumns - 1].SoftWrapped := Wrapped;
    End;

  Procedure TTerminalBuffer.AllocateScreen(Var Screen : TTerminalScreen; Columns, Rows : Integer);
    Var
      y : Integer;
    Begin
      Screen := Nil;
      SetLength(Screen, Rows);
      For y := 0 To Rows - 1 Do
        Begin
          SetLength(Screen[y], Columns);
          ClearLine(Screen[y], 0, Columns - 1);
        End;
    End;

  Constructor TTerminalBuffer.Create(Columns, Rows, HistoryLimit : Integer);
    Begin
      Inherited Create;
      fHistory      := TList<TTerminalLine>.Create;
      fTitleStack   := TList<String>.Create;
      fSavedModes   := TDictionary<Integer, Boolean>.Create;
      fHistoryLimit := HistoryLimit;
      fColumns      := Columns;
      fRows         := Rows;
      If (Columns < 1) Or (Rows < 1) Then
        Raise EArgumentOutOfRangeException.Create('Terminal size');
      Reset;
    End;

  Destructor TTerminalBuffer.Destroy;
    Begin
      fSavedModes.Free;
      fTitleStack.Free;
      fHistory.Free;
      Inherited;
    End;

  Procedure TTerminalBuffer.Reset;
    Begin
      ResetTerminal(True);
    End;

/// <summary>Przywraca tryby; twardy reset usuwa także ekran, historię i stos tytułów.</summary>
/// <param name="HardReset">True usuwa również zawartość i historię; False zachowuje je przy resecie trybów.</param>

  Procedure TTerminalBuffer.ResetTerminal(HardReset : Boolean);
    Var
      i         : Integer;
      Alternate : Boolean;
    Begin
      fLastGraphic := 0;
      fSavedModes.Clear;
      If HardReset Then
        Begin
          fTitleStack.Clear;
          SetLength(fTabStops, fColumns);
          For i          := 0 To High(fTabStops) Do
            fTabStops[i] := (i > 0) And (i Mod 8 = 0);
          fX             := 0;
          fY             := 0;
          fPrimary       := Nil;
          fAlternate     := False;
          fWrapPending   := False;
        End;
      fHyperlink           := '';
      fAttr                := Default(TTerminalCell);
      fAttr.Foreground     := -1;
      fAttr.Background     := -2;
      fAttr.UnderlineColor := -1;
      For i                := 0 To High(fCharsets) Do
        fCharsets[i]       := 'B';
      fGL                  := 0;
      fCharsetSlot         := 0;
      fSingleShift         := -1;
      For Alternate        := False To True Do
        Begin
          fDECSaved[Alternate]             := Default(TTerminalSavedCursor);
          fDECSaved[Alternate].Attributes  := fAttr;
          fDECSaved[Alternate].Charsets    := fCharsets;
          fDECSaved[Alternate].AutoWrap    := True;
          fDECSaved[Alternate].SingleShift := -1;
        End;
      fTop               := 0;
      fBottom            := fRows - 1;
      fCursorVisible     := True;
      fCursorStyle       := 0;
      fApplicationCursor := False;
      fApplicationKeypad := False;
      fFocusReporting    := False;
      fNewLineMode       := False;
      fBracketedPaste    := False;
      fMouseMode         := 0;
      fMouseX10          := False;
      fMouseButtons      := False;
      fMouseButtonMotion := False;
      fMouseAnyMotion    := False;
      Inc(fMouseRevision);
      fSGRMouse        := False;
      fUtf8Mouse       := False;
      fUrxvtMouse      := False;
      fPixelMouse      := False;
      fAlternateScroll := True;
      fAutoWrap        := True;
      fOrigin          := False;
      fInsert          := False;
      fState           := vsGround;
      fSequence        := '';
      fSequenceInvalid := False;
      fRemaining       := 0;
      If HardReset Then
        Begin
          fHistory.Clear;
          AllocateScreen(fScreen, fColumns, fRows);
        End
      Else
        Begin
          fResponses := '';
          If fAlternate Then
            Begin
              fDECSaved[False].x           := fPrimaryX;
              fDECSaved[False].y           := fPrimaryY;
              fDECSaved[False].WrapPending := fPrimaryWrapPending;
            End;
          SaveCursorState;
        End;
      Inc(fRevision);
    End;

/// <summary>Wypełnia aktywny ekran komórkami E i zeruje pozycję oraz marginesy DECALN.</summary>

  Procedure TTerminalBuffer.ScreenAlignmentPattern;
    Var
      Cell : TTerminalCell;
      x, y : Integer;
    Begin
      fTop                := 0;
      fBottom             := fRows - 1;
      fOrigin             := False;
      fX                  := 0;
      fY                  := 0;
      fWrapPending        := False;
      Cell                := Default(TTerminalCell);
      Cell.Text           := 'E';
      Cell.Foreground     := -1;
      Cell.Background     := -2;
      Cell.UnderlineColor := -1;
      For y               := 0 To fRows - 1 Do
        For x             := 0 To fColumns - 1 Do
          fScreen[y][x]   := Cell;
    End;

  Procedure TTerminalBuffer.SetHistoryLimit(Value : Integer);
    Begin
      fHistoryLimit := Value;
      If Value >= 0 Then
        While fHistory.Count > Value Do
          fHistory.Delete(0);
    End;

/// <summary>Zamyka połączenie akapitu na granicy regionu lub historii.</summary>
/// <param name="Row">Wiersz ekranu liczony od zera; -1 wskazuje ostatni wiersz historii ekranu głównego.</param>

  Procedure TTerminalBuffer.BreakLineAfter(Row : Integer);
    Var
      Line : TTerminalLine;
    Begin
      If (Row >= 0) And (Row < fRows) Then
        Line := fScreen[Row]
      Else If (Row = -1) And Not fAlternate And (fHistory.Count > 0) Then
        Line := fHistory.Last
      Else
        Exit;
      If Length(Line) > 0 Then
        Begin
          Line[High(Line)].SoftWrapped := False;
          Line[High(Line)].WrapPadding := False;
        End;
    End;

  Procedure TTerminalBuffer.Scroll(Up : Boolean; Count : Integer);
    Var
      i, n, h, Amount : Integer;
      Line            : TTerminalLine;
    Begin
      h      := fBottom - fTop + 1;
      Amount := Min(Max(Count, 0), h);
      If Amount = 0 Then
        Exit;
      If Up And ((fTop > 0) Or (fBottom < fRows - 1)) Then
        Begin
          If fTop > 0 Then
            BreakLineAfter(fTop - 1);
          BreakLineAfter(fBottom);
        End;
      For n := 1 To Amount Do
        If Up Then
          Begin
            If Not fAlternate And (fTop = 0) And (fHistoryLimit <> 0) Then
              Begin
                fHistory.Add(Copy(fScreen[fTop]));
                If fHistoryLimit >= 0 Then
                  While fHistory.Count > fHistoryLimit Do
                    fHistory.Delete(0);
              End;
            Line             := fScreen[fTop];
            For i            := fTop To fBottom - 1 Do
              fScreen[i]     := fScreen[i + 1];
            fScreen[fBottom] := Line;
            ClearLine(fScreen[fBottom], 0, fColumns - 1);
          End
        Else
          Begin
            Line          := fScreen[fBottom];
            For i         := fBottom Downto fTop + 1 Do
              fScreen[i]  := fScreen[i - 1];
            fScreen[fTop] := Line;
            ClearLine(fScreen[fTop], 0, fColumns - 1);
          End;
      If Not Up Then
        Begin
          BreakLineAfter(fTop - 1);
          BreakLineAfter(fBottom);
        End;
    End;

  Procedure TTerminalBuffer.LineFeed;
    Begin
      If fNewLineMode Then
        fX         := 0;
      fWrapPending := False;
      If fY = fBottom Then
        Scroll(True, 1)
      Else
        fY := Min(fRows - 1, fY + 1);
    End;

  Function CodeText(Code : Cardinal) : String;
    Begin
      If Code <= $FFFF Then
        Result := Char(Code)
      Else
        Begin
          Dec(Code, $10000);
          Result := Char($D800 + (Code Shr 10)) + Char($DC00 + (Code And $3FF));
        End;
    End;

/// <summary>Mapuje znak GL przez G0–G3 i zużywa single shift.</summary>
/// <param name="Code">Punkt kodowy Unicode lub kod kontrolny przekazany do parsera.</param>
/// <returns>Punkt Unicode po mapowaniu; poza GL bez zmiany.</returns>

  Function TTerminalBuffer.TranslateGraphic(Code : Cardinal) : Cardinal;
    Const
      DECGraphics : String = ' ◆▒␉␌␍␊°±␤␋┘┐┌└┼⎺⎻─⎼⎽├┤┴┬│≤≥π≠£·';
    Var
      Slot : Integer;
    Begin
      Result := Code;
      Slot   := fGL;
      If fSingleShift >= 0 Then
        Slot       := fSingleShift;
      fSingleShift := -1;
      If (Code < $20) Or (Code > $7E) Then
        Exit;
      Case fCharsets[Slot] Of
        '0' :
          If Code >= $5F Then
            Result := Ord(DECGraphics[Code - $5F + 1]);
        'A' :
          If Code = Ord('#') Then
            Result := $A3;
      End;
    End;

/// <summary>Zapisuje pozycję, atrybuty, zestawy i tryby DEC bieżącego ekranu.</summary>

  Procedure TTerminalBuffer.SaveCursorState;
    Begin
      With fDECSaved[fAlternate] Do
        Begin
          x           := fX;
          y           := fY;
          Attributes  := fAttr;
          Charsets    := fCharsets;
          GL          := fGL;
          SingleShift := fSingleShift;
          Origin      := fOrigin;
          AutoWrap    := fAutoWrap;
          WrapPending := fWrapPending;
        End;
    End;

/// <summary>Przywraca stan DEC, ograniczając współrzędne do geometrii i marginesów.</summary>

  Procedure TTerminalBuffer.RestoreCursorState;
    Begin
      With fDECSaved[fAlternate] Do
        Begin
          fAttr        := Attributes;
          fCharsets    := Charsets;
          fGL          := GL;
          fSingleShift := SingleShift;
          fOrigin      := Origin;
          fAutoWrap    := AutoWrap;
          fX           := EnsureRange(x, 0, fColumns - 1);
          If fOrigin Then
            fY := EnsureRange(y, fTop, fBottom)
          Else
            fY         := EnsureRange(y, 0, fRows - 1);
          fWrapPending := WrapPending And fAutoWrap And (fX = fColumns - 1);
        End;
    End;

  Procedure TTerminalBuffer.PutCode(Code : Cardinal);
    Var
      w, Previous, OldWidth, NewWidth : Integer;
      Next                            : String;
      Unmapped                        : Cardinal;
      Wrapped                         : Boolean;
    Begin
      Unmapped := Code;
      Code     := TranslateGraphic(Code);
      Next     := CodeText(Code);
      Previous := fX - 1;
      If fWrapPending Then
        Previous := fX;
      If (Previous >= 0) And fScreen[fY][Previous].Continuation Then
        Dec(Previous);
      If (Previous >= 0) And JoinsGrapheme(fScreen[fY][Previous].Text, Next) Then
        Begin
          OldWidth := 1;
          If (Previous + 1 < fColumns) And fScreen[fY][Previous + 1].Continuation Then
            OldWidth                 := 2;
          fScreen[fY][Previous].Text := fScreen[fY][Previous].Text + Next;
          NewWidth                   := Min(GraphemeWidth(fScreen[fY][Previous].Text), fColumns - Previous);
          If NewWidth > OldWidth Then
            Begin
              Wrapped := fScreen[fY][fColumns - 1].SoftWrapped;
              If (Previous + 2 < fColumns) And fScreen[fY][Previous + 2].Continuation Then
                fScreen[fY][Previous + 2]              := Blank;
              fScreen[fY][Previous + 1]                := Blank;
              fScreen[fY][Previous + 1].Text           := '';
              fScreen[fY][Previous + 1].Continuation   := True;
              fScreen[fY][Previous + 1].EraseProtected := fScreen[fY][Previous].EraseProtected;
              fScreen[fY][fColumns - 1].SoftWrapped    := Wrapped;
              If Not fWrapPending Then
                Begin
                  Inc(fX);
                  If fX >= fColumns Then
                    Begin
                      fX           := fColumns - 1;
                      fWrapPending := fAutoWrap;
                    End;
                End;
            End;
          Exit;
        End;
      fLastGraphic := Unmapped;
      w            := GraphemeWidth(Next);
      If w > fColumns Then
        w := 1;
      If fWrapPending Or ((w = 2) And (fX = fColumns - 1)) Then
        If fAutoWrap Then
          Begin
            fScreen[fY][fColumns - 1].SoftWrapped := True;
            If (w = 2) And (fX = fColumns - 1) And Not fWrapPending Then
              fScreen[fY][fColumns - 1].WrapPadding := True;
            fX                                      := 0;
            LineFeed;
          End
        Else
          fX       := fColumns - w;
      fWrapPending := False;
      Wrapped      := fScreen[fY][fColumns - 1].SoftWrapped;
      If fInsert Then
        ShiftColumns(w, True);
      If fScreen[fY][fX].Continuation And (fX > 0) Then
        fScreen[fY][fX - 1] := Blank;
      If (fX + w < fColumns) And fScreen[fY][fX + w].Continuation Then
        fScreen[fY][fX + w]        := Blank;
      fScreen[fY][fX]              := fAttr;
      fScreen[fY][fX].Text         := CodeText(Code);
      fScreen[fY][fX].Hyperlink    := fHyperlink;
      fScreen[fY][fX].Continuation := False;
      If (w = 2) And (fX + 1 < fColumns) Then
        Begin
          fScreen[fY][fX + 1]              := fAttr;
          fScreen[fY][fX + 1].Text         := '';
          fScreen[fY][fX + 1].Continuation := True;
        End;
      fScreen[fY][fColumns - 1].SoftWrapped := Wrapped;
      Inc(fX, w);
      If fX >= fColumns Then
        Begin
          fX           := fColumns - 1;
          fWrapPending := fAutoWrap;
        End;
    End;

/// <summary>Przełącza bufory z zachowaniem pozycji i oczekującego zawinięcia.</summary>
/// <param name="Alternate">True wybiera ekran alternatywny; False ekran główny.</param>
/// <param name="SaveCursor">True zapisuje lub odtwarza stan kursora podczas przełączenia ekranów.</param>

  Procedure TTerminalBuffer.SwitchScreen(Alternate, SaveCursor : Boolean);
    Begin
      If Alternate = fAlternate Then
        Exit;
      If Alternate Then
        Begin
          If SaveCursor Then
            SaveCursorState;
          fPrimary            := fScreen;
          fPrimaryWrapPending := fWrapPending;
          fPrimaryX           := fX;
          fPrimaryY           := fY;
          AllocateScreen(fScreen, fColumns, fRows);
          fX := 0;
          fY := 0;
        End
      Else
        Begin
          fScreen  := fPrimary;
          fPrimary := Nil;
          fX       := EnsureRange(fPrimaryX, 0, fColumns - 1);
          fY       := EnsureRange(fPrimaryY, 0, fRows - 1);
        End;
      fAlternate   := Alternate;
      fTop         := 0;
      fBottom      := fRows - 1;
      fWrapPending := Not Alternate And fPrimaryWrapPending;
      If Not Alternate And SaveCursor Then
        RestoreCursorState;
    End;

  Procedure TTerminalBuffer.ExecuteOSC;
    Var
      P              : Integer;
      Command, Value : String;
    Begin
      P := Pos(';', fSequence);
      If P = 0 Then
        Exit;
      Command := Copy(fSequence, 1, P - 1);
      Value   := Copy(fSequence, P + 1, MaxInt);
      If (Command = '0') Or (Command = '2') Then
        fTitle := Value
      Else If Command = '7' Then
        fDirectory := Value
      Else If Command = '8' Then
        Begin
          P := Pos(';', Value);
          If P > 0 Then
            fHyperlink := Copy(Value, P + 1, MaxInt);
        End;
    End;

/// <summary>Buduje kanoniczny zapis obsługiwanych atrybutów dla DECRQSS.</summary>
/// <returns>Lista parametrów bieżących atrybutów i kolorów.</returns>

  Function TTerminalBuffer.SGRState : String;

      Procedure Add(Const Value : String);
        Begin
          Result := Result + ';' + Value;
        End;

      Procedure Color(Code, Value : Integer);
        Begin
          If Value < 0 Then
            Exit;
          If (Value And $01000000) <> 0 Then
            Add(Format('%d;2;%d;%d;%d', [Code, Value And 255, (Value Shr 8) And 255, (Value Shr 16) And 255]))
          Else
            Add(Format('%d;5;%d', [Code, Value]));
        End;

    Begin
      Result := '0';
      If fAttr.Bold Then
        Add('1');
      If fAttr.Faint Then
        Add('2');
      If fAttr.Italic Then
        Add('3');
      If fAttr.Underline Then
        If fAttr.UnderlineStyle <= 1 Then
          Add('4')
        Else
          Add('4:' + IntToStr(fAttr.UnderlineStyle));
      If fAttr.Blink Then
        Add('5');
      If fAttr.Inverse Then
        Add('7');
      If fAttr.Conceal Then
        Add('8');
      If fAttr.Strike Then
        Add('9');
      If fAttr.Overline Then
        Add('53');
      Color(38, fAttr.Foreground);
      Color(48, fAttr.Background);
      Color(58, fAttr.UnderlineColor);
    End;

/// <summary>Odpowiada na DECRQSS, zwracając raport negatywny dla nieznanego identyfikatora.</summary>

  Procedure TTerminalBuffer.ExecuteDCS;
    Var
      Request, Reply : String;
    Begin
      If Copy(fSequence, 1, 2) <> '$q' Then
        Exit;
      Request := Copy(fSequence, 3, MaxInt);
      If Request = 'm' Then
        Reply := SGRState + 'm'
      Else If Request = #34'q' Then
        Reply := IntToStr(Ord(fAttr.EraseProtected)) + #34'q'
      Else If Request = ' q' Then
        Reply := IntToStr(fCursorStyle) + ' q'
      Else If Request = 's' Then
        Reply := Format('1;%ds', [fColumns])
      Else If Request = 'r' Then
        Reply := Format('%d;%dr', [fTop + 1, fBottom + 1])
      Else
        Begin
          fResponses := fResponses + #27'P0$r'#27'\';
          Exit;
        End;
      fResponses := fResponses + #27'P1$r' + Reply + #27'\';
    End;

/// <summary>Przesuwa kursor między przystankami bez drukowania i przekraczania krawędzi.</summary>
/// <param name="Count">Liczba przystanków tabulacji do przejścia.</param>
/// <param name="ForwardTab">True przesuwa do następnych przystanków; False do poprzednich.</param>

  Procedure TTerminalBuffer.MoveTab(Count : Integer; ForwardTab : Boolean);
    Var
      Step, i : Integer;
    Begin
      // A forward tab cannot advance a cursor already awaiting autowrap.
      If ForwardTab And fWrapPending Then
        Exit;
      If ForwardTab Then
        Step := 1
      Else
        Step := -1;
      For i  := 1 To Min(Count, fColumns) Do
        Begin
          Repeat
            fX := EnsureRange(fX + Step, 0, fColumns - 1);
          Until(fX = 0) Or (fX = fColumns - 1) Or fTabStops[fX];
        End;
      fWrapPending := False;
    End;

/// <summary>Odczytuje stan zaimplementowanego trybu dla DECRQM.</summary>
/// <param name="Mode">Numer badanego trybu ANSI albo DEC, zależnie od PrivateMode.</param>
/// <param name="PrivateMode">True oznacza prywatny wariant sekwencji DEC.</param>
/// <returns>1 dla ustawionego, 2 dla wyzerowanego, 0 dla nieobsługiwanego.</returns>

  Function TTerminalBuffer.ModeStatus(Mode : Integer; PrivateMode : Boolean) : Integer;
    Var
      Enabled : Boolean;
    Begin
      Result := 0;
      If PrivateMode Then
        Case Mode Of
          1              : Enabled := fApplicationCursor;
          6              : Enabled := fOrigin;
          7              : Enabled := fAutoWrap;
          25             : Enabled := fCursorVisible;
          47, 1047, 1049 : Enabled := fAlternate;
          9              : Enabled := fMouseX10;
          1000           : Enabled := fMouseButtons;
          1002           : Enabled := fMouseButtonMotion;
          1003           : Enabled := fMouseAnyMotion;
          66             : Enabled := fApplicationKeypad;
          1004           : Enabled := fFocusReporting;
          1005           : Enabled := fUtf8Mouse;
          1006           : Enabled := fSGRMouse;
          1015           : Enabled := fUrxvtMouse;
          1016           : Enabled := fPixelMouse;
          1007           : Enabled := fAlternateScroll;
          2004           : Enabled := fBracketedPaste;
        Else Exit;
        End
      Else
        Case Mode Of
          4  : Enabled := fInsert;
          20 : Enabled := fNewLineMode;
        Else Exit;
        End;
      Result := 2 - Ord(Enabled);
    End;

/// <summary>Stosuje DECSET, DECRST i odtworzenie trybu przez wspólne skutki uboczne.</summary>
/// <param name="Mode">Numer prywatnego trybu DECSET lub DECRST.</param>
/// <param name="Enabled">True włącza wskazaną funkcję; False ją wyłącza.</param>

  Procedure TTerminalBuffer.ApplyPrivateMode(Mode : Integer; Enabled : Boolean);
    Begin
      Case Mode Of
        1 :
          fApplicationCursor := Enabled;
        6 :
          Begin
            fOrigin := Enabled;
            fX      := 0;
            If fOrigin Then
              fY := fTop
            Else
              fY         := 0;
            fWrapPending := False;
          End;
        7 :
          fAutoWrap := Enabled;
        25 :
          fCursorVisible := Enabled;
        66 :
          fApplicationKeypad := Enabled;
        1048 :
          If Enabled Then
            SaveCursorState
          Else
            RestoreCursorState;
        47, 1047, 1049 :
          SwitchScreen(Enabled, Mode = 1049);
        9, 1000, 1002, 1003 :
          Begin
            Inc(fMouseRevision);
            Case Mode Of
              9    : fMouseX10 := Enabled;
              1000 : fMouseButtons := Enabled;
              1002 : fMouseButtonMotion := Enabled;
              1003 : fMouseAnyMotion := Enabled;
            End;
            If fMouseAnyMotion Then
              fMouseMode := 1003
            Else If fMouseButtonMotion Then
              fMouseMode := 1002
            Else If fMouseButtons Then
              fMouseMode := 1000
            Else If fMouseX10 Then
              fMouseMode := 9
            Else
              fMouseMode := 0;
          End;
        1004 :
          fFocusReporting := Enabled;
        1005 :
          Begin
            Inc(fMouseRevision);
            fUtf8Mouse := Enabled;
          End;
        1006 :
          Begin
            Inc(fMouseRevision);
            fSGRMouse := Enabled;
          End;
        1007 :
          fAlternateScroll := Enabled;
        1015 :
          Begin
            Inc(fMouseRevision);
            fUrxvtMouse := Enabled;
          End;
        1016 :
          Begin
            Inc(fMouseRevision);
            fPixelMouse := Enabled;
          End;
        2004 :
          fBracketedPaste := Enabled;
      End;
    End;

/// <summary>Wykonuje rozpoznane CSI, odrzucając nieobsługiwane prefiksy i podparametry.</summary>
/// <param name="Final">Znak końcowy rozpoznanej sekwencji sterującej.</param>

  Procedure TTerminalBuffer.ExecuteCSI(Final : Char);
    Var
      Parts                              : TArray<String>;
      Params                             : TArray<Integer>;
      PrivateMode                        : Boolean;
      SecondaryDA, TertiaryDA, ModeQuery : Boolean;
      SavedValue                         : Boolean;
      Wrapped                            : Boolean;
      LastGraphic                        : Cardinal;
      Prefix                             : String;
      i, n, a, b, x, y, OldTop           : Integer;

      Function P(Index, Default : Integer) : Integer;
        Begin
          If (Index >= Length(Params)) Or (Params[Index] = 0) Then
            Result := Default
          Else
            Result := Params[Index];
        End;

      Procedure MoveCursor(NewX, NewY : Integer);
        Begin
          fX := EnsureRange(NewX, 0, fColumns - 1);
          If fOrigin Then
            fY := EnsureRange(NewY, fTop, fBottom)
          Else
            fY := EnsureRange(NewY, 0, fRows - 1);
        End;

    /// <summary>Przesuwa kursor pionowo z uwzględnieniem regionu i krawędzi ekranu.</summary>
    /// <param name="Up">True przewija region w górę; False w dół.</param>
    /// <param name="CarriageReturn">True dodatkowo przesuwa kursor do początku wiersza.</param>

      Procedure MoveVertical(Up, CarriageReturn : Boolean);
        Var
          Limit, NewY, NewX : Integer;
        Begin
          NewX := fX;
          If CarriageReturn Then
            NewX := 0;
          If Up Then
            Begin
              Limit := 0;
              If fY >= fTop Then
                Limit := fTop;
              NewY    := Max(Limit, fY - Min(n, fRows));
            End
          Else
            Begin
              Limit := fRows - 1;
              If fY <= fBottom Then
                Limit := fBottom;
              NewY    := Min(Limit, fY + Min(n, fRows));
            End;
          MoveCursor(NewX, NewY);
        End;

    Begin
      LastGraphic  := fLastGraphic;
      fLastGraphic := 0;
      If (Final = 'p') And (fSequence = '!') Then
        Begin
          ResetTerminal(False);
          Exit;
        End;
      If (Final = 'q') And (Copy(fSequence, Length(fSequence), 1) = #34) Then
        Begin
          Prefix := Copy(fSequence, 1, Length(fSequence) - 1);
          For i  := 1 To Length(Prefix) Do
            If Not CharInSet(Prefix[i], ['0'..'9']) Then
              Exit;
          If Prefix = '' Then
            n := 0
          Else If Not TryStrToInt(Prefix, n) Then
            Exit;
          Case n Of
            0, 2 : fAttr.EraseProtected := False;
            1    : fAttr.EraseProtected := True;
          End;
          Exit;
        End;
      If (Final = 'q') And (Copy(fSequence, Length(fSequence), 1) = ' ') Then
        Begin
          Prefix := Copy(fSequence, 1, Length(fSequence) - 1);
          For i  := 1 To Length(Prefix) Do
            If Not CharInSet(Prefix[i], ['0'..'9']) Then
              Exit;
          If Prefix = '' Then
            n := 0
          Else If Not TryStrToInt(Prefix, n) Then
            Exit;
          If (n >= 0) And (n <= 6) Then
            fCursorStyle := n;
          Exit;
        End;
      ModeQuery := (Final = 'p') And (Copy(fSequence, Length(fSequence), 1) = '$');
      If ModeQuery Then
        Delete(fSequence, Length(fSequence), 1);
      SecondaryDA := Copy(fSequence, 1, 1) = '>';
      TertiaryDA  := Copy(fSequence, 1, 1) = '=';
      If SecondaryDA Or TertiaryDA Then
        Begin
          If Final <> 'c' Then
            Exit;
          Delete(fSequence, 1, 1);
        End;
      PrivateMode := Copy(fSequence, 1, 1) = '?';
      If PrivateMode Then
        Begin
          If Not ModeQuery And Not CharInSet(Final, ['h', 'l', 'n', 'W', 's', 'r', 'J', 'K']) Then
            Exit;
          Delete(fSequence, 1, 1);
        End;
      For i := 1 To Length(fSequence) Do
        If Not CharInSet(fSequence[i], ['0'..'9', ';', ':']) Then
          Exit;
      If (Pos(':', fSequence) > 0) And (Final <> 'm') Then
        Exit;
      If Final = 'm' Then
        Begin
          ExecuteSGR;
          Exit;
        End;
      Parts := fSequence.Split([';']);
      SetLength(Params, Max(1, Length(Parts)));
      For i := 0 To High(Parts) Do
        If Parts[i] = '' Then
          Params[i] := 0
        Else If Not TryStrToInt(Parts[i], Params[i]) Then
          Exit;
      If (Final = 'x') And Not PrivateMode Then
        Begin
          // DECREQTPARM: fixed emulated parameters, not a measurement of ConPTY throughput.
          If Length(Params) = 1 Then
            Case Params[0] Of
              0 : fResponses := fResponses + #27 + '[2;1;1;120;120;1;0x';
              1 : fResponses := fResponses + #27 + '[3;1;1;120;120;1;0x';
            End;
          Exit;
        End;
      If PrivateMode And CharInSet(Final, ['J', 'K']) And
      ((Length(Params) <> 1) Or (Params[0] < 0) Or (Params[0] > 2)) Then
        Exit;
      If PrivateMode And CharInSet(Final, ['s', 'r']) Then
        Begin
          For i := 0 To High(Params) Do
            Case Params[i] Of
              1, 6, 7, 9, 25, 66, 1000, 1002, 1003, 1004, 1005, 1006, 1007, 1015, 1016, 2004 :
                If Final = 's' Then
                  fSavedModes.AddOrSetValue(Params[i], ModeStatus(Params[i], True) = 1)
                Else If fSavedModes.TryGetValue(Params[i], SavedValue) Then
                  ApplyPrivateMode(Params[i], SavedValue);
            End;
          Exit;
        End;
      If ModeQuery Then
        Begin
          Prefix := '';
          If PrivateMode Then
            Prefix     := '?';
          For i        := 0 To High(Params) Do
            fResponses := fResponses + Format(#27'[%s%d;%d$y', [Prefix, Params[i], ModeStatus(Params[i], PrivateMode)]);
          Exit;
        End;
      If SecondaryDA Or TertiaryDA Then
        Begin
          If (Length(Params) = 1) And (Params[0] = 0) Then
            If TertiaryDA Then
            // DECRPTUI: stable four-byte port identifier "~GKW", encoded as eight hexadecimal digits.
              fResponses := fResponses + #27 + 'P!|7E474B57' + #27 + Chr(92)
            Else
              fResponses := fResponses + #27'[>0;0;0c';
          Exit;
        End;
      If Not CharInSet(Final, ['m', 'h', 'l', 's', 'u', 'n', 'c', 't', 'b', 'L', 'M', 'I']) And
      Not((Final = 'K') And Not PrivateMode And (P(0, 0) = 0)) And
      Not((Final = 'W') And Not PrivateMode) Then
        fWrapPending := False;
      n              := Min(P(0, 1), Max(fColumns, fRows));
      Case Final Of
        'b' :
          If (LastGraphic <> 0) And (Length(Params) = 1) Then
            Begin
              // VTE limits repetitions to the remaining column count, not the requested integer.
              n     := Min(P(0, 1), fColumns - fX - Ord(fWrapPending));
              For i := 1 To n Do
                PutCode(LastGraphic);
              // REP is itself a command: another REP needs a new graphic character first.
              fLastGraphic := 0;
            End;
        'W' :
          If PrivateMode And (P(0, 0) = 5) Then
            For x          := 0 To High(fTabStops) Do
              fTabStops[x] := (x > 0) And (x Mod 8 = 0)
          Else If Not PrivateMode Then
          // CTC uses the visible cursor column without changing deferred wrap.
            Case P(0, 0) Of
              0 :
                fTabStops[fX] := True;
              2 :
                fTabStops[fX] := False;
              4, 5 :
                For x          := 0 To High(fTabStops) Do
                  fTabStops[x] := False;
            End;
        'I' :
          If Not PrivateMode Then
            MoveTab(P(0, 1), True);
        'Z' :
          If Not PrivateMode Then
            MoveTab(P(0, 1), False);
        'g' :
          If Not PrivateMode Then
            Case P(0, 0) Of
              0 :
                fTabStops[fX] := False;
              3 :
                For x          := 0 To High(fTabStops) Do
                  fTabStops[x] := False;
            End;
        'A' :
          MoveVertical(True, False);
        'B', 'e' :
          MoveVertical(False, False);
        'C', 'a' :
          MoveCursor(fX + n, fY);
        'D' :
          MoveCursor(fX - n, fY);
        'E' :
          MoveVertical(False, True);
        'F' :
          MoveVertical(True, True);
        'G', '`' :
          MoveCursor(P(0, 1) - 1, fY);
        'd' :
          MoveCursor(fX, P(0, 1) - 1 + IfThen(fOrigin, fTop, 0));
        'H', 'f' :
          MoveCursor(P(1, 1) - 1, P(0, 1) - 1 + IfThen(fOrigin, fTop, 0));
        'J' :
          Case P(0, 0) Of
            0 :
              Begin
                EraseLine(fScreen[fY], fX, fColumns - 1, PrivateMode);
                For y := fY + 1 To fRows - 1 Do
                  EraseLine(fScreen[y], 0, fColumns - 1, PrivateMode);
              End;
            1 :
              Begin
                // Ordinary ED above breaks the paragraph joining history to the cleared screen.
                If Not PrivateMode Then
                  BreakLineAfter( -1);
                For y := 0 To fY - 1 Do
                  EraseLine(fScreen[y], 0, fColumns - 1, PrivateMode);
                EraseLine(fScreen[fY], 0, fX, PrivateMode);
              End;
            2 :
              For y := 0 To fRows - 1 Do
                EraseLine(fScreen[y], 0, fColumns - 1, PrivateMode);
            3 :
              If Not PrivateMode Then
                fHistory.Clear;
          End;
        'K' :
          Case P(0, 0) Of
            0 :
              Begin
                // VTE keeps the logical cursor beyond a full row for ordinary EL 0.
                EraseLine(fScreen[fY], fX + Ord(fWrapPending), fColumns - 1, PrivateMode);
                If Not PrivateMode Then
                  BreakLineAfter(fY);
              End;
            1 :
              EraseLine(fScreen[fY], 0, fX, PrivateMode);
            2 :
              EraseLine(fScreen[fY], 0, fColumns - 1, PrivateMode);
          End;
        '@' :
          ShiftColumns(n, True);
        'P' :
          ShiftColumns(n, False);
        'X' :
          Begin
            // ECH replaces characters, not the logical paragraph boundary of the row.
            Wrapped := fScreen[fY][fColumns - 1].SoftWrapped;
            EraseLine(fScreen[fY], fX, fX + n - 1, False);
            fScreen[fY][fColumns - 1].SoftWrapped := Wrapped;
          End;
        'L', 'M' :
          If (fY >= fTop) And (fY <= fBottom) Then
            Begin
              // IL/DL return the carriage only when they operate inside the region.
              fX           := 0;
              fWrapPending := False;
              OldTop       := fTop;
              fTop         := fY;
              Scroll(Final = 'M', n);
              fTop := OldTop;
            End;
        'S' :
          Scroll(True, n);
        'T' :
          Scroll(False, n);
        'r' :
          Begin
            a := P(0, 1) - 1;
            b := P(1, fRows) - 1;
            If (a >= 0) And (b < fRows) And (a < b) Then
              Begin
                fTop    := a;
                fBottom := b;
                MoveCursor(0, IfThen(fOrigin, fTop, 0));
              End;
          End;
        's' :
          SaveCursorState;
        'u' :
          RestoreCursorState;
        'h', 'l' :
          For i := 0 To High(Params) Do
            If PrivateMode Then
              ApplyPrivateMode(Params[i], Final = 'h')
            Else If Params[i] = 4 Then
              fInsert := Final = 'h'
            Else If Params[i] = 20 Then
              fNewLineMode := Final = 'h';
        'n' :
          If P(0, 0) = 6 Then
            Begin
              a := fY + 1;
              If fOrigin Then
                Dec(a, fTop);
              If PrivateMode Then
                fResponses := fResponses + Format(#27'[?%d;%d;1R', [a, fX + 1])
              Else
                fResponses := fResponses + Format(#27'[%d;%dR', [a, fX + 1]);
            End
          Else If (P(0, 0) = 5) And Not PrivateMode Then
            fResponses := fResponses + #27'[0n'
          Else If PrivateMode And (Length(Params) = 1) Then
            Case Params[0] Of
              // Report absent or unsupported DEC facilities without advertising them as available.
              15 :
                fResponses := fResponses + #27 + '[?13n';
              25 :
                fResponses := fResponses + #27 + '[?21n';
              55 :
                fResponses := fResponses + #27 + '[?53n';
              56 :
                fResponses := fResponses + #27 + '[?57;0n';
            End;
        'c' :
          If (Length(Params) = 1) And (Params[0] = 0) Then
            fResponses := fResponses + #27'[?1;2c';
        't' :
          If (Length(Params) = 1) And (Params[0] = 18) Then
            fResponses := fResponses + Format(#27'[8;%d;%dt', [fRows, fColumns])
          Else If (Length(Params) = 1) And (Params[0] = 20) Then
          // VTE reports an empty title rather than reflecting OSC-controlled content into input.
            fResponses := fResponses + #27 + ']L' + #27 + Chr(92)
          Else If (Length(Params) = 1) And (Params[0] = 21) Then
            fResponses := fResponses + #27 + ']l' + #27 + Chr(92)
          Else If (Length(Params) <= 2) And ((P(1, 0) = 0) Or (P(1, 0) = 2)) Then
            Case P(0, 0) Of
              22 :
                Begin
                  // A bounded per-terminal LIFO; icon labels and indexed slots are not implemented.
                  If fTitleStack.Count = 64 Then
                    fTitleStack.Delete(0);
                  fTitleStack.Add(fTitle);
                End;
              23 :
                If fTitleStack.Count > 0 Then
                  Begin
                    fTitle := fTitleStack.Last;
                    fTitleStack.Delete(fTitleStack.Count - 1);
                  End;
            End;
      End;
    End;

/// <summary>Zmienia atrybuty przyszłych komórek z zachowaniem grup parametrów.</summary>

  Procedure TTerminalBuffer.ExecuteSGR;
    Var
      SavedProtection                          : Boolean;
      Parts, Sub                               : TArray<String>;
      i, a, Mode, Color, r, g, b, First, Count : Integer;
      Values                                   : TArray<String>;

      Function Number(Const Value : String) : Integer;
        Begin
          Result := -1;
          If Value <> '' Then
            If Not TryStrToInt(Value, Result) Then
              Result := -1;
        End;

      Function Channel(Index : Integer) : Integer;
        Begin
          Result := -1;
          If Index < Length(Values) Then
            Result := Number(Values[Index]);
        End;

    Begin
      Parts := fSequence.Split([';']);
      If Length(Parts) = 0 Then
        Parts := TArray<String>.Create('');
      i       := 0;
      While i < Length(Parts) Do
        Begin
          Sub := Parts[i].Split([':']);
          If Parts[i] = '' Then
            a := 0
          Else
            a := Number(Sub[0]);
          Case a Of
            0 :
              Begin
                SavedProtection      := fAttr.EraseProtected;
                fAttr                := Default(TTerminalCell);
                fAttr.EraseProtected := SavedProtection;
                fAttr.Foreground     := -1;
                fAttr.Background     := -2;
                fAttr.UnderlineColor := -1;
              End;
            1 :
              fAttr.Bold := True;
            3 :
              fAttr.Italic := True;
            2 :
              fAttr.Faint := True;
            4 :
              Begin
                Mode := 1;
                If (Length(Sub) > 1) And (Sub[1] <> '') Then
                  Mode := Number(Sub[1]);
                If (Mode >= 0) And (Mode <= 5) Then
                  Begin
                    fAttr.Underline      := Mode <> 0;
                    fAttr.UnderlineStyle := Mode;
                  End;
              End;
            21 :
              Begin
                fAttr.Underline      := True;
                fAttr.UnderlineStyle := 2;
              End;
            5, 6 :
              fAttr.Blink := True;
            25 :
              fAttr.Blink := False;
            8 :
              fAttr.Conceal := True;
            9 :
              fAttr.Strike := True;
            28 :
              fAttr.Conceal := False;
            29 :
              fAttr.Strike := False;
            53 :
              fAttr.Overline := True;
            55 :
              fAttr.Overline := False;
            59 :
              fAttr.UnderlineColor := -1;
            7 :
              fAttr.Inverse := True;
            22 :
              Begin
                fAttr.Bold  := False;
                fAttr.Faint := False;
              End;
            23 :
              fAttr.Italic := False;
            24 :
              Begin
                fAttr.Underline      := False;
                fAttr.UnderlineStyle := 0;
              End;
            27 :
              fAttr.Inverse := False;
            30..37 :
              fAttr.Foreground := a - 30;
            40..47 :
              fAttr.Background := a - 40;
            90..97 :
              fAttr.Foreground := a - 90 + 8;
            100..107 :
              fAttr.Background := a - 100 + 8;
            39 :
              fAttr.Foreground := -1;
            49 :
              fAttr.Background := -2;
            38, 48, 58 :
              Begin
                Color := -1;
                If Length(Sub) > 1 Then
                  Begin
                    Values := Sub;
                    Mode   := Number(Sub[1]);
                    First  := 2;
                    If (Mode = 2) And (Length(Sub) > 5) Then
                      Begin
                        Inc(First);
                        If Sub[2] <> '' Then
                          Mode := -1;
                      End;
                  End
                Else
                  Begin
                    Values := Parts;
                    Inc(i);
                    Mode  := Channel(i);
                    First := i + 1;
                    Count := 0;
                    If Mode = 2 Then
                      Count := 3
                    Else If Mode = 5 Then
                      Count := 1;
                    Inc(i, Count);
                  End;
                If Mode = 5 Then
                  Begin
                    r := Channel(First);
                    If (r >= 0) And (r <= 255) Then
                      Color := r;
                  End
                Else If Mode = 2 Then
                  Begin
                    r := Channel(First);
                    g := Channel(First + 1);
                    b := Channel(First + 2);
                    If (r >= 0) And (r <= 255) And (g >= 0) And (g <= 255) And (b >= 0) And (b <= 255) Then
                      Color := $01000000 Or r Or (g Shl 8) Or (b Shl 16);
                  End;
                If Color <> -1 Then
                  If a = 38 Then
                    fAttr.Foreground := Color
                  Else If a = 48 Then
                    fAttr.Background := Color
                  Else
                    fAttr.UnderlineColor := Color;
              End;
          End;
          Inc(i);
        End;
    End;

/// <summary>Wykonuje C0 bez kończenia otaczającej sekwencji.</summary>
/// <param name="Code">Punkt kodowy Unicode lub kod kontrolny przekazany do parsera.</param>

  Procedure TTerminalBuffer.ExecuteControl(Code : Cardinal);
    Begin
      If (Code >= 7) And (Code <= 15) Then
        fLastGraphic := 0;
      Case Code Of
        7 :
          Inc(fBellCount);
        8 :
          Begin
            fX           := Max(0, fX - 1);
            fWrapPending := False;
          End;
        9 :
          MoveTab(1, True);
        10, 11, 12 :
          LineFeed;
        13 :
          Begin
            fX           := 0;
            fWrapPending := False;
          End;
        14 :
          fGL := 1;
        15 :
          fGL := 0;
      End;
    End;

/// <summary>Przetwarza punkt kodowy według stanu parsera VT.</summary>
/// <param name="Code">Punkt kodowy Unicode lub kod kontrolny przekazany do parsera.</param>

  Procedure TTerminalBuffer.ProcessCode(Code : Cardinal);
    Begin
      If Code = $1B Then
        Begin
          Case fState Of
            vsOSC    : fState := vsOSCEscape;
            vsDCS    : fState := vsDCSEscape;
            vsIgnore : fState := vsIgnoreEscape;
          Else fState := vsEscape;
          End;
          Exit;
        End;
      If (Code = 24) Or (Code = 26) Then
        Begin
          fState           := vsGround;
          fSequence        := '';
          fSequenceInvalid := False;
          Exit;
        End;
      If Code = 127 Then
        Exit;
      If (Code < 32) And (fState In [vsGround, vsEscape, vsCSI, vsCharset, vsEscapeIntermediate]) Then
        Begin
          ExecuteControl(Code);
          Exit;
        End;
      Case fState Of
        vsGround :
          If Code >= 32 Then
            PutCode(Code);
        vsEscape :
          Begin
            fState := vsGround;
            Case Code Of
              Ord('[') :
                Begin
                  fSequence        := '';
                  fSequenceInvalid := False;
                  fState           := vsCSI;
                End;
              Ord(']') :
                Begin
                  fSequence        := '';
                  fSequenceInvalid := False;
                  fState           := vsOSC;
                End;
              Ord('P') :
                Begin
                  fSequence        := '';
                  fSequenceInvalid := False;
                  fState           := vsDCS;
                End;
              Ord('^'), Ord('_'), Ord('X') :
                fState := vsIgnore;
              Ord('=') :
                fApplicationKeypad := True;
              Ord('>') :
                fApplicationKeypad := False;
              Ord('('), Ord(')'), Ord('*'), Ord('+') :
                Begin
                  fCharsetSlot := Code - Ord('(');
                  fSequence    := '';
                  fState       := vsCharset;
                End;
              Ord('N') :
                fSingleShift := 2;
              Ord('O') :
                fSingleShift := 3;
              Ord('n') :
                fGL := 2;
              Ord('o') :
                fGL := 3;
              Ord('7') :
                SaveCursorState;
              Ord('8') :
                RestoreCursorState;
              Ord('H') :
                fTabStops[fX] := True;
              Ord('D') :
                LineFeed;
              Ord('E') :
                Begin
                  fX := 0;
                  LineFeed;
                End;
              Ord('M') :
                Begin
                  // RI is explicit cursor motion, even when it scrolls at the top margin.
                  fWrapPending := False;
                  If fY = fTop Then
                    Scroll(False, 1)
                  Else
                    fY := Max(0, fY - 1);
                End;
              Ord('c') :
                Reset;
              Ord('Z') :
                fResponses := fResponses + #27'[?1;2c';
            End;
            If (Code >= $20) And (Code <= $2F) And ((Code < Ord('(')) Or (Code > Ord('+'))) Then
              Begin
                fSequence        := Char(Code);
                fSequenceInvalid := False;
                fState           := vsEscapeIntermediate;
              End;
            If fState = vsGround Then
              fLastGraphic := 0;
          End;
        vsCSI :
          If (Code >= $40) And (Code <= $7E) Then
            Begin
              If Not fSequenceInvalid Then
                ExecuteCSI(Char(Code));
              fLastGraphic := 0;
              fState       := vsGround;
            End
          Else If (Code >= $20) And (Code <= $3F) Then
            Begin
              If Length(fSequence) < 256 Then
                fSequence := fSequence + Char(Code)
              Else
                fSequenceInvalid := True;
            End
          Else
            Begin
              fState := vsGround;
              If Code >= $A0 Then
                ProcessCode(Code);
            End;
        vsOSC :
          If Code = 7 Then
            Begin
              If Not fSequenceInvalid Then
                ExecuteOSC;
              fLastGraphic := 0;
              fState       := vsGround;
            End
          Else If Code >= 32 Then
            Begin
              If Length(fSequence) + Length(CodeText(Code)) <= 4096 Then
                fSequence := fSequence + CodeText(Code)
              Else
                fSequenceInvalid := True;
            End;
        vsOSCEscape :
          Begin
            If Code = Ord('\') Then
              Begin
                If Not fSequenceInvalid Then
                  ExecuteOSC;
                fLastGraphic := 0;
                fState       := vsGround;
              End
            Else
              Begin
                fState := vsEscape;
                ProcessCode(Code);
              End;
          End;
        vsDCS :
          If Code >= 32 Then
            If Length(fSequence) + Length(CodeText(Code)) <= 4096 Then
              fSequence := fSequence + CodeText(Code)
            Else
              fSequenceInvalid := True;
        vsDCSEscape :
          If Code = Ord('\') Then
            Begin
              If Not fSequenceInvalid Then
                ExecuteDCS;
              fLastGraphic := 0;
              fState       := vsGround;
            End
          Else
            Begin
              fState := vsEscape;
              ProcessCode(Code);
            End;
        vsIgnore :
          ;
        vsIgnoreEscape :
          If Code = Ord('\') Then
            fState := vsGround
          Else
            Begin
              fState := vsEscape;
              ProcessCode(Code);
            End;
        vsEscapeIntermediate :
          If (Code >= $20) And (Code <= $2F) Then
            Begin
              If Length(fSequence) < 256 Then
                fSequence := fSequence + Char(Code)
              Else
                fSequenceInvalid := True;
            End
          Else
            Begin
              If Not fSequenceInvalid And (fSequence = '#') And (Code = Ord('8')) Then
                ScreenAlignmentPattern;
              fState       := vsGround;
              fLastGraphic := 0;
              If Code >= $A0 Then
                ProcessCode(Code);
            End;
        vsCharset :
          If (Code >= $20) And (Code <= $2F) Then
            fSequence := 'unsupported'
          Else
            Begin
              If (fSequence = '') And ((Code = Ord('0')) Or (Code = Ord('A')) Or (Code = Ord('B'))) Then
                fCharsets[fCharsetSlot] := Char(Code);
              fState                    := vsGround;
              fLastGraphic              := 0;
            End;
      End;
    End;

  Procedure TTerminalBuffer.Feed(Const Bytes : TBytes);
    Var
      b : Byte;

      Procedure ByteValue(Value : Byte);
        Begin
          If fRemaining > 0 Then
            Begin
              If (Value And $C0) = $80 Then
                Begin
                  fUtf8 := (fUtf8 Shl 6) Or (Value And $3F);
                  Dec(fRemaining);
                  If fRemaining = 0 Then
                    If (fUtf8 < fMinimum) Or (fUtf8 > $10FFFF) Or ((fUtf8 >= $D800) And (fUtf8 <= $DFFF)) Then
                      ProcessCode($FFFD)
                    Else
                      ProcessCode(fUtf8);
                  Exit;
                End;
              fRemaining := 0;
              ProcessCode($FFFD);
            End;
          If Value < $80 Then
            ProcessCode(Value)
          Else If (Value >= $C2) And (Value <= $DF) Then
            Begin
              fUtf8      := Value And $1F;
              fRemaining := 1;
              fMinimum   := $80;
            End
          Else If (Value >= $E0) And (Value <= $EF) Then
            Begin
              fUtf8      := Value And $0F;
              fRemaining := 2;
              fMinimum   := $800;
            End
          Else If (Value >= $F0) And (Value <= $F4) Then
            Begin
              fUtf8      := Value And $07;
              fRemaining := 3;
              fMinimum   := $10000;
            End
          Else
            ProcessCode($FFFD);
        End;

    Begin
      For b In Bytes Do
        ByteValue(b);
      If Length(Bytes) > 0 Then
        Inc(fRevision);
    End;

  Procedure TTerminalBuffer.FeedText(Const Text : String);
    Begin
      Feed(TEncoding.UTF8.GetBytes(Text));
    End;

/// <summary>Zmienia geometrię terminala w kolumnach i wierszach.</summary>
/// <param name="Columns">Liczba kolumn terminala, dodatnia; nie obejmuje historii.</param>
/// <param name="Rows">Liczba widocznych wierszy terminala, dodatnia.</param>
/// <exception cref="EArgumentOutOfRangeException">Liczba kolumn lub wierszy nie mieści się w zakresie 1–32767.</exception>

  Procedure TTerminalBuffer.Resize(Columns, Rows : Integer);
    Var
      NewScreen  : TTerminalScreen;
      NewPending : Boolean;
      TabIndex   : Integer;

      /// <summary>Zmienia geometrię siatki ekranu alternatywnego i usuwa przecięte szerokie znaki.</summary>
      /// <param name="Screen">Siatka przekazana przez referencję do zmiany wymiarów bez reflow akapitów.</param>

      Procedure ResizeGrid(Var Screen : TTerminalScreen);
        Var
          x, y : Integer;
        Begin
          AllocateScreen(NewScreen, Columns, Rows);
          For y := 0 To Min(High(Screen), Rows - 1) Do
            Begin
              For x             := 0 To Min(High(Screen[y]), Columns - 1) Do
                NewScreen[y][x] := Screen[y][x];
              If (Columns < Length(Screen[y])) And Screen[y][Columns].Continuation Then
                EraseLine(NewScreen[y], Columns - 1, Columns - 1, False);
            End;
          Screen    := NewScreen;
          NewScreen := Nil;
        End;

    /// <summary>Przebudowuje akapity ekranu głównego i historii do nowej szerokości z mapowaniem kursora.</summary>
    /// <param name="Screen">Siatka ekranu głównego przekazana przez referencję do zastąpienia po przebudowie akapitów.</param>
    /// <param name="CursorX">Kolumna kursora przekazana przez referencję; po przebudowie zawiera zmapowaną kolumnę.</param>
    /// <param name="CursorY">Wiersz kursora przekazany przez referencję; po przebudowie zawiera zmapowany wiersz ekranu.</param>
    /// <param name="Pending">Stan oczekującego zawinięcia kursora na starej krawędzi siatki.</param>

      Procedure Reflow(Var Screen : TTerminalScreen; Var CursorX, CursorY : Integer; Pending : Boolean);
        Var
          SavedRow, SavedCol, SavedX, SavedY                                                : Integer;
          SavedPending, FoundSaved                                                          : Boolean;
          Input, Output                                                                     : TList<TTerminalLine>;
          Current, Source                                                                   : TTerminalLine;
          Cell                                                                              : TTerminalCell;
          x, y, i, Count, Bottom, Col, Width, CursorRow, CursorCol, MappedX, MappedY, Start : Integer;
          HaveLine, MappedPending, FoundCursor                                              : Boolean;

          Procedure StartLine;
            Var
              j : Integer;
            Begin
              Current := Nil;
              SetLength(Current, Columns);
              For j := 0 To Columns - 1 Do
                Begin
                  Current[j]             := Blank;
                  Current[j].SoftWrapped := False;
                  Current[j].WrapPadding := False;
                End;
              Col      := 0;
              HaveLine := True;
            End;

          Procedure FinishLine(Wrapped : Boolean);
            Begin
              If Not HaveLine Then
                StartLine;
              Current[Columns - 1].SoftWrapped := Wrapped;
              Output.Add(Current);
              Current  := Nil;
              HaveLine := False;
            End;

          Procedure MakeRoom(Width : Integer);
            Begin
              If Not HaveLine Then
                StartLine;
              If Col + Width > Columns Then
                Begin
                  If Col < Columns Then
                    Current[Columns - 1].WrapPadding := True;
                  FinishLine(True);
                  StartLine;
                End;
            End;

        Begin
          Input  := TList<TTerminalLine>.Create;
          Output := TList<TTerminalLine>.Create;
          Try
            Bottom  := Max(CursorY, fDECSaved[False].y);
            For y   := 0 To High(Screen) Do
              For x := 0 To High(Screen[y]) Do
                If (Screen[y][x].Text <> '') And (Screen[y][x].Text <> ' ') Then
                  Bottom := Max(Bottom, y);
            For Source In fHistory Do
              Input.Add(Source);
            CursorRow    := fHistory.Count + CursorY;
            CursorCol    := CursorX + Ord(Pending);
            SavedRow     := fHistory.Count + fDECSaved[False].y;
            SavedCol     := fDECSaved[False].x + Ord(fDECSaved[False].WrapPending);
            SavedX       := 0;
            SavedY       := 0;
            SavedPending := False;
            FoundSaved   := False;
            For y        := 0 To Min(Bottom, High(Screen)) Do
              Input.Add(Screen[y]);
            HaveLine      := False;
            FoundCursor   := False;
            MappedPending := False;
            MappedX       := 0;
            MappedY       := 0;
            For y         := 0 To Input.Count - 1 Do
              Begin
                Source := Input[y];
                Count  := Length(Source);
                If (Count > 0) And Not Source[Count - 1].SoftWrapped Then
                  Begin
                    While (Count > 0) And ((Source[Count - 1].Text = ' ') Or (Source[Count - 1].Text = '')) And
                    Not Source[Count - 1].Continuation Do
                      Dec(Count);
                  End;
                If y = CursorRow Then
                  Count := Max(Count, CursorCol);
                If y = SavedRow Then
                  Count := Max(Count, SavedCol);
                i       := 0;
                While i <= Count Do
                  Begin
                    If Not HaveLine Then
                      StartLine;
                    If (i < Count) And (i < Length(Source)) And Not Source[i].Continuation And Not Source[i].WrapPadding Then
                      MakeRoom(Min(Columns, GraphemeWidth(Source[i].Text)));
                    If (y = CursorRow) And (i = CursorCol) Then
                      Begin
                        MappedY       := Output.Count;
                        MappedX       := Min(Columns - 1, Col);
                        MappedPending := Col >= Columns;
                        FoundCursor   := True;
                      End;
                    If (y = SavedRow) And (i = SavedCol) Then
                      Begin
                        SavedY       := Output.Count;
                        SavedX       := Min(Columns - 1, Col);
                        SavedPending := Col >= Columns;
                        FoundSaved   := True;
                      End;
                    If i = Count Then
                      Break;
                    If (i < Length(Source)) And Not Source[i].Continuation And Not Source[i].WrapPadding Then
                      Begin
                        Cell             := Source[i];
                        Cell.SoftWrapped := False;
                        Cell.WrapPadding := False;
                        Width            := Min(Columns, GraphemeWidth(Cell.Text));
                        Current[Col]     := Cell;
                        If Width = 2 Then
                          Begin
                            Current[Col + 1]              := Cell;
                            Current[Col + 1].Text         := '';
                            Current[Col + 1].Continuation := True;
                          End;
                        Inc(Col, Width);
                      End;
                    Inc(i);
                  End;
                If (Length(Source) = 0) Or Not Source[High(Source)].SoftWrapped Then
                  FinishLine(False);
              End;
            If HaveLine Then
              FinishLine(False);
            If Output.Count = 0 Then
              Begin
                StartLine;
                FinishLine(False);
              End;
            Start := Max(0, Output.Count - Rows);
            If FoundCursor Then
              Start := Min(Start, MappedY);
            fHistory.Clear;
            For y := 0 To Start - 1 Do
              fHistory.Add(Output[y]);
            If fHistoryLimit >= 0 Then
              While fHistory.Count > fHistoryLimit Do
                fHistory.Delete(0);
            AllocateScreen(NewScreen, Columns, Rows);
            For y          := 0 To Min(Rows - 1, Output.Count - Start - 1) Do
              NewScreen[y] := Output[Start + y];
            Screen         := NewScreen;
            NewScreen      := Nil;
            CursorX        := EnsureRange(MappedX, 0, Columns - 1);
            CursorY        := EnsureRange(MappedY - Start, 0, Rows - 1);
            NewPending     := MappedPending;
            If FoundSaved Then
              Begin
                fDECSaved[False].x           := SavedX;
                fDECSaved[False].y           := EnsureRange(SavedY - Start, 0, Rows - 1);
                fDECSaved[False].WrapPending := SavedPending;
              End;
          Finally
            Input.Free;
            Output.Free;
          End;
        End;

    Begin
      If (Columns < 1) Or (Rows < 1) Or (Columns > 32767) Or (Rows > 32767) Then
        Raise EArgumentOutOfRangeException.Create('Terminal size');
      If (Columns = fColumns) And (Rows = fRows) Then
        Exit;
      If Columns > Length(fTabStops) Then
        Begin
          TabIndex := Length(fTabStops);
          SetLength(fTabStops, Columns);
          While TabIndex < Columns Do
            Begin
              fTabStops[TabIndex] := (TabIndex > 0) And (TabIndex Mod 8 = 0);
              Inc(TabIndex);
            End;
        End;
      NewPending := False;
      If fAlternate Then
        Begin
          Reflow(fPrimary, fPrimaryX, fPrimaryY, fPrimaryWrapPending);
          fPrimaryWrapPending := NewPending;
          ResizeGrid(fScreen);
          NewPending := False;
        End
      Else
        Reflow(fScreen, fX, fY, fWrapPending);
      // Alternate content is clipped as a grid; its saved cursor must not reappear outside that grid later.
      With fDECSaved[True] Do
        Begin
          WrapPending := WrapPending And (x = Columns - 1);
          x           := EnsureRange(x, 0, Columns - 1);
          y           := EnsureRange(y, 0, Rows - 1);
        End;
      fColumns     := Columns;
      fRows        := Rows;
      fX           := Min(fX, Columns - 1);
      fY           := Min(fY, Rows - 1);
      fTop         := 0;
      fBottom      := Rows - 1;
      fWrapPending := NewPending;
      Inc(fRevision);
    End;

  Function TTerminalBuffer.GetTotalLines : Integer;
    Begin
      Result := fRows;
      If Not fAlternate Then
        Inc(Result, fHistory.Count);
    End;

  Function TTerminalBuffer.GetCell(x, y : Integer) : TTerminalCell;
    Begin
      Result := Blank;
      If (y < 0) Or (y >= TotalLines) Or (x < 0) Then
        Exit;
      If Not fAlternate And (y < fHistory.Count) Then
        Begin
          If x < Length(fHistory[y]) Then
            Result := fHistory[y][x];
          Exit;
        End;
      If Not fAlternate Then
        Dec(y, fHistory.Count);
      If x < fColumns Then
        Result := fScreen[y][x];
    End;

  Function TTerminalBuffer.LineCells(Index : Integer) : TTerminalLine;
    Begin
      Result := Nil;
      If (Index < 0) Or (Index >= TotalLines) Then
        Exit;
      If fAlternate Then
        Result := fScreen[Index]
      Else If Index < fHistory.Count Then
        Result := fHistory[Index]
      Else
        Result := fScreen[Index - fHistory.Count];
    End;

  Function TTerminalBuffer.LineText(Index : Integer) : String;
    Var
      x : Integer;
      c : TTerminalCell;
    Begin
      Result := '';
      For x  := 0 To fColumns - 1 Do
        Begin
          c := GetCell(x, Index);
          If Not c.Continuation And Not c.WrapPadding Then
            Result := Result + c.Text;
        End;
      Result := TrimRight(Result);
    End;

  Function TTerminalBuffer.LogicalLineText(Column, Row : Integer; Out CharacterIndex : Integer) : String;
    Const
      Limit = 65536;
    Var
      First, Last, y, x, Target, MaxRows : Integer;
      Cell                               : TTerminalCell;
      Builder                            : TStringBuilder;
    Begin
      Result         := '';
      CharacterIndex := -1;
      If (Column < 0) Or (Column >= fColumns) Or (Row < 0) Or (Row >= TotalLines) Then
        Exit;
      If GetCell(Column, Row).WrapPadding Then
        Exit;
      While (Column > 0) And GetCell(Column, Row).Continuation Do
        Dec(Column);
      First   := Row;
      Last    := Row;
      MaxRows := Max(1, Limit Div fColumns);
      While (First > 0) And GetCell(fColumns - 1, First - 1).SoftWrapped Do
        Begin
          Dec(First);
          If Last - First + 1 > MaxRows Then
            Exit;
        End;
      While (Last + 1 < TotalLines) And GetCell(fColumns - 1, Last).SoftWrapped Do
        Begin
          Inc(Last);
          If Last - First + 1 > MaxRows Then
            Exit;
        End;
      Builder := TStringBuilder.Create;
      Target  := -1;
      Try
        For y   := First To Last Do
          For x := 0 To fColumns - 1 Do
            Begin
              If (x = Column) And (y = Row) Then
                Target := Builder.Length;
              Cell     := GetCell(x, y);
              If Cell.Continuation Or Cell.WrapPadding Then
                Continue;
              If Builder.Length + Length(Cell.Text) > Limit Then
                Exit;
              Builder.Append(Cell.Text);
            End;
        Result := TrimRight(Builder.ToString);
        If (Target >= 0) And (Target < Length(Result)) Then
          CharacterIndex := Target;
      Finally
        Builder.Free;
      End;
    End;

  Function TTerminalBuffer.RangeText(StartX, StartY, EndX, EndY : Integer) : String;
    Var
      x, y, Temp : Integer;
      c          : TTerminalCell;
      s          : String;
    Begin
      Result := '';
      If (StartY > EndY) Or ((StartY = EndY) And (StartX > EndX)) Then
        Begin
          Temp   := StartX;
          StartX := EndX;
          EndX   := Temp;
          Temp   := StartY;
          StartY := EndY;
          EndY   := Temp;
        End;
      StartY := EnsureRange(StartY, 0, TotalLines - 1);
      EndY   := EnsureRange(EndY, 0, TotalLines - 1);
      For y  := StartY To EndY Do
        Begin
          s     := '';
          For x := 0 To fColumns - 1 Do
            If ((y > StartY) Or (x >= StartX)) And ((y < EndY) Or (x <= EndX)) Then
              Begin
                c := GetCell(x, y);
                If Not c.Continuation And Not c.WrapPadding Then
                  s := s + c.Text;
              End;
          If (y > StartY) And Not GetCell(fColumns - 1, y - 1).SoftWrapped Then
            Result := Result + sLineBreak;
          If (y < EndY) And GetCell(fColumns - 1, y).SoftWrapped Then
            Result := Result + s
          Else
            Result := Result + TrimRight(s);
        End;
    End;

  Function TTerminalBuffer.Text : String;
    Begin
      Result := RangeText(0, 0, fColumns - 1, TotalLines - 1);
      Result := TrimRight(Result);
    End;

/// <summary>Zapisuje tekst historii i ekranu głównego, bez wykonywalnych sekwencji terminala.</summary>
/// <returns>Logiczne wiersze Unicode, bez końcowych pustych wierszy.</returns>

  Function TTerminalBuffer.SavedText : String;
    Var
      Builder : TStringBuilder;
      Screen  : TTerminalScreen;
      Line    : TTerminalLine;
      Part    : String;
      i, x    : Integer;
      Wrapped : Boolean;
    Begin
      If fAlternate Then
        Screen := fPrimary
      Else
        Screen := fScreen;
      Builder  := TStringBuilder.Create;
      Try
        Wrapped := True;
        For i   := 0 To fHistory.Count + Length(Screen) - 1 Do
          Begin
            If i < fHistory.Count Then
              Line := fHistory[i]
            Else
              Line := Screen[i - fHistory.Count];
            If Not Wrapped Then
              Builder.Append(#13#10);
            Part  := '';
            For x := 0 To High(Line) Do
              If Not Line[x].Continuation And Not Line[x].WrapPadding Then
                Part := Part + Line[x].Text;
            Wrapped  := (Length(Line) > 0) And Line[High(Line)].SoftWrapped;
            If Not Wrapped Then
              Part := TrimRight(Part);
            Builder.Append(Part);
          End;
        Result := TrimRight(Builder.ToString);
      Finally
        Builder.Free;
      End;
    End;

/// <summary>Odtwarza tekst jako bezpieczną historię, pozostawiając świeży ekran procesu.</summary>
/// <param name="Value">Tekst migawki; ESC i kontrolki C0/C1 poza TAB oraz końcami wierszy nie trafiają do parsera.</param>
/// <remarks>Zapisany tekst nie uruchamia poleceń i nie przywraca odpowiedzi urządzenia ani trybów VT.</remarks>

  Procedure TTerminalBuffer.RestoreScrollback(Const Value : String);
    Var
      Temporary : TTerminalBuffer;
      Builder   : TStringBuilder;
      Ch        : Char;
    Begin
      fHistory.Clear;
      Inc(fRevision);
      If (Value = '') Or (fHistoryLimit = 0) Then
        Exit;
      Temporary := TTerminalBuffer.Create(fColumns, 1, fHistoryLimit);
      Builder   := TStringBuilder.Create;
      Try
        For Ch In Value Do
          If Ch = #10 Then
            Builder.Append(#13#10)
          Else If (Ch = #9) Or ((Ord(Ch) >= 32) And Not(Ord(Ch) In [127..159])) Then
            Builder.Append(Ch);
        Temporary.FeedText(Builder.ToString + #13#10);
        fHistory.AddRange(Temporary.fHistory);
      Finally
        Builder.Free;
        Temporary.Free;
      End;
    End;

  Function TTerminalBuffer.TakeResponses : String;
    Begin
      Result     := fResponses;
      fResponses := '';
    End;

End.
