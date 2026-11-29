// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

/// The Vertus page's own words: a conversation with Vertus (the VERTUS hub's
/// Claude agent) and the screen of its own computer. Everything the agent
/// pages share (Send, Copy, Clear) stays in `NotchHermesChatStrings`; only
/// what names Vertus, its server and its screen lives here. "Vertus" and
/// "VERTUS" are names and stay as they are in every language.
struct NotchVertusHubChatStrings {
    let title: String
    let description: String
    let enable: String
    let connecting: String
    let placeholder: String
    let emptyTitle: String
    let emptySubtitle: String
    let reachedOut: String
    /// Why the agent could not answer; `%1$@` is the reason.
    let unreachableFormat: String
    let waiting: String
    let stopped: String
    /// The screen panel and its band button.
    let showScreen: String
    let hideScreen: String
    /// The chosen agent has no VM; `%1$@` is its name.
    let noGuestFormat: String
    let guestOff: String
    let guestNone: String
    /// Vertus's server (over Tailscale) did not answer.
    let serverUnreachable: String
    /// The desktop of Vertus's server, which is always on, is not answering.
    let displayDown: String
    let boot: String
    let shutDown: String
    let booting: String
    let shuttingDown: String
    let waitingForScreen: String
    let takeControl: String
    let handBack: String
    let agentHasControl: String
    let youHaveControl: String
    let heldElsewhere: String
    let screen: String
    /// The Command Bar's row that opens the page.
    let openPage: String
    /// The Command Bar's row that sends what follows its name to Vertus.
    let ask: String
    let askHint: String
    /// Beside the camera while an approval waits and the island is closed.
    let approvalWaiting: String

    func noGuest(_ agent: String) -> String { String(format: noGuestFormat, agent) }

    /// The shared chat page's words with Vertus's in place of Hermes's.
    func chat(_ base: NotchHermesChatStrings) -> NotchHermesChatStrings {
        var words = base
        words.title = title
        words.description = description
        words.enable = enable
        words.connecting = connecting
        words.placeholder = placeholder
        words.emptyTitle = emptyTitle
        words.emptySubtitle = emptySubtitle
        words.thinking = waiting
        words.stopped = stopped
        words.unreachableFormat = unreachableFormat
        words.reachedOut = reachedOut
        words.reachedOutFormat = "\(reachedOut) · %1$@"
        return words
    }
}

extension FeatureStrings {
    static func notchVertusHubChat(_ language: AppLanguage) -> NotchVertusHubChatStrings {
        switch language {
        case .enUS: return .enUS
        case .ptBR: return .ptBR
        case .es: return .es
        case .sk: return .sk
        case .de: return .de
        case .fr: return .fr
        case .it: return .it
        case .ru: return .ru
        case .tr: return .tr
        case .ja: return .ja
        case .ko: return .ko
        case .uk: return .uk
        case .zhHans: return .zhHans
        case .zhTW: return .zhTW
        case .zhHK: return .zhHK
        }
    }
}

extension NotchVertusHubChatStrings {
    static let enUS = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "Talk to Vertus from the island and watch the desktop of its own computer, taking control of it when you need to. Vertus runs on its own server, reached over Tailscale, or on the VERTUS hub on this Mac.",
        enable: "Show Vertus in the island",
        connecting: "Connecting to the VERTUS hub…",
        placeholder: "Message the agent…",
        emptyTitle: "Talk to Vertus",
        emptySubtitle: "Its replies and the approvals it asks for show here.",
        reachedOut: "The agent wrote",
        unreachableFormat: "The agent could not answer: %1$@",
        waiting: "Thinking",
        stopped: "Stopped.",
        showScreen: "Show the agent’s screen",
        hideScreen: "Hide the agent’s screen",
        noGuestFormat: "%1$@ has no computer of its own. Give it a VM in the hub to watch it work here.",
        guestOff: "The agent’s computer is off.",
        guestNone: "The agent’s computer has not been set up yet. Starting it sets it up, which can take a few minutes.",
        serverUnreachable: "Vertus’s server can’t be reached. Check that Tailscale is connected.",
        displayDown: "Vertus’s desktop on its server isn’t answering.",
        boot: "Start",
        shutDown: "Shut Down",
        booting: "Starting… this can take a minute or more.",
        shuttingDown: "Shutting down…",
        waitingForScreen: "Waiting for the screen…",
        takeControl: "Take Control",
        handBack: "Hand Back",
        agentHasControl: "Watching. The agent has control.",
        youHaveControl: "You have control. Press Esc or Hand Back to return it.",
        heldElsewhere: "Someone has taken control of this screen.",
        screen: "The agent’s screen",
        openPage: "Open Vertus",
        ask: "Ask Vertus",
        askHint: "Type your question after the name",
        approvalWaiting: "Vertus needs your OK"
    )

    static let ptBR = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "Converse com o Vertus pela ilha e acompanhe a área de trabalho do computador dele, assumindo o controle quando precisar. O Vertus roda no próprio servidor, acessado pelo Tailscale, ou no hub VERTUS deste Mac.",
        enable: "Mostrar o Vertus na ilha",
        connecting: "Conectando ao hub VERTUS…",
        placeholder: "Mensagem para o agente…",
        emptyTitle: "Converse com o Vertus",
        emptySubtitle: "As respostas dele e as aprovações que ele pedir aparecem aqui.",
        reachedOut: "O agente escreveu",
        unreachableFormat: "O agente não conseguiu responder: %1$@",
        waiting: "Pensando",
        stopped: "Parado.",
        showScreen: "Mostrar a tela do agente",
        hideScreen: "Ocultar a tela do agente",
        noGuestFormat: "%1$@ não tem computador próprio. Dê a ele uma VM no hub para vê-lo trabalhar aqui.",
        guestOff: "O computador do agente está desligado.",
        guestNone: "O computador do agente ainda não foi configurado. Iniciá-lo faz a configuração, o que pode levar alguns minutos.",
        serverUnreachable: "Não foi possível acessar o servidor do Vertus. Verifique se o Tailscale está conectado.",
        displayDown: "A área de trabalho do Vertus no servidor não está respondendo.",
        boot: "Iniciar",
        shutDown: "Desligar",
        booting: "Iniciando… isso pode levar um minuto ou mais.",
        shuttingDown: "Desligando…",
        waitingForScreen: "Aguardando a tela…",
        takeControl: "Assumir Controle",
        handBack: "Devolver",
        agentHasControl: "Assistindo. O agente está no controle.",
        youHaveControl: "Você está no controle. Pressione Esc ou Devolver para devolvê-lo.",
        heldElsewhere: "Alguém assumiu o controle desta tela.",
        screen: "Tela do agente",
        openPage: "Abrir o Vertus",
        ask: "Perguntar ao Vertus",
        askHint: "Digite sua pergunta depois do nome",
        approvalWaiting: "O Vertus precisa da sua permissão"
    )

    static let es = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "Habla con Vertus desde la isla y mira el escritorio de su propia computadora, tomando el control cuando lo necesites. Vertus funciona en su propio servidor, a través de Tailscale, o en el hub VERTUS de este Mac.",
        enable: "Mostrar Vertus en la isla",
        connecting: "Conectando con el hub VERTUS…",
        placeholder: "Mensaje para el agente…",
        emptyTitle: "Habla con Vertus",
        emptySubtitle: "Sus respuestas y las aprobaciones que pida aparecen aquí.",
        reachedOut: "El agente escribió",
        unreachableFormat: "El agente no pudo responder: %1$@",
        waiting: "Pensando",
        stopped: "Detenido.",
        showScreen: "Mostrar la pantalla del agente",
        hideScreen: "Ocultar la pantalla del agente",
        noGuestFormat: "%1$@ no tiene computadora propia. Dale una VM en el hub para verlo trabajar aquí.",
        guestOff: "La computadora del agente está apagada.",
        guestNone: "La computadora del agente aún no está configurada. Al iniciarla se configura, lo que puede tardar unos minutos.",
        serverUnreachable: "No se puede acceder al servidor de Vertus. Comprueba que Tailscale esté conectado.",
        displayDown: "El escritorio de Vertus en su servidor no responde.",
        boot: "Iniciar",
        shutDown: "Apagar",
        booting: "Iniciando… puede tardar un minuto o más.",
        shuttingDown: "Apagando…",
        waitingForScreen: "Esperando la pantalla…",
        takeControl: "Tomar el control",
        handBack: "Devolver",
        agentHasControl: "Observando. El agente tiene el control.",
        youHaveControl: "Tienes el control. Pulsa Esc o Devolver para devolverlo.",
        heldElsewhere: "Alguien ha tomado el control de esta pantalla.",
        screen: "Pantalla del agente",
        openPage: "Abrir Vertus",
        ask: "Preguntar a Vertus",
        askHint: "Escribe tu pregunta después del nombre",
        approvalWaiting: "Vertus necesita tu permiso"
    )

    static let sk = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "Rozprávajte sa z ostrova s agentom Vertus a sledujte plochu jeho vlastného počítača, a keď treba, prevezmite nad ňou kontrolu. Vertus beží na vlastnom serveri dostupnom cez Tailscale alebo na hube VERTUS na tomto Macu.",
        enable: "Zobraziť Vertus v ostrove",
        connecting: "Pripája sa k hubu VERTUS…",
        placeholder: "Správa agentovi…",
        emptyTitle: "Rozprávajte sa s agentom Vertus",
        emptySubtitle: "Jeho odpovede a schválenia, o ktoré žiada, sa zobrazia tu.",
        reachedOut: "Agent napísal",
        unreachableFormat: "Agent nemohol odpovedať: %1$@",
        waiting: "Premýšľa",
        stopped: "Zastavené.",
        showScreen: "Zobraziť obrazovku agenta",
        hideScreen: "Skryť obrazovku agenta",
        noGuestFormat: "%1$@ nemá vlastný počítač. Pridajte mu v hube VM, aby ste ho tu videli pracovať.",
        guestOff: "Počítač agenta je vypnutý.",
        guestNone: "Počítač agenta ešte nie je nastavený. Spustenie ho nastaví, čo môže trvať niekoľko minút.",
        serverUnreachable: "Server agenta Vertus je nedostupný. Skontrolujte, či je Tailscale pripojený.",
        displayDown: "Plocha agenta Vertus na jeho serveri neodpovedá.",
        boot: "Spustiť",
        shutDown: "Vypnúť",
        booting: "Spúšťa sa… môže to trvať minútu aj viac.",
        shuttingDown: "Vypína sa…",
        waitingForScreen: "Čaká sa na obrazovku…",
        takeControl: "Prevziať kontrolu",
        handBack: "Vrátiť",
        agentHasControl: "Sledujete. Kontrolu má agent.",
        youHaveControl: "Kontrolu máte vy. Vrátite ju klávesom Esc alebo tlačidlom Vrátiť.",
        heldElsewhere: "Niekto prevzal kontrolu nad touto obrazovkou.",
        screen: "Obrazovka agenta",
        openPage: "Otvoriť Vertus",
        ask: "Opýtať sa Vertusa",
        askHint: "Otázku napíšte za názov",
        approvalWaiting: "Vertus potrebuje váš súhlas"
    )

    static let de = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "Sprich aus der Insel mit Vertus und sieh dem Desktop seines eigenen Computers zu – und übernimm ihn, wenn nötig. Vertus läuft auf seinem eigenen Server, erreichbar über Tailscale, oder auf dem VERTUS-Hub dieses Macs.",
        enable: "Vertus in der Insel zeigen",
        connecting: "Verbinde mit dem VERTUS-Hub…",
        placeholder: "Nachricht an den Agenten…",
        emptyTitle: "Sprich mit Vertus",
        emptySubtitle: "Seine Antworten und die Freigaben, um die er bittet, erscheinen hier.",
        reachedOut: "Der Agent schrieb",
        unreachableFormat: "Der Agent konnte nicht antworten: %1$@",
        waiting: "Denkt nach",
        stopped: "Gestoppt.",
        showScreen: "Bildschirm des Agenten zeigen",
        hideScreen: "Bildschirm des Agenten ausblenden",
        noGuestFormat: "%1$@ hat keinen eigenen Computer. Gib ihm im Hub eine VM, um ihm hier bei der Arbeit zuzusehen.",
        guestOff: "Der Computer des Agenten ist aus.",
        guestNone: "Der Computer des Agenten ist noch nicht eingerichtet. Beim Starten wird er eingerichtet, was einige Minuten dauern kann.",
        serverUnreachable: "Der Server von Vertus ist nicht erreichbar. Prüfe, ob Tailscale verbunden ist.",
        displayDown: "Der Desktop von Vertus auf seinem Server antwortet nicht.",
        boot: "Starten",
        shutDown: "Ausschalten",
        booting: "Startet… das kann eine Minute oder länger dauern.",
        shuttingDown: "Wird ausgeschaltet…",
        waitingForScreen: "Warte auf den Bildschirm…",
        takeControl: "Steuern",
        handBack: "Zurückgeben",
        agentHasControl: "Zuschauen. Der Agent hat die Kontrolle.",
        youHaveControl: "Du hast die Kontrolle. Drück Esc oder „Zurückgeben“, um sie abzugeben.",
        heldElsewhere: "Jemand hat die Kontrolle über diesen Bildschirm übernommen.",
        screen: "Bildschirm des Agenten",
        openPage: "Vertus öffnen",
        ask: "Vertus fragen",
        askHint: "Frage nach dem Namen eingeben",
        approvalWaiting: "Vertus braucht dein OK"
    )

    static let fr = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "Discutez avec Vertus depuis l’îlot et regardez le bureau de son propre ordinateur, en en prenant le contrôle si besoin. Vertus tourne sur son propre serveur, joint via Tailscale, ou sur le hub VERTUS de ce Mac.",
        enable: "Afficher Vertus dans l’îlot",
        connecting: "Connexion au hub VERTUS…",
        placeholder: "Message à l’agent…",
        emptyTitle: "Parlez à Vertus",
        emptySubtitle: "Ses réponses et les autorisations qu’il demande s’affichent ici.",
        reachedOut: "L’agent a écrit",
        unreachableFormat: "L’agent n’a pas pu répondre : %1$@",
        waiting: "Réflexion",
        stopped: "Arrêté.",
        showScreen: "Afficher l’écran de l’agent",
        hideScreen: "Masquer l’écran de l’agent",
        noGuestFormat: "%1$@ n’a pas d’ordinateur à lui. Donnez-lui une VM dans le hub pour le voir travailler ici.",
        guestOff: "L’ordinateur de l’agent est éteint.",
        guestNone: "L’ordinateur de l’agent n’est pas encore configuré. Le démarrer le configure, ce qui peut prendre quelques minutes.",
        serverUnreachable: "Le serveur de Vertus est injoignable. Vérifiez que Tailscale est connecté.",
        displayDown: "Le bureau de Vertus sur son serveur ne répond pas.",
        boot: "Démarrer",
        shutDown: "Éteindre",
        booting: "Démarrage… cela peut prendre une minute ou plus.",
        shuttingDown: "Extinction…",
        waitingForScreen: "En attente de l’écran…",
        takeControl: "Prendre le contrôle",
        handBack: "Rendre la main",
        agentHasControl: "Observation. L’agent a le contrôle.",
        youHaveControl: "Vous avez le contrôle. Appuyez sur Échap ou Rendre la main pour le lui rendre.",
        heldElsewhere: "Quelqu’un a pris le contrôle de cet écran.",
        screen: "Écran de l’agent",
        openPage: "Ouvrir Vertus",
        ask: "Demander à Vertus",
        askHint: "Tapez votre question après le nom",
        approvalWaiting: "Vertus attend votre accord"
    )

    static let it = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "Parla con Vertus dall’isola e guarda la scrivania del suo computer, prendendone il controllo quando serve. Vertus gira sul suo server, raggiunto tramite Tailscale, o sull’hub VERTUS di questo Mac.",
        enable: "Mostra Vertus nell’isola",
        connecting: "Connessione all’hub VERTUS…",
        placeholder: "Messaggio all’agente…",
        emptyTitle: "Parla con Vertus",
        emptySubtitle: "Qui compaiono le sue risposte e le approvazioni che chiede.",
        reachedOut: "L’agente ha scritto",
        unreachableFormat: "L’agente non ha potuto rispondere: %1$@",
        waiting: "Sta pensando",
        stopped: "Interrotto.",
        showScreen: "Mostra lo schermo dell’agente",
        hideScreen: "Nascondi lo schermo dell’agente",
        noGuestFormat: "%1$@ non ha un computer suo. Assegnagli una VM nell’hub per guardarlo lavorare qui.",
        guestOff: "Il computer dell’agente è spento.",
        guestNone: "Il computer dell’agente non è ancora configurato. Avviarlo lo configura, e può richiedere qualche minuto.",
        serverUnreachable: "Impossibile raggiungere il server di Vertus. Controlla che Tailscale sia connesso.",
        displayDown: "La scrivania di Vertus sul suo server non risponde.",
        boot: "Avvia",
        shutDown: "Spegni",
        booting: "Avvio in corso… può richiedere un minuto o più.",
        shuttingDown: "Spegnimento…",
        waitingForScreen: "In attesa dello schermo…",
        takeControl: "Prendi il controllo",
        handBack: "Restituisci",
        agentHasControl: "Stai guardando. Il controllo è dell’agente.",
        youHaveControl: "Hai il controllo. Premi Esc o Restituisci per ridarlo all’agente.",
        heldElsewhere: "Qualcuno ha preso il controllo di questo schermo.",
        screen: "Schermo dell’agente",
        openPage: "Apri Vertus",
        ask: "Chiedi a Vertus",
        askHint: "Scrivi la domanda dopo il nome",
        approvalWaiting: "Vertus ha bisogno del tuo consenso"
    )

    static let ru = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "Общайтесь из острова с агентом Vertus и смотрите рабочий стол его собственного компьютера, беря управление на себя, когда нужно. Vertus работает на своём сервере, доступном через Tailscale, или в хабе VERTUS на этом Mac.",
        enable: "Показывать Vertus в острове",
        connecting: "Подключение к хабу VERTUS…",
        placeholder: "Сообщение агенту…",
        emptyTitle: "Общайтесь с агентом Vertus",
        emptySubtitle: "Здесь появятся его ответы и запросы на подтверждение.",
        reachedOut: "Агент написал",
        unreachableFormat: "Агент не смог ответить: %1$@",
        waiting: "Думает",
        stopped: "Остановлено.",
        showScreen: "Показать экран агента",
        hideScreen: "Скрыть экран агента",
        noGuestFormat: "У %1$@ нет своего компьютера. Выделите ему ВМ в хабе, чтобы видеть его работу здесь.",
        guestOff: "Компьютер агента выключен.",
        guestNone: "Компьютер агента ещё не настроен. При запуске он настроится, и это может занять несколько минут.",
        serverUnreachable: "Сервер агента Vertus недоступен. Проверьте, что Tailscale подключён.",
        displayDown: "Рабочий стол агента Vertus на сервере не отвечает.",
        boot: "Запустить",
        shutDown: "Выключить",
        booting: "Запуск… это может занять минуту или больше.",
        shuttingDown: "Выключение…",
        waitingForScreen: "Ожидание экрана…",
        takeControl: "Взять управление",
        handBack: "Вернуть",
        agentHasControl: "Наблюдение. Управляет агент.",
        youHaveControl: "Управляете вы. Нажмите Esc или «Вернуть», чтобы отдать управление.",
        heldElsewhere: "Кто-то взял управление этим экраном.",
        screen: "Экран агента",
        openPage: "Открыть Vertus",
        ask: "Спросить Vertus",
        askHint: "Введите вопрос после названия",
        approvalWaiting: "Vertus ждёт вашего разрешения"
    )

    static let tr = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "Adadan Vertus ile konuşun, kendi bilgisayarının masaüstünü izleyin ve gerektiğinde denetimi devralın. Vertus, Tailscale üzerinden ulaşılan kendi sunucusunda ya da bu Mac’teki VERTUS hub’ında çalışır.",
        enable: "Vertus’u adada göster",
        connecting: "VERTUS hub’ına bağlanılıyor…",
        placeholder: "Ajana mesaj…",
        emptyTitle: "Vertus ile konuşun",
        emptySubtitle: "Yanıtları ve istediği onaylar burada görünür.",
        reachedOut: "Ajan yazdı",
        unreachableFormat: "Ajan yanıt veremedi: %1$@",
        waiting: "Düşünüyor",
        stopped: "Durduruldu.",
        showScreen: "Ajanın ekranını göster",
        hideScreen: "Ajanın ekranını gizle",
        noGuestFormat: "%1$@ ajanının kendi bilgisayarı yok. Burada çalışırken izlemek için hub’da ona bir VM verin.",
        guestOff: "Ajanın bilgisayarı kapalı.",
        guestNone: "Ajanın bilgisayarı henüz kurulmadı. Başlatmak onu kurar; bu birkaç dakika sürebilir.",
        serverUnreachable: "Vertus’un sunucusuna ulaşılamıyor. Tailscale’in bağlı olduğunu kontrol edin.",
        displayDown: "Vertus’un sunucusundaki masaüstü yanıt vermiyor.",
        boot: "Başlat",
        shutDown: "Kapat",
        booting: "Başlatılıyor… bu bir dakika veya daha uzun sürebilir.",
        shuttingDown: "Kapatılıyor…",
        waitingForScreen: "Ekran bekleniyor…",
        takeControl: "Denetimi Al",
        handBack: "Geri Ver",
        agentHasControl: "İzleniyor. Denetim ajanda.",
        youHaveControl: "Denetim sizde. Geri vermek için Esc’ye veya Geri Ver’e basın.",
        heldElsewhere: "Bu ekranın denetimini biri devraldı.",
        screen: "Ajanın ekranı",
        openPage: "Vertus’u aç",
        ask: "Vertus’a sor",
        askHint: "Sorunuzu adın ardından yazın",
        approvalWaiting: "Vertus onayınızı bekliyor"
    )

    static let ja = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "アイランドからVertusと話し、Vertus専用コンピュータのデスクトップを見て、必要なときは操作を引き継げます。VertusはTailscale経由でつながる専用サーバー上、またはこのMacのVERTUSハブで動作します。",
        enable: "アイランドにVertusを表示",
        connecting: "VERTUSハブに接続中…",
        placeholder: "エージェントへのメッセージ…",
        emptyTitle: "Vertusと話す",
        emptySubtitle: "返信や承認のリクエストがここに表示されます。",
        reachedOut: "エージェントからのメッセージ",
        unreachableFormat: "エージェントが応答できませんでした: %1$@",
        waiting: "考え中",
        stopped: "停止しました。",
        showScreen: "エージェントの画面を表示",
        hideScreen: "エージェントの画面を隠す",
        noGuestFormat: "%1$@には専用のコンピュータがありません。作業の様子をここで見るには、ハブでVMを割り当ててください。",
        guestOff: "エージェントのコンピュータはオフです。",
        guestNone: "エージェントのコンピュータはまだセットアップされていません。起動するとセットアップされ、数分かかることがあります。",
        serverUnreachable: "Vertusのサーバーに接続できません。Tailscaleが接続されているか確認してください。",
        displayDown: "サーバー上のVertusのデスクトップが応答しません。",
        boot: "起動",
        shutDown: "システム終了",
        booting: "起動中…1分以上かかることがあります。",
        shuttingDown: "システム終了中…",
        waitingForScreen: "画面を待っています…",
        takeControl: "操作を引き継ぐ",
        handBack: "操作を返す",
        agentHasControl: "表示中。エージェントが操作しています。",
        youHaveControl: "あなたが操作中です。Escか「操作を返す」で戻します。",
        heldElsewhere: "誰かがこの画面の操作を引き継いでいます。",
        screen: "エージェントの画面",
        openPage: "Vertusを開く",
        ask: "Vertusに質問",
        askHint: "名前のあとに質問を入力",
        approvalWaiting: "Vertusが承認を待っています"
    )

    static let ko = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "아일랜드에서 Vertus와 대화하고, Vertus 전용 컴퓨터의 데스크탑을 지켜보다가 필요할 때 제어권을 가져올 수 있습니다. Vertus는 Tailscale로 연결되는 전용 서버나 이 Mac의 VERTUS 허브에서 실행됩니다.",
        enable: "아일랜드에 Vertus 표시",
        connecting: "VERTUS 허브에 연결 중…",
        placeholder: "에이전트에게 메시지…",
        emptyTitle: "Vertus와 대화하기",
        emptySubtitle: "답장과 요청한 승인이 여기에 표시됩니다.",
        reachedOut: "에이전트가 보낸 메시지",
        unreachableFormat: "에이전트가 답할 수 없음: %1$@",
        waiting: "생각 중",
        stopped: "중지됨.",
        showScreen: "에이전트 화면 보기",
        hideScreen: "에이전트 화면 가리기",
        noGuestFormat: "%1$@에게는 자체 컴퓨터가 없습니다. 여기서 작업을 보려면 허브에서 VM을 지정하세요.",
        guestOff: "에이전트의 컴퓨터가 꺼져 있습니다.",
        guestNone: "에이전트의 컴퓨터가 아직 설정되지 않았습니다. 시작하면 설정되며 몇 분 걸릴 수 있습니다.",
        serverUnreachable: "Vertus의 서버에 연결할 수 없습니다. Tailscale이 연결되어 있는지 확인하세요.",
        displayDown: "서버에 있는 Vertus의 데스크탑이 응답하지 않습니다.",
        boot: "시작",
        shutDown: "종료",
        booting: "시작 중… 1분 이상 걸릴 수 있습니다.",
        shuttingDown: "종료 중…",
        waitingForScreen: "화면을 기다리는 중…",
        takeControl: "제어권 가져오기",
        handBack: "돌려주기",
        agentHasControl: "지켜보는 중. 에이전트가 제어하고 있습니다.",
        youHaveControl: "직접 제어 중입니다. Esc 또는 ‘돌려주기’를 눌러 돌려주세요.",
        heldElsewhere: "누군가 이 화면의 제어권을 가져갔습니다.",
        screen: "에이전트 화면",
        openPage: "Vertus 열기",
        ask: "Vertus에게 묻기",
        askHint: "이름 뒤에 질문을 입력하세요",
        approvalWaiting: "Vertus가 승인을 기다립니다"
    )

    static let uk = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "Спілкуйтеся з острова з агентом Vertus і дивіться робочий стіл його власного компʼютера, беручи керування на себе, коли потрібно. Vertus працює на власному сервері, доступному через Tailscale, або в хабі VERTUS на цьому Mac.",
        enable: "Показувати Vertus в острові",
        connecting: "Підключення до хаба VERTUS…",
        placeholder: "Повідомлення агентові…",
        emptyTitle: "Спілкуйтеся з агентом Vertus",
        emptySubtitle: "Тут зʼявляться його відповіді та запити на схвалення.",
        reachedOut: "Агент написав",
        unreachableFormat: "Агент не зміг відповісти: %1$@",
        waiting: "Думає",
        stopped: "Зупинено.",
        showScreen: "Показати екран агента",
        hideScreen: "Сховати екран агента",
        noGuestFormat: "%1$@ не має власного компʼютера. Виділіть йому ВМ у хабі, щоб бачити його роботу тут.",
        guestOff: "Компʼютер агента вимкнено.",
        guestNone: "Компʼютер агента ще не налаштовано. Під час запуску його буде налаштовано, і це може тривати кілька хвилин.",
        serverUnreachable: "Сервер агента Vertus недоступний. Перевірте, чи підключено Tailscale.",
        displayDown: "Робочий стіл агента Vertus на сервері не відповідає.",
        boot: "Запустити",
        shutDown: "Вимкнути",
        booting: "Запуск… це може тривати хвилину чи довше.",
        shuttingDown: "Вимкнення…",
        waitingForScreen: "Очікування екрана…",
        takeControl: "Взяти керування",
        handBack: "Повернути",
        agentHasControl: "Спостереження. Керує агент.",
        youHaveControl: "Керуєте ви. Натисніть Esc або «Повернути», щоб віддати керування.",
        heldElsewhere: "Хтось узяв керування цим екраном.",
        screen: "Екран агента",
        openPage: "Відкрити Vertus",
        ask: "Запитати Vertus",
        askHint: "Введіть запитання після назви",
        approvalWaiting: "Vertus чекає на ваш дозвіл"
    )

    static let zhHans = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "在灵动岛中与 Vertus 对话，并查看它自己电脑的桌面，需要时还可以接管操作。Vertus 运行在它自己的服务器上（通过 Tailscale 连接），或运行在此 Mac 的 VERTUS 中枢上。",
        enable: "在灵动岛中显示 Vertus",
        connecting: "正在连接 VERTUS 中枢…",
        placeholder: "给智能体发消息…",
        emptyTitle: "与 Vertus 对话",
        emptySubtitle: "它的回复和请求的批准会显示在这里。",
        reachedOut: "智能体发来消息",
        unreachableFormat: "智能体无法回答：%1$@",
        waiting: "思考中",
        stopped: "已停止。",
        showScreen: "显示智能体的屏幕",
        hideScreen: "隐藏智能体的屏幕",
        noGuestFormat: "%1$@ 没有自己的电脑。在中枢中为它分配虚拟机，即可在这里看它工作。",
        guestOff: "智能体的电脑已关闭。",
        guestNone: "智能体的电脑尚未设置。启动时会进行设置，可能需要几分钟。",
        serverUnreachable: "无法连接到 Vertus 的服务器。请检查 Tailscale 是否已连接。",
        displayDown: "Vertus 服务器上的桌面没有响应。",
        boot: "启动",
        shutDown: "关机",
        booting: "正在启动…可能需要一分钟或更久。",
        shuttingDown: "正在关机…",
        waitingForScreen: "正在等待屏幕…",
        takeControl: "接管控制",
        handBack: "交还",
        agentHasControl: "正在观看。由智能体控制。",
        youHaveControl: "你正在控制。按 Esc 或“交还”即可交还。",
        heldElsewhere: "有人已接管此屏幕。",
        screen: "智能体的屏幕",
        openPage: "打开 Vertus",
        ask: "询问 Vertus",
        askHint: "在名称后输入问题",
        approvalWaiting: "Vertus 需要你的许可"
    )

    static let zhTW = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "在動態島中與 Vertus 對話，並查看它自己電腦的桌面，需要時還可以接管操作。Vertus 執行在它自己的伺服器上（透過 Tailscale 連線），或執行在此 Mac 的 VERTUS 中樞上。",
        enable: "在動態島中顯示 Vertus",
        connecting: "正在連線 VERTUS 中樞…",
        placeholder: "傳訊息給智能代理…",
        emptyTitle: "與 Vertus 對話",
        emptySubtitle: "它的回覆和請求的核准會顯示在這裡。",
        reachedOut: "智能代理傳來訊息",
        unreachableFormat: "智能代理無法回答：%1$@",
        waiting: "思考中",
        stopped: "已停止。",
        showScreen: "顯示智能代理的螢幕",
        hideScreen: "隱藏智能代理的螢幕",
        noGuestFormat: "%1$@ 沒有自己的電腦。在中樞中為它配置虛擬機器，即可在這裡看它工作。",
        guestOff: "智能代理的電腦已關閉。",
        guestNone: "智能代理的電腦尚未設定。啟動時會進行設定，可能需要幾分鐘。",
        serverUnreachable: "無法連線到 Vertus 的伺服器。請檢查 Tailscale 是否已連線。",
        displayDown: "Vertus 伺服器上的桌面沒有回應。",
        boot: "啟動",
        shutDown: "關機",
        booting: "正在啟動⋯可能需要一分鐘或更久。",
        shuttingDown: "正在關機⋯",
        waitingForScreen: "正在等待螢幕⋯",
        takeControl: "接管控制",
        handBack: "交還",
        agentHasControl: "正在觀看。由智能代理控制。",
        youHaveControl: "你正在控制。按 Esc 或「交還」即可交還。",
        heldElsewhere: "有人已接管此螢幕。",
        screen: "智能代理的螢幕",
        openPage: "打開 Vertus",
        ask: "詢問 Vertus",
        askHint: "在名稱後輸入問題",
        approvalWaiting: "Vertus 需要你的許可"
    )

    static let zhHK = NotchVertusHubChatStrings(
        title: "Vertus",
        description: "在動態島中與 Vertus 對話，並查看它自己電腦的桌面，需要時還可以接管操作。Vertus 運行在它自己的伺服器上（透過 Tailscale 連接），或運行在此 Mac 的 VERTUS 中樞上。",
        enable: "在動態島中顯示 Vertus",
        connecting: "正在連線 VERTUS 中樞…",
        placeholder: "傳訊息給智能代理…",
        emptyTitle: "與 Vertus 對話",
        emptySubtitle: "它的回覆和請求的核准會顯示在這裡。",
        reachedOut: "智能代理傳來訊息",
        unreachableFormat: "智能代理無法回答：%1$@",
        waiting: "思考中",
        stopped: "已停止。",
        showScreen: "顯示智能代理的螢幕",
        hideScreen: "隱藏智能代理的螢幕",
        noGuestFormat: "%1$@ 沒有自己的電腦。在中樞中為它配置虛擬機器，即可在這裡看它工作。",
        guestOff: "智能代理的電腦已關閉。",
        guestNone: "智能代理的電腦尚未設定。啟動時會進行設定，可能需要幾分鐘。",
        serverUnreachable: "無法連接到 Vertus 的伺服器。請檢查 Tailscale 是否已連接。",
        displayDown: "Vertus 伺服器上的桌面沒有回應。",
        boot: "啟動",
        shutDown: "關機",
        booting: "正在啟動⋯可能需要一分鐘或更久。",
        shuttingDown: "正在關機⋯",
        waitingForScreen: "正在等待螢幕⋯",
        takeControl: "接管控制",
        handBack: "交還",
        agentHasControl: "正在觀看。由智能代理控制。",
        youHaveControl: "你正在控制。按 Esc 或「交還」即可交還。",
        heldElsewhere: "有人已接管此螢幕。",
        screen: "智能代理的螢幕",
        openPage: "打開 Vertus",
        ask: "詢問 Vertus",
        askHint: "在名稱後輸入問題",
        approvalWaiting: "Vertus 需要你的許可"
    )
}
