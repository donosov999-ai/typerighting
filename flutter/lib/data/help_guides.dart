typedef HelpChapter = ({String title, String body});

class HelpGuide {
  const HelpGuide({
    required this.training,
    required this.languages,
    required this.linkedLanguages,
    required this.progress,
    required this.synapse,
    required this.coach,
  });

  final List<HelpChapter> training;
  final HelpChapter languages, linkedLanguages, progress, synapse, coach;

  List<HelpChapter> chapters({
    required bool separateLanguages,
    required bool coachAvailable,
  }) => [
    ...training,
    separateLanguages ? languages : linkedLanguages,
    progress,
    synapse,
    if (coachAvailable) coach,
  ];
}

HelpGuide helpGuide(String locale) => _guides[locale] ?? _guides['en']!;

const _trainingHelp = <HelpChapter>[
  (
    title: 'С чего начать',
    body:
        'Выберите режим на вкладке «Практика». Если вы только учитесь печатать вслепую, начните с «Курса печати». Если уже печатаете, попробуйте короткую разминку на главной или откройте «Тренировку». Чтобы измерить скорость и точность, выберите «Тест печати».\n\n'
        'Смотрите на текст и подсказку клавиши. Печатайте ровно, сначала добиваясь точности. Если одно сочетание часто вызывает ошибки, полезнее отработать его отдельно, чем ускорять весь текст.',
  ),
  (
    title: 'Тренировка, библиотека и свой текст',
    body:
        'Откройте «Практика → Тренировка» и выберите набор текстов в библиотеке. Печатайте по подсказке и после завершения переходите к следующему упражнению. Для своего материала выберите «Свой текст».\n\n'
        'В параметрах обычной тренировки «Поток» объединяет строки выбранного упражнения в один отрывок. «Без пунктуации» упрощает текст, если вы хотите отработать буквы. Для отдельной отработки цифр выберите набор «Цифры».',
  ),
  (
    title: 'Курс печати',
    body: 'Откройте курс из «Практики» или продолжите урок с главной. Начните с доступного урока. Печатайте текущую строку и следите за подсветкой клавиш. Новые уроки открываются по мере прохождения. Если часто ошибаетесь при добавлении новых клавиш, вернитесь к последнему уверенно пройденному уроку.',
  ),
  (
    title: 'AI-обучение и слабые клавиши',
    body:
        'AI-обучение подстраивает подбор упражнений по статистике печати. Если результатов пока мало, сначала выполните несколько обычных упражнений.\n\n'
        'Для прицельной практики откройте «Прогресс → Слабые клавиши». Карта использует общую статистику клавиш этого устройства. Под ней видны результаты выбранного профиля и языка. Запустите упражнение по трудным клавишам и сравните результат с предыдущей попыткой.',
  ),
  (
    title: 'Наизусть и Память',
    body:
        'В режиме «Наизусть» выберите произведение и печатайте его с постепенно убирающимися подсказками.\n\n'
        'В режиме «Память» запомните показанные слова и напечатайте их после скрытия. По мере прохождения длина последовательности может увеличиваться.',
  ),
  (
    title: 'Тест печати и показатели',
    body:
        'Выберите длительность теста: 1, 5 или 10 минут. Печатайте до окончания таймера. Результат показывает скорость, точность и ошибки. Если на экране результата есть кнопка сертификата, его можно сохранить в PNG.\n\n'
        'WPM — условные слова в минуту, по пять символов на слово. В тесте Gross WPM учитывает все введённые символы, включая ошибочные, а Net WPM — только верные. Точность — доля верных вводов. Сравнивайте результаты в одном режиме, на одном языке и при одинаковой длительности.',
  ),
  (
    title: 'Тест-соревнование и TypeRacer',
    body:
        'В «Тесте-соревновании» выберите дисциплину: алфавит вперёд или назад, слова, цифры либо спринт. Для локального заезда интернет не нужен. Сетевые таблицы и челленджи зависят от подключения и доступности сервиса.\n\n'
        'Если в сборке есть «Мировые соревнования», оттуда можно перейти на TypeRacer. Заезды на TypeRacer проходят на их сайте и засчитываются там.',
  ),
  (
    title: 'Котик-печатник',
    body: 'В «Практике» откройте «Котик-печатник». Ребёнок проходит короткие уровни с подсветкой букв и звёздами за результат. Начните с удобного темпа и повторяйте уровень, когда клавиши ещё трудно находить. Голосовые подсказки, если доступны, можно включить в настройках.',
  ),
];

const _guides = <String, HelpGuide>{
  'ru': HelpGuide(
    training: _trainingHelp,
    languages: (
      title: 'Языки и клавиатура',
      body:
          'Откройте «Ещё → Настройки → Языки». Язык интерфейса меняет меню и кнопки, а язык упражнений определяет тексты. Можно, например, оставить русский интерфейс и печатать по-английски. В списке упражнений показаны языки, для которых есть задания.\n\n'
          'В «Настройках ввода» можно выбрать раскладку клавиатуры и включить подсказки. Сверьте раскладку приложения с физической клавиатурой, если символы и подсветка расходятся. На телефоне для слепой печати удобно подключить внешнюю клавиатуру.',
    ),
    linkedLanguages: (
      title: 'Языки и клавиатура',
      body:
          'Откройте «Ещё → Настройки → Языки», чтобы сменить язык. Для этой сборки интерфейс следует за языком упражнений.\n\n'
          'В «Настройках ввода» можно выбрать раскладку клавиатуры и включить подсказки. Сверьте её с физической клавиатурой, если символы и подсветка расходятся. На телефоне для слепой печати удобно подключить внешнюю клавиатуру.',
    ),
    progress: (
      title: 'Прогресс, сохранение и интернет',
      body:
          'В разделе «Прогресс» можно посмотреть историю, динамику и последние результаты. В «Ещё → Настройки → Данные и разрешения» находятся сведения о хранении данных и доступные варианты экспорта и переноса. Перед переустановкой сохраните нужные данные.\n\n'
          'Обычная практика работает без аккаунта и интернета, а результаты сохраняются на устройстве. Сетевые функции, например таблицы результатов или синхронизация, могут обмениваться данными с сервером и зависят от подключения.',
    ),
    synapse: (
      title: 'Синапс',
      body: 'Нажмите на котика в верхней панели, если Синапс включён. Он показывает сводку занятий и предлагает следующий шаг, например упражнение для слабых клавиш. Подсказки опираются на доступные данные ваших тренировок.',
    ),
    coach: (
      title: 'Кабинет преподавателя',
      body: 'Откройте раздел преподавателя и заданий во вкладке «Ещё». Войдите, чтобы открыть кабинет или задания. Ученик подключается к преподавателю по приглашению и выбирает, какими результатами делиться. Для самостоятельной практики аккаунт не нужен.',
    ),
  ),
  'en': HelpGuide(
    training: [
      (
        title: "Getting started",
        body: "Open Practice and pick a mode. Start with Typing Course if you are learning to touch type. Use the warm-up or Practice if you already type, and Typing Test to measure speed and accuracy. Follow the key guide and aim for accuracy before speed.",
      ),
      (
        title: "Practice, library and custom text",
        body: "In Practice, choose a collection from the library and type the highlighted text. Use Custom text for your own material. Flow joins the exercise lines. No punctuation lets you focus on letters, and the Numbers collection drills digits.",
      ),
      (
        title: "Typing Course",
        body: "Open the course in Practice or continue from Today. Start an available lesson, type each line and follow the highlighted keys. Completing lessons unlocks the next steps. Repeat the last comfortable lesson if new keys cause repeated errors.",
      ),
      (
        title: "AI training and weak keys",
        body: "AI training adapts exercise selection using typing statistics. If there is little history, complete a few regular exercises first. Under Progress → Weak keys, the map uses the device’s shared key statistics. The results underneath are for the selected profile and language. Start a drill to practise the difficult keys.",
      ),
      (
        title: "By heart and Memory",
        body: "In By heart, pick a text and type it as the hints are gradually removed. In Memory, remember the words on screen and type them after they disappear. The sequences can grow as you progress.",
      ),
      (
        title: "Typing Test and results",
        body: "Choose 1, 5 or 10 minutes and type until the timer ends. The results show speed, accuracy and errors. If offered, save the certificate as a PNG. WPM counts five characters as one standard word. Gross WPM counts all input, including errors, and Net WPM counts correct input. Accuracy is the share of correct input. Compare results with the same mode, language and duration.",
      ),
      (
        title: "Typing Compete and TypeRacer",
        body: "Choose a discipline such as forward or reverse alphabet, words, numbers or sprint. Local races work offline. Online rankings and challenges depend on your connection and the service. If World Competitions is available, you can open TypeRacer. Its races take place and count on its own website.",
      ),
      (
        title: "Typing Cat",
        body: "Open Typing Cat in Practice. Children play short levels with highlighted letters and earn stars. Start at a comfortable pace and repeat until the keys are easier to find. Voice prompts can be turned on in settings when available.",
      ),
    ],
    languages: (
      title: "Languages and keyboard",
      body: "Open More → Settings → Languages. The interface language controls menus and buttons, and the exercise language controls the texts. The exercise list shows the languages with available material. In Input settings, choose the layout that matches your keyboard and turn on key hints if needed. A physical keyboard is useful for touch typing on a phone.",
    ),
    linkedLanguages: (
      title: "Languages and keyboard",
      body: "Open More → Settings → Languages. In this build, the interface follows the exercise language. Choose a matching layout and turn on key hints in Input settings. A physical keyboard is useful for touch typing on a phone.",
    ),
    progress: (
      title: "Progress, saving and internet",
      body: "Progress shows your history and recent results. Under More → Settings → Data and permissions, check the available export and transfer options. Save anything you need before reinstalling. Regular practice works offline, with results saved on the device. Online rankings and sync may exchange data with the server.",
    ),
    synapse: (
      title: "Synapse",
      body: "If Synapse is enabled, tap the cat in the top bar. It shows a summary and suggests what to practise next using the data available from your sessions.",
    ),
    coach: (
      title: "Teacher cabinet",
      body: "Open the teaching and assignments area under More and sign in. Students connect by invitation and choose which results to share. Independent practice works without an account.",
    ),
  ),
  'es': HelpGuide(
    training: [
      (
        title: "Primeros pasos",
        body: "Abre «Práctica» y elige un modo. Si estás aprendiendo a escribir sin mirar el teclado, empieza con el curso. Si ya sabes escribir, prueba el calentamiento o un ejercicio libre. Usa la prueba de escritura para medir velocidad y precisión. Sigue la tecla indicada y prioriza la precisión.",
      ),
      (
        title: "Práctica, biblioteca y texto propio",
        body: "En «Práctica», elige una colección de la biblioteca y escribe el texto indicado. Usa «Texto propio» para practicar con tu material. El modo continuo une las líneas de un ejercicio. Practica sin puntuación si quieres centrarte en las letras, o elige la colección de números para practicar los dígitos.",
      ),
      (
        title: "Curso de escritura",
        body: "Abre el curso desde «Práctica» o continúa desde «Hoy». Empieza una lección disponible, escribe cada línea y sigue las teclas resaltadas. Completar lecciones desbloquea las siguientes. Si fallas a menudo al añadir teclas, repite la última lección que dominabas.",
      ),
      (
        title: "Entrenamiento IA y teclas difíciles",
        body: "El entrenamiento IA adapta la selección de ejercicios a tus estadísticas. Si faltan datos, completa algunos ejercicios normales. Ve a «Progreso» y abre la sección de teclas difíciles. El mapa usa las estadísticas de teclas compartidas del dispositivo. Debajo se muestran los resultados del perfil y el idioma elegidos. Inicia un ejercicio para practicar esas teclas.",
      ),
      (
        title: "De memoria y Memoria",
        body: "En «De memoria», elige un texto y escríbelo con cada vez menos pistas. En «Memoria», recuerda las palabras que aparecen y escríbelas cuando se oculten. Las secuencias pueden alargarse al avanzar.",
      ),
      (
        title: "Prueba de escritura y resultados",
        body: "Elige 1, 5 o 10 minutos y escribe hasta que termine el tiempo. Consulta tu velocidad, precisión y errores. Si aparece la opción, guarda el certificado en PNG. Una palabra estándar en WPM equivale a cinco caracteres. Gross WPM cuenta todas las pulsaciones del texto, incluidos los errores, y Net WPM solo las correctas. La precisión es la proporción de entradas correctas. Compara resultados del mismo modo, idioma y duración.",
      ),
      (
        title: "Competición y TypeRacer",
        body: "Elige alfabeto en orden normal o inverso, palabras, números o sprint. La carrera local funciona sin conexión. Las clasificaciones y los retos en línea dependen de la conexión y del servicio. Si están disponibles las competiciones mundiales, puedes abrir TypeRacer. Sus carreras se disputan y contabilizan en su propio sitio.",
      ),
      (
        title: "Gato mecanógrafo",
        body: "Abre «Gato mecanógrafo» en «Práctica». Los niños avanzan por niveles cortos, siguen las letras resaltadas y ganan estrellas. Repite un nivel hasta encontrar las teclas con facilidad. Si están disponibles, activa las pistas de voz en los ajustes.",
      ),
    ],
    languages: (
      title: "Idiomas y teclado",
      body: "Abre «Más → Ajustes → Idiomas». El idioma de la interfaz cambia los menús y botones, y el de los ejercicios cambia los textos. La lista de ejercicios muestra los idiomas con material disponible. En los ajustes de entrada, elige la distribución de tu teclado y activa las pistas si las necesitas. En el móvil, un teclado físico facilita la mecanografía.",
    ),
    linkedLanguages: (
      title: "Idiomas y teclado",
      body: "Abre «Más → Ajustes → Idiomas». En esta versión, la interfaz sigue el idioma de los ejercicios. En los ajustes de entrada, elige la distribución de tu teclado y activa las pistas si las necesitas. En el móvil, un teclado físico facilita la mecanografía.",
    ),
    progress: (
      title: "Progreso, guardado e internet",
      body: "En «Progreso» puedes consultar el historial y los últimos resultados. En «Más → Ajustes → Datos y permisos» están las opciones disponibles de exportación y transferencia. Guarda tus datos antes de reinstalar. La práctica normal funciona sin conexión y guarda los resultados en el dispositivo. Las clasificaciones y la sincronización pueden intercambiar datos con el servidor.",
    ),
    synapse: (
      title: "Synapse",
      body: "Si Synapse está activado, toca el gato de la barra superior. Muestra un resumen y sugiere qué practicar a partir de los datos disponibles de tus sesiones.",
    ),
    coach: (
      title: "Área docente",
      body: "En «Más», abre el área de enseñanza y tareas e inicia sesión. El alumno se conecta al docente por invitación y elige qué resultados compartir. La práctica individual funciona sin cuenta.",
    ),
  ),
  'de': HelpGuide(
    training: [
      (
        title: "Erste Schritte",
        body: "Öffne «Üben» und wähle einen Modus. Wenn du das Zehnfingersystem lernst, beginne mit dem Tippkurs. Sonst probiere das Aufwärmen oder eine freie Übung. Der Tipptest misst Tempo und Genauigkeit. Folge der Tastenanzeige und übe zuerst genau.",
      ),
      (
        title: "Übung, Bibliothek und eigener Text",
        body: "Wähle unter «Üben» eine Sammlung aus der Bibliothek und tippe den vorgegebenen Text. Mit «Eigener Text» kannst du eigenes Material eingeben. Der Flow verbindet die Zeilen einer Übung. Ohne Satzzeichen kannst du dich auf Buchstaben konzentrieren. Für Ziffern gibt es die Zahlensammlung.",
      ),
      (
        title: "Tippkurs",
        body: "Öffne den Kurs unter «Üben» oder setze ihn unter «Heute» fort. Starte eine verfügbare Lektion, tippe Zeile für Zeile und beachte die markierten Tasten. Mit abgeschlossenen Lektionen schaltest du weitere frei. Wiederhole die letzte sichere Lektion, wenn neue Tasten häufig zu Fehlern führen.",
      ),
      (
        title: "KI-Training und schwierige Tasten",
        body: "Das KI-Training wählt anhand deiner Tippstatistik Übungen aus. Absolviere zuerst ein paar normale Übungen, wenn wenig Daten vorliegen. Öffne unter «Fortschritt» den Bereich für schwierige Tasten. Die Karte verwendet die gemeinsame Tastenstatistik des Geräts. Darunter stehen Ergebnisse für das gewählte Profil und die Sprache. Starte eine gezielte Übung zu den schwierigen Tasten.",
      ),
      (
        title: "Auswendig und Gedächtnis",
        body: "Wähle unter «Auswendig» einen Text und tippe ihn mit nach und nach ausgeblendeten Hinweisen. Merke dir unter «Gedächtnis» die gezeigten Wörter und tippe sie, nachdem sie ausgeblendet wurden. Die Wortfolgen können länger werden.",
      ),
      (
        title: "Tipptest und Ergebnisse",
        body: "Wähle 1, 5 oder 10 Minuten und tippe bis zum Ablauf. Das Ergebnis zeigt Tempo, Genauigkeit und Fehler. Falls angeboten, kannst du das Zertifikat als PNG speichern. Für WPM zählt ein Standardwort als fünf Zeichen. Brutto-WPM zählen alle Eingaben einschließlich Fehlern, Netto-WPM nur korrekte. Genauigkeit ist der Anteil korrekter Eingaben. Vergleiche denselben Modus, dieselbe Sprache und dieselbe Dauer.",
      ),
      (
        title: "Wettkampf und TypeRacer",
        body: "Wähle Alphabet vorwärts oder rückwärts, Wörter, Zahlen oder Sprint. Lokale Rennen funktionieren offline. Online-Ranglisten und Herausforderungen hängen von Verbindung und Dienst ab. Sind die weltweiten Wettbewerbe verfügbar, kannst du TypeRacer öffnen. Die dortigen Rennen finden auf der Website von TypeRacer statt und werden dort gewertet.",
      ),
      (
        title: "Tipp-Katze",
        body: "Öffne die Tipp-Katze unter «Üben». Kinder folgen markierten Buchstaben, spielen kurze Stufen und verdienen Sterne. Wiederhole eine Stufe, bis die Tasten leichter zu finden sind. Verfügbare Sprachhinweise lassen sich in den Einstellungen aktivieren.",
      ),
    ],
    languages: (
      title: "Sprachen und Tastatur",
      body: "Öffne «Mehr → Einstellungen → Sprachen». Die Oberflächensprache steuert Menüs und Schaltflächen, die Übungssprache die Texte. Die Übungsliste zeigt Sprachen mit vorhandenem Material. Wähle in den Eingabeeinstellungen das passende Tastaturlayout und aktiviere bei Bedarf Hinweise. Am Handy hilft eine physische Tastatur.",
    ),
    linkedLanguages: (
      title: "Sprachen und Tastatur",
      body: "Öffne «Mehr → Einstellungen → Sprachen». In dieser Version folgt die Oberfläche der Übungssprache. Wähle in den Eingabeeinstellungen das passende Layout und aktiviere bei Bedarf Hinweise. Am Handy hilft eine physische Tastatur.",
    ),
    progress: (
      title: "Fortschritt, Speichern und Internet",
      body: "Unter «Fortschritt» findest du Verlauf und letzte Ergebnisse. Unter «Mehr → Einstellungen → Daten und Berechtigungen» findest du verfügbare Export- und Übertragungsoptionen. Sichere deine Daten vor einer Neuinstallation. Normale Übungen funktionieren offline und speichern auf dem Gerät. Ranglisten und Synchronisierung können Daten mit dem Server austauschen.",
    ),
    synapse: (
      title: "Synapse",
      body: "Wenn Synapse aktiv ist, tippe auf die Katze in der oberen Leiste. Sie zeigt einen Überblick und empfiehlt anhand der verfügbaren Übungsdaten einen nächsten Schritt.",
    ),
    coach: (
      title: "Lehrbereich",
      body: "Öffne unter «Mehr» den Lehr- und Aufgabenbereich und melde dich an. Lernende verbinden sich über eine Einladung und entscheiden, welche Ergebnisse sie teilen. Selbstständiges Üben ist ohne Konto möglich.",
    ),
  ),
  'fr': HelpGuide(
    training: [
      (
        title: "Premiers pas",
        body: "Dans « Pratique », choisissez un mode. Si vous apprenez à taper sans regarder le clavier, commencez par le cours. Sinon, essayez l’échauffement ou un exercice libre. Le test de frappe mesure la vitesse et la précision. Suivez les touches indiquées et privilégiez d’abord la précision.",
      ),
      (
        title: "Pratique, bibliothèque et texte personnel",
        body: "Dans « Pratique », choisissez un recueil dans la bibliothèque et tapez le texte indiqué. Utilisez votre propre texte si vous le souhaitez. Le mode continu réunit les lignes de l’exercice. Retirez la ponctuation pour travailler les lettres, ou choisissez le recueil de chiffres pour travailler les nombres.",
      ),
      (
        title: "Cours de frappe",
        body: "Ouvrez le cours dans « Pratique » ou reprenez-le depuis « Aujourd’hui ». Choisissez une leçon disponible, tapez chaque ligne et suivez les touches mises en évidence. Les leçons terminées débloquent les suivantes. Répétez la dernière leçon maîtrisée si les nouvelles touches posent problème.",
      ),
      (
        title: "Entraînement IA et touches difficiles",
        body: "L’entraînement IA adapte les exercices à vos statistiques de frappe. Faites quelques exercices classiques si vous avez peu de données. Dans « Progrès », ouvrez la section des touches difficiles. La carte utilise les statistiques de touches de l’appareil. Les résultats en dessous correspondent au profil et à la langue choisis. Démarrez un exercice ciblé pour ces touches.",
      ),
      (
        title: "Par cœur et Mémoire",
        body: "Dans « Par cœur », choisissez un texte et tapez-le avec de moins en moins d’indices. Dans « Mémoire », retenez les mots affichés et tapez-les après leur disparition. Les séquences peuvent s’allonger avec votre progression.",
      ),
      (
        title: "Test de frappe et résultats",
        body: "Choisissez 1, 5 ou 10 minutes et tapez jusqu’à la fin du minuteur. Consultez votre vitesse, votre précision et vos erreurs. Si l’option apparaît, enregistrez le certificat en PNG. Pour le WPM, un mot standard correspond à cinq caractères. Le WPM brut compte toutes les saisies, erreurs comprises, et le WPM net ne compte que les saisies correctes. La précision est la part de saisies correctes. Comparez le même mode, la même langue et la même durée.",
      ),
      (
        title: "Compétition et TypeRacer",
        body: "Choisissez l’alphabet à l’endroit ou à l’envers, les mots, les chiffres ou le sprint. Les courses locales fonctionnent hors ligne. Les classements et défis en ligne dépendent de la connexion et du service. Si les compétitions mondiales sont disponibles, ouvrez TypeRacer. Ses courses se déroulent et sont comptabilisées sur son site.",
      ),
      (
        title: "Chat dactylo",
        body: "Ouvrez « Chat dactylo » dans « Pratique ». Les enfants suivent des lettres mises en évidence, jouent à des niveaux courts et gagnent des étoiles. Répétez un niveau tant que les touches restent difficiles à trouver. Les indications vocales peuvent être activées si elles sont disponibles.",
      ),
    ],
    languages: (
      title: "Langues et clavier",
      body: "Ouvrez « Plus → Paramètres → Langues ». La langue de l’interface règle les menus et boutons, et la langue des exercices règle les textes. La liste des exercices montre les langues disposant de contenu. Dans les réglages de saisie, choisissez la disposition de votre clavier et activez les indices si besoin. Un clavier physique facilite la frappe sur téléphone.",
    ),
    linkedLanguages: (
      title: "Langues et clavier",
      body: "Ouvrez « Plus → Paramètres → Langues ». Dans cette version, l’interface suit la langue des exercices. Dans les réglages de saisie, choisissez la disposition de votre clavier et activez les indices si besoin. Un clavier physique facilite la frappe sur téléphone.",
    ),
    progress: (
      title: "Progrès, sauvegarde et internet",
      body: "Dans « Progrès », consultez l’historique et les derniers résultats. Dans « Plus → Paramètres → Données et autorisations », vérifiez les options d’export et de transfert. Sauvegardez vos données avant de réinstaller. La pratique ordinaire fonctionne hors ligne et enregistre les résultats sur l’appareil. Les classements et la synchronisation peuvent échanger des données avec le serveur.",
    ),
    synapse: (
      title: "Synapse",
      body: "Si Synapse est activé, touchez le chat dans la barre du haut. Il affiche un résumé et suggère un exercice à partir des données de pratique disponibles.",
    ),
    coach: (
      title: "Espace enseignant",
      body: "Dans « Plus », ouvrez l’espace d’enseignement et de devoirs et connectez-vous. L’élève se connecte sur invitation et choisit les résultats à partager. La pratique en autonomie fonctionne sans compte.",
    ),
  ),
  'it': HelpGuide(
    training: [
      (
        title: "Per iniziare",
        body: "Apri «Pratica» e scegli una modalità. Se stai imparando a digitare senza guardare, inizia dal corso. Se sai già digitare, prova il riscaldamento o un esercizio libero. Il test misura velocità e precisione. Segui i tasti indicati e dai la priorità alla precisione.",
      ),
      (
        title: "Pratica, biblioteca e testo tuo",
        body: "In «Pratica», scegli una raccolta dalla biblioteca e digita il testo indicato. Usa «Testo tuo» per esercitarti con materiale personale. Il flusso unisce le righe di un esercizio. Togli la punteggiatura per concentrarti sulle lettere o scegli la raccolta dei numeri per esercitarti con le cifre.",
      ),
      (
        title: "Corso di digitazione",
        body: "Apri il corso in «Pratica» o riprendilo da «Oggi». Scegli una lezione disponibile, digita una riga alla volta e segui i tasti evidenziati. Completando le lezioni sblocchi le successive. Ripeti l’ultima lezione che padroneggi se sbagli spesso i tasti nuovi.",
      ),
      (
        title: "Allenamento IA e tasti difficili",
        body: "L’allenamento IA adatta gli esercizi alle statistiche di digitazione. Se hai pochi dati, completa prima alcuni esercizi normali. In «Progressi» apri la sezione dei tasti difficili. La mappa usa le statistiche dei tasti condivise sul dispositivo. Sotto trovi i risultati del profilo e della lingua selezionati. Avvia un esercizio mirato per quei tasti.",
      ),
      (
        title: "A memoria e Memoria",
        body: "In «A memoria» scegli un testo e digitalo con indicazioni che diminuiscono. In «Memoria» memorizza le parole mostrate e scrivile dopo che scompaiono. Le sequenze possono allungarsi man mano che avanzi.",
      ),
      (
        title: "Test di battitura e risultati",
        body: "Scegli 1, 5 o 10 minuti e digita fino alla fine del timer. Leggi velocità, precisione ed errori. Se disponibile, salva il certificato in PNG. Nel WPM, cinque caratteri equivalgono a una parola standard. Il Gross WPM conta anche gli errori e il Net WPM solo gli inserimenti corretti. La precisione è la quota di inserimenti corretti. Confronta risultati della stessa modalità, lingua e durata.",
      ),
      (
        title: "Gara e TypeRacer",
        body: "Scegli alfabeto in ordine diretto o inverso, parole, numeri o sprint. Le gare locali funzionano offline. Classifiche e sfide online dipendono dalla connessione e dal servizio. Se sono disponibili le competizioni mondiali, puoi aprire TypeRacer. Le sue gare si svolgono e sono conteggiate sul suo sito.",
      ),
      (
        title: "Gatto dattilografo",
        body: "Apri il «Gatto dattilografo» in «Pratica». I bambini superano livelli brevi seguendo le lettere evidenziate e guadagnano stelle. Ripeti un livello finché i tasti sono più facili da trovare. Se disponibili, attiva i suggerimenti vocali nelle impostazioni.",
      ),
    ],
    languages: (
      title: "Lingue e tastiera",
      body: "Apri «Altro → Impostazioni → Lingue». La lingua dell’interfaccia cambia menu e pulsanti, quella degli esercizi cambia i testi. La lista degli esercizi mostra le lingue con materiali disponibili. Nelle impostazioni di input, scegli il layout della tua tastiera e attiva i suggerimenti se servono. Sul telefono è utile una tastiera fisica.",
    ),
    linkedLanguages: (
      title: "Lingue e tastiera",
      body: "Apri «Altro → Impostazioni → Lingue». In questa versione l’interfaccia segue la lingua degli esercizi. Nelle impostazioni di input, scegli il layout giusto e attiva i suggerimenti se servono. Sul telefono è utile una tastiera fisica.",
    ),
    progress: (
      title: "Progressi, salvataggio e internet",
      body: "In «Progressi» trovi cronologia e ultimi risultati. In «Altro → Impostazioni → Dati e autorizzazioni» verifica le opzioni di esportazione e trasferimento. Salva i dati prima di reinstallare. Gli esercizi normali funzionano offline e registrano i risultati sul dispositivo. Classifiche e sincronizzazione possono scambiare dati con il server.",
    ),
    synapse: (
      title: "Synapse",
      body: "Se Synapse è attivo, tocca il gatto nella barra in alto. Mostra un riepilogo e suggerisce cosa esercitare in base ai dati disponibili.",
    ),
    coach: (
      title: "Area insegnanti",
      body: "In «Altro» apri l’area didattica e degli esercizi assegnati e accedi. L’allievo si collega su invito e sceglie quali risultati condividere. Per esercitarsi da soli non serve un account.",
    ),
  ),
  'pt': HelpGuide(
    training: [
      (
        title: "Primeiros passos",
        body: "Abra «Prática» e escolha um modo. Se está aprendendo a digitar sem olhar para o teclado, comece pelo curso. Se já digita, experimente o aquecimento ou um exercício livre. Use o teste de digitação para medir velocidade e precisão. Siga as teclas indicadas e priorize a precisão.",
      ),
      (
        title: "Prática, biblioteca e texto próprio",
        body: "Em «Prática», escolha uma coleção da biblioteca e digite o texto indicado. Use «Texto próprio» para treinar com seu material. O modo contínuo une as linhas do exercício. Pratique sem pontuação para focar nas letras, ou escolha a coleção de números para praticar os dígitos.",
      ),
      (
        title: "Curso de digitação",
        body: "Abra o curso em «Prática» ou continue a partir de «Hoje». Comece uma lição disponível, digite cada linha e siga as teclas destacadas. Ao concluir lições, você libera as próximas. Se errar muito com teclas novas, repita a última lição que dominava.",
      ),
      (
        title: "Treino IA e teclas difíceis",
        body: "O treino IA adapta os exercícios às suas estatísticas de digitação. Se houver poucos dados, faça primeiro alguns exercícios normais. Em «Progresso», abra a seção de teclas difíceis. O mapa usa a estatística de teclas compartilhada no dispositivo. Abaixo estão os resultados do perfil e idioma selecionados. Inicie um exercício com as teclas difíceis.",
      ),
      (
        title: "De cor e Memória",
        body: "Em «De cor», escolha um texto e digite com cada vez menos dicas. Em «Memória», memorize as palavras na tela e digite depois que elas sumirem. As sequências podem ficar mais longas conforme você avança.",
      ),
      (
        title: "Teste de digitação e resultados",
        body: "Escolha 1, 5 ou 10 minutos e digite até o fim do tempo. Veja velocidade, precisão e erros. Se a opção aparecer, salve o certificado em PNG. No WPM, cinco caracteres formam uma palavra padrão. O WPM bruto conta todas as entradas, inclusive erros, e o WPM líquido conta apenas entradas corretas. A precisão é a proporção de entradas corretas. Compare resultados do mesmo modo, idioma e duração.",
      ),
      (
        title: "Competição e TypeRacer",
        body: "Escolha alfabeto na ordem direta ou inversa, palavras, números ou sprint. Corridas locais funcionam offline. Classificações e desafios online dependem da conexão e do serviço. Se houver competições mundiais, você pode abrir TypeRacer. As corridas do TypeRacer acontecem e contam no próprio site.",
      ),
      (
        title: "Gato digitador",
        body: "Em «Prática», abra «Gato digitador». As crianças seguem letras destacadas, passam por níveis curtos e ganham estrelas. Repita um nível até achar as teclas com facilidade. Se disponíveis, ative as dicas por voz nas configurações.",
      ),
    ],
    languages: (
      title: "Idiomas e teclado",
      body: "Abra «Mais → Configurações → Idiomas». O idioma da interface muda menus e botões, e o dos exercícios muda os textos. A lista de exercícios inclui idiomas com conteúdo disponível. Nas configurações de entrada, escolha o layout do seu teclado e ative dicas se precisar. No celular, um teclado físico facilita a digitação.",
    ),
    linkedLanguages: (
      title: "Idiomas e teclado",
      body: "Abra «Mais → Configurações → Idiomas». Nesta versão, a interface acompanha o idioma dos exercícios. Nas configurações de entrada, escolha o layout correto e ative dicas se precisar. No celular, um teclado físico facilita a digitação.",
    ),
    progress: (
      title: "Progresso, salvamento e internet",
      body: "Em «Progresso», consulte o histórico e os últimos resultados. Em «Mais → Configurações → Dados e permissões», veja opções de exportação e transferência. Salve seus dados antes de reinstalar. A prática normal funciona offline e salva os resultados no dispositivo. Classificações e sincronização podem trocar dados com o servidor.",
    ),
    synapse: (
      title: "Synapse",
      body: "Se o Synapse estiver ligado, toque no gato da barra superior. Ele mostra um resumo e sugere o que praticar usando os dados disponíveis das suas sessões.",
    ),
    coach: (
      title: "Área do professor",
      body: "Em «Mais», abra a área de ensino e atividades e entre na conta. O aluno se conecta por convite e escolhe quais resultados compartilhar. A prática individual funciona sem conta.",
    ),
  ),
  'tr': HelpGuide(
    training: [
      (
        title: "Başlangıç",
        body: "«Alıştırma» bölümünü açıp bir mod seçin. Klavyeye bakmadan yazmayı öğreniyorsanız yazma kursuyla başlayın. Yazmaya alışkınsanız ısınmayı veya serbest alıştırmayı deneyin. Hız ve doğruluğu ölçmek için yazma testini kullanın. Gösterilen tuşu izleyin ve önce doğru yazmaya odaklanın.",
      ),
      (
        title: "Alıştırma, kitaplık ve kendi metniniz",
        body: "«Alıştırma» bölümünde kitaplıktan bir koleksiyon seçin ve gösterilen metni yazın. Kendi içeriğinizle çalışmak için özel metin seçeneğini kullanın. Akış seçeneği alıştırmanın satırlarını birleştirir. Harflere odaklanmak için noktalama işaretlerini kaldırın, rakam çalışmak için sayı koleksiyonunu seçin.",
      ),
      (
        title: "Yazma kursu",
        body: "Kursu «Alıştırma» bölümünden açın veya «Bugün» ekranından devam edin. Açık bir derse başlayın, her satırı yazın ve vurgulanan tuşları izleyin. Dersleri tamamladıkça yenileri açılır. Yeni tuşlarda sık hata yapıyorsanız son rahat tamamladığınız dersi tekrarlayın.",
      ),
      (
        title: "Yapay zekâ eğitimi ve zorlandığınız tuşlar",
        body: "Yapay zekâ eğitimi yazma istatistiklerinize göre alıştırma seçer. Henüz az veri varsa önce birkaç normal alıştırma tamamlayın. «İlerleme» bölümünde zorlandığınız tuşları açın. Harita cihazın ortak tuş istatistiklerini kullanır. Altındaki sonuçlar seçili profile ve dile aittir. Bu tuşlara odaklanan bir alıştırma başlatın.",
      ),
      (
        title: "Ezberden ve Hafıza",
        body: "Ezberden yazma modunda bir metin seçip ipuçları azaldıkça yazmaya devam edin. Hafıza modunda ekrandaki sözcükleri aklınızda tutun ve gizlendiklerinde yazın. İlerledikçe diziler uzayabilir.",
      ),
      (
        title: "Yazma testi ve sonuçlar",
        body: "1, 5 veya 10 dakika seçin ve süre bitene kadar yazın. Sonuçlar hızı, doğruluğu ve hataları gösterir. Seçenek varsa sertifikayı PNG olarak kaydedin. WPM hesabında beş karakter bir standart sözcüktür. Brüt WPM hatalar dahil tüm girdileri, net WPM yalnızca doğru girdileri sayar. Doğruluk, doğru girdilerin oranıdır. Aynı mod, dil ve süredeki sonuçları karşılaştırın.",
      ),
      (
        title: "Yarışma ve TypeRacer",
        body: "Alfabe ileri veya geri, sözcükler, sayılar ya da sprint gibi bir disiplin seçin. Yerel yarışlar çevrimdışı çalışır. Çevrimiçi sıralamalar ve meydan okumalar bağlantıya ve hizmete bağlıdır. Dünya yarışmaları açıksa TypeRacer’ı açabilirsiniz. TypeRacer yarışları kendi sitesinde yapılır ve orada sayılır.",
      ),
      (
        title: "Yazan Kedi",
        body: "«Alıştırma» bölümünden çocuk modunu açın. Çocuklar vurgulanan harfleri izleyip kısa seviyeleri geçer ve yıldız kazanır. Tuşları rahatça bulana kadar seviyeyi tekrarlayın. Varsa sesli ipuçlarını ayarlardan açın.",
      ),
    ],
    languages: (
      title: "Diller ve klavye",
      body: "«Daha fazla → Ayarlar → Diller» yolunu açın. Arayüz dili menüleri ve düğmeleri, alıştırma dili ise metinleri değiştirir. Alıştırma listesinde mevcut metinlerin dilleri görünür. Giriş ayarlarında fiziksel klavyenize uyan düzeni seçin ve gerekirse tuş ipuçlarını açın. Telefonda fiziksel klavye kullanmak yazmayı kolaylaştırır.",
    ),
    linkedLanguages: (
      title: "Diller ve klavye",
      body: "«Daha fazla → Ayarlar → Diller» yolunu açın. Bu sürümde arayüz dili alıştırma dilini izler. Giriş ayarlarında klavyenize uyan düzeni seçin, gerekirse tuş ipuçlarını açın. Telefonda fiziksel klavye kullanmak yazmayı kolaylaştırır.",
    ),
    progress: (
      title: "İlerleme, kayıt ve internet",
      body: "«İlerleme» bölümünde geçmişi ve son sonuçları görün. «Daha fazla → Ayarlar» içindeki veri ve izinler bölümünde dışa aktarma ve taşıma seçeneklerini kontrol edin. Yeniden yüklemeden önce verilerinizi kaydedin. Normal alıştırma çevrimdışı çalışır ve sonuçlar cihazda saklanır. Çevrimiçi sıralamalar ve eşitleme sunucuyla veri alışverişi yapabilir.",
    ),
    synapse: (
      title: "Synapse",
      body: "Synapse açıksa üst çubuktaki kediye dokunun. Çalışmalarınızın özetini gösterir ve mevcut alıştırma verilerine göre bir sonraki adımı önerir.",
    ),
    coach: (
      title: "Öğretmen alanı",
      body: "«Daha fazla» bölümünden öğretmen ve ödev alanını açıp oturum açın. Öğrenciler bir davetle bağlanır ve hangi sonuçları paylaşacaklarını seçer. Bireysel alıştırma için hesap gerekmez.",
    ),
  ),
  'ja': HelpGuide(
    training: [
      (
        title: "はじめに",
        body: "「練習」でモードを選びます。手元を見ずに打つ練習が初めてならタイピングコースから始めましょう。慣れている方はウォームアップや通常の練習を選べます。速度と正確さを測るにはタイピングテストを使います。表示されたキーを確認し、まず正確さを優先してください。",
      ),
      (
        title: "練習、ライブラリ、自分のテキスト",
        body: "「練習」でライブラリの教材を選び、表示されたテキストを入力します。自分の文章も練習に使えます。フローを使うと練習の行をつなげて入力できます。文字に集中したいときは句読点を外し、数字を練習したいときは数字の教材を選びます。",
      ),
      (
        title: "タイピングコース",
        body: "「練習」でコースを開くか、「今日」から続けます。利用できるレッスンを開き、光っているキーを目安に一行ずつ入力します。レッスンを完了すると次が開きます。新しいキーでミスが続くなら、無理なくできたレッスンを繰り返しましょう。",
      ),
      (
        title: "AIトレーニングと苦手なキー",
        body: "AIトレーニングは入力の統計に合わせて練習を選びます。データが少ないときは、普通の練習をいくつか完了してください。「進捗」から苦手なキーの画面を開きます。マップは端末共通のキー統計を使い、その下には選んだプロフィールと言語の結果が表示されます。苦手なキーに絞った練習を始められます。",
      ),
      (
        title: "暗記入力と記憶",
        body: "暗記入力では教材を選び、ヒントが少しずつ消える中で入力します。記憶モードでは、表示された単語を覚え、隠れてから入力します。進むにつれて単語の列が長くなることがあります。",
      ),
      (
        title: "タイピングテストと結果",
        body: "1、5、10分から選び、時間が来るまで入力します。速度、正確さ、ミスが表示されます。証明書のボタンがあればPNGで保存できます。WPMは5文字を1語として計算します。Gross WPMはミスを含む入力、Net WPMは正しい入力だけで計算します。正確さは正しい入力の割合です。同じモード、言語、時間の結果を比べましょう。",
      ),
      (
        title: "タイピング競技とTypeRacer",
        body: "アルファベット順・逆順、単語、数字、スプリントから種目を選びます。ローカルの競技はオフラインでも使えます。オンラインランキングや対戦は回線とサービスの状況に左右されます。世界大会の項目が表示されていれば、そこからTypeRacerを開けます。TypeRacerのレースは同サービスのサイトで行われ、そこで記録されます。",
      ),
      (
        title: "子ども向けタイピング",
        body: "「練習」から猫の子ども向けモードを開きます。目印の文字を入力して短いレベルをクリアすると星がもらえます。無理のない速さで取り組み、キーを見つけやすくなるまで同じレベルを繰り返します。音声ヒントに対応している場合は設定でオンにできます。",
      ),
    ],
    languages: (
      title: "言語とキーボード",
      body: "「その他 → 設定 → 言語」を開きます。表示言語はメニューやボタンを、練習の言語はテキストを切り替えます。練習には教材がある言語が表示されます。入力設定で実際のキーボードに合う配列を選び、必要に応じてキーヒントをオンにしてください。スマートフォンでは外付けキーボードが便利です。",
    ),
    linkedLanguages: (
      title: "言語とキーボード",
      body: "「その他 → 設定 → 言語」を開きます。このバージョンでは表示言語が練習の言語に連動します。入力設定でキーボードに合う配列を選び、必要ならキーヒントをオンにします。スマートフォンでは外付けキーボードが便利です。",
    ),
    progress: (
      title: "進捗、保存、インターネット",
      body: "「進捗」で履歴や最近の結果を確認できます。「その他 → 設定」のデータと権限でエクスポートや移行の方法を確認し、再インストール前に必要なデータを保存してください。通常の練習はオフラインで使え、結果は端末に保存されます。ランキングや同期はサーバーとデータをやり取りすることがあります。",
    ),
    synapse: (
      title: "シナプス",
      body: "シナプスを有効にしている場合は、上部の猫をタップします。練習の概要を表示し、利用できる記録をもとに次に取り組む練習を提案します。",
    ),
    coach: (
      title: "講師と課題",
      body: "「その他」の講師と課題の項目を開いてログインしてください。生徒は招待を受けて講師とつながり、共有する結果を選べます。自主練習はアカウントなしで使えます。",
    ),
  ),
  'id': HelpGuide(
    training: [
      (
        title: "Memulai",
        body: "Buka «Latihan» dan pilih mode. Jika baru belajar mengetik tanpa melihat papan ketik, mulailah dari kursus. Jika sudah terbiasa, coba pemanasan atau latihan bebas. Gunakan tes mengetik untuk mengukur kecepatan dan akurasi. Ikuti petunjuk tombol dan utamakan akurasi.",
      ),
      (
        title: "Latihan, pustaka, dan teks sendiri",
        body: "Di «Latihan», pilih koleksi di pustaka dan ketik teks yang ditampilkan. Gunakan teks sendiri untuk berlatih dengan materi pilihan Anda. Mode mengalir menggabungkan baris dalam latihan. Hilangkan tanda baca untuk berfokus pada huruf, atau pilih koleksi angka untuk melatih digit.",
      ),
      (
        title: "Kursus mengetik",
        body: "Buka kursus di «Latihan» atau lanjutkan dari «Hari ini». Pilih pelajaran yang tersedia, ketik setiap baris, dan ikuti tombol yang disorot. Pelajaran berikutnya terbuka setelah Anda menyelesaikan pelajaran sebelumnya. Ulangi pelajaran terakhir yang sudah dikuasai jika tombol baru sering menyebabkan kesalahan.",
      ),
      (
        title: "Pelatihan AI dan tombol yang sulit",
        body: "Pelatihan AI memilih latihan berdasarkan statistik mengetik Anda. Jika data masih sedikit, selesaikan beberapa latihan biasa. Di «Progres», buka bagian tombol yang sulit. Peta memakai statistik tombol bersama pada perangkat. Hasil di bawahnya sesuai profil dan bahasa yang dipilih. Mulai latihan untuk tombol tersebut.",
      ),
      (
        title: "Hafalan dan Ingatan",
        body: "Dalam mode hafalan, pilih teks lalu ketik saat petunjuk berangsur berkurang. Dalam mode ingatan, ingat kata di layar dan ketik setelah kata disembunyikan. Urutannya dapat bertambah panjang seiring kemajuan.",
      ),
      (
        title: "Tes mengetik dan hasil",
        body: "Pilih 1, 5, atau 10 menit dan ketik sampai waktunya habis. Lihat kecepatan, akurasi, dan kesalahan. Jika tersedia, simpan sertifikat dalam format PNG. WPM menggunakan lima karakter sebagai satu kata standar. Gross WPM menghitung semua input termasuk kesalahan, sedangkan Net WPM hanya menghitung input yang benar. Akurasi adalah proporsi input yang benar. Bandingkan hasil dari mode, bahasa, dan durasi yang sama.",
      ),
      (
        title: "Kompetisi dan TypeRacer",
        body: "Pilih alfabet maju atau mundur, kata, angka, atau sprint. Balapan lokal dapat dimainkan tanpa internet. Peringkat dan tantangan daring bergantung pada koneksi dan layanan. Jika kompetisi dunia tersedia, buka TypeRacer dari sana. Balapan TypeRacer berlangsung dan tercatat di situs mereka.",
      ),
      (
        title: "Kucing pengetik",
        body: "Buka mode anak di «Latihan». Anak mengetik huruf yang disorot, menyelesaikan level singkat, dan mendapatkan bintang. Ulangi level sampai mudah menemukan tombolnya. Jika tersedia, aktifkan petunjuk suara di pengaturan.",
      ),
    ],
    languages: (
      title: "Bahasa dan papan ketik",
      body: "Buka «Lainnya → Pengaturan → Bahasa». Bahasa antarmuka mengubah menu dan tombol, sedangkan bahasa latihan mengubah teks. Daftar latihan menampilkan bahasa yang memiliki materi. Di pengaturan input, pilih tata letak yang cocok dengan papan ketik Anda dan aktifkan petunjuk jika perlu. Papan ketik fisik membantu saat memakai ponsel.",
    ),
    linkedLanguages: (
      title: "Bahasa dan papan ketik",
      body: "Buka «Lainnya → Pengaturan → Bahasa». Dalam versi ini, bahasa antarmuka mengikuti bahasa latihan. Di pengaturan input, pilih tata letak yang cocok dan aktifkan petunjuk jika perlu. Papan ketik fisik membantu saat memakai ponsel.",
    ),
    progress: (
      title: "Progres, penyimpanan, dan internet",
      body: "Di «Progres», lihat riwayat dan hasil terbaru. Di bagian data dan izin pada «Lainnya → Pengaturan», periksa opsi ekspor dan pemindahan. Simpan data sebelum memasang ulang aplikasi. Latihan biasa bisa digunakan tanpa internet dan hasilnya disimpan di perangkat. Peringkat daring dan sinkronisasi dapat bertukar data dengan server.",
    ),
    synapse: (
      title: "Synapse",
      body: "Jika Synapse aktif, ketuk kucing di bilah atas. Synapse menampilkan ringkasan dan menyarankan latihan berikutnya berdasarkan data sesi yang tersedia.",
    ),
    coach: (
      title: "Ruang pengajar",
      body: "Buka bagian pengajar dan tugas di «Lainnya» lalu masuk. Siswa terhubung dengan pengajar lewat undangan dan memilih hasil yang akan dibagikan. Latihan mandiri dapat dilakukan tanpa akun.",
    ),
  ),
  'ko': HelpGuide(
    training: [
      (
        title: "시작하기",
        body: "‘연습’에서 모드를 선택하세요. 키보드를 보지 않고 입력하는 법을 배우려면 타자 과정부터 시작하세요. 익숙하다면 준비 운동이나 일반 연습을 해 보세요. 속도와 정확도는 타자 테스트에서 측정할 수 있습니다. 표시된 키를 따르고 먼저 정확하게 입력하는 데 집중하세요.",
      ),
      (
        title: "연습, 자료실, 내 텍스트",
        body: "‘연습’에서 자료 모음을 선택해 표시된 글을 입력하세요. 직접 고른 글로도 연습할 수 있습니다. 연속 입력 설정은 연습의 여러 줄을 이어 줍니다. 글자에 집중하려면 문장부호를 빼고, 숫자를 연습하려면 숫자 자료를 고르세요.",
      ),
      (
        title: "타자 과정",
        body: "‘연습’에서 과정을 열거나 ‘오늘’에서 이어서 하세요. 이용 가능한 레슨을 열고 강조된 키를 따라 한 줄씩 입력합니다. 레슨을 마치면 다음 레슨이 열립니다. 새로운 키에서 실수가 잦다면 마지막으로 편하게 마친 레슨을 반복하세요.",
      ),
      (
        title: "AI 훈련과 어려운 키",
        body: "AI 훈련은 타자 통계에 맞춰 연습을 고릅니다. 데이터가 적다면 먼저 일반 연습을 몇 번 완료하세요. ‘진행 상황’에서 어려운 키를 확인할 수 있습니다. 지도는 기기의 공통 키 통계를 사용하고, 아래 결과는 선택한 프로필과 언어에 해당합니다. 어려운 키에 집중하는 연습을 시작할 수 있습니다.",
      ),
      (
        title: "암기 입력과 기억력",
        body: "암기 입력에서는 글을 고르고 힌트가 점차 사라지는 동안 입력하세요. 기억력 모드에서는 표시된 단어를 기억했다가 숨겨지면 입력합니다. 진행에 따라 단어의 수가 늘어날 수 있습니다.",
      ),
      (
        title: "타자 테스트와 결과",
        body: "1분, 5분, 10분 중에서 고르고 시간이 끝날 때까지 입력하세요. 결과에서 속도, 정확도, 오류를 확인합니다. 인증서 버튼이 표시되면 PNG로 저장할 수 있습니다. WPM은 다섯 문자를 표준 단어 하나로 계산합니다. Gross WPM은 오류를 포함한 입력, Net WPM은 올바른 입력만 계산합니다. 정확도는 올바른 입력의 비율입니다. 같은 모드, 언어, 시간의 결과를 비교하세요.",
      ),
      (
        title: "타자 대회와 TypeRacer",
        body: "알파벳 순방향·역방향, 단어, 숫자, 스프린트 중에서 고르세요. 로컬 경기는 오프라인으로 할 수 있습니다. 온라인 순위표와 도전은 연결 및 서비스 상태에 따라 달라집니다. 세계 대회 메뉴가 있으면 TypeRacer를 열 수 있습니다. TypeRacer 경기는 해당 사이트에서 진행되며 그곳에 기록됩니다.",
      ),
      (
        title: "타자 고양이",
        body: "‘연습’에서 어린이 모드를 여세요. 강조된 글자를 입력하고 짧은 레벨을 마치면 별을 받을 수 있습니다. 편한 속도로 진행하고 키를 쉽게 찾을 때까지 같은 레벨을 반복하세요. 음성 안내를 지원하는 경우 설정에서 켤 수 있습니다.",
      ),
    ],
    languages: (
      title: "언어와 키보드",
      body: "‘더보기 → 설정 → 언어’를 여세요. 인터페이스 언어는 메뉴와 버튼을, 연습 언어는 입력할 글을 바꿉니다. 연습 목록에는 자료가 있는 언어가 표시됩니다. 입력 설정에서 실제 키보드에 맞는 배열을 고르고 필요하면 키 힌트를 켜세요. 휴대폰에서는 외장 키보드가 도움이 됩니다.",
    ),
    linkedLanguages: (
      title: "언어와 키보드",
      body: "‘더보기 → 설정 → 언어’를 여세요. 이 버전에서는 인터페이스 언어가 연습 언어를 따릅니다. 입력 설정에서 키보드에 맞는 배열을 고르고 필요하면 키 힌트를 켜세요. 휴대폰에서는 외장 키보드가 도움이 됩니다.",
    ),
    progress: (
      title: "진행 상황, 저장, 인터넷",
      body: "‘진행 상황’에서 기록과 최근 결과를 확인하세요. ‘더보기 → 설정’의 데이터 및 권한에서 내보내기와 이전 방법을 확인하고, 다시 설치하기 전에 필요한 데이터를 저장하세요. 일반 연습은 오프라인으로 사용할 수 있으며 결과는 기기에 저장됩니다. 온라인 순위표와 동기화는 서버와 데이터를 주고받을 수 있습니다.",
    ),
    synapse: (
      title: "시냅스",
      body: "시냅스가 켜져 있으면 상단의 고양이를 누르세요. 연습을 요약해서 보여 주고 기록을 바탕으로 다음 연습을 제안합니다.",
    ),
    coach: (
      title: "교사와 과제",
      body: "‘더보기’에서 교사와 과제 메뉴를 열고 로그인하세요. 학생은 초대를 받아 교사와 연결하고 공유할 결과를 고를 수 있습니다. 혼자 연습할 때는 계정이 필요하지 않습니다.",
    ),
  ),
};
