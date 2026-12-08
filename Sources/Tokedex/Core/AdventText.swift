import Foundation

/// The Advent calendar's words (`AdventCalendar`, `AdventCalendarScreen`).
extension L {
    var adventTitle: String {
        t("어드벤트 캘린더", "Advent calendar", "アドベントカレンダー", "Calendario de Adviento", "Calendrier de l'Avent",
          "Calendário do Advento", "Adventskalender", "Адвент-календарь")
    }

    func adventBox(_ day: Int) -> String {
        t("\(day)번 칸", "Box \(day)", "\(day)番のマス", "Casilla \(day)", "Case \(day)", "Janela \(day)", "Türchen \(day)",
          "Окошко \(day)")
    }

    /// The Home banner: today's box waiting, the boxes left from the days before; after the 24th, the boxes left until
    /// January 15.
    func adventBannerBody(today: Int?, late: Int, afterChristmas: Bool) -> String {
        if afterChristmas {
            return t("열지 않은 칸 \(late)개가 1월 15일까지 기다려요",
                     late == 1 ? "1 box still waits for you until January 15" : "\(late) boxes still wait for you until January 15",
                     "開けていないマスが\(late)個、1月15日まで待っています",
                     late == 1 ? "Te queda 1 casilla hasta el 15 de enero" : "Te quedan \(late) casillas hasta el 15 de enero",
                     late == 1 ? "1 case t'attend encore jusqu'au 15 janvier" : "\(late) cases t'attendent encore jusqu'au 15 janvier",
                     late == 1 ? "1 janela ainda espera por você até 15 de janeiro" : "\(late) janelas ainda esperam por você até 15 de janeiro",
                     late == 1 ? "1 Türchen wartet noch bis zum 15. Januar" : "\(late) Türchen warten noch bis zum 15. Januar",
                     "Неоткрытых окошек: \(late). Они ждут до 15 января")
        }
        if let today, late > 0 {
            return t("오늘의 \(today)번 칸, 그리고 지난 칸 \(late)개가 기다려요",
                     late == 1 ? "Box \(today) is waiting, and 1 box from before" : "Box \(today) is waiting, and \(late) boxes from before",
                     "今日の\(today)番のマスと、前のマス\(late)個が待っています",
                     late == 1 ? "La casilla \(today) te espera, y 1 atrasada" : "La casilla \(today) te espera, y \(late) atrasadas",
                     late == 1 ? "La case \(today) t'attend, et 1 case en retard" : "La case \(today) t'attend, et \(late) cases en retard",
                     late == 1 ? "A janela \(today) espera por você, e 1 atrasada" : "A janela \(today) espera por você, e \(late) atrasadas",
                     late == 1 ? "Türchen \(today) wartet, und 1 von vorher" : "Türchen \(today) wartet, und \(late) von vorher",
                     "Ждёт окошко \(today) и ещё пропущенных: \(late)")
        }
        if let today {
            return t("오늘의 \(today)번 칸이 기다려요", "Box \(today) is waiting for you", "今日の\(today)番のマスが待っています",
                     "La casilla \(today) te espera", "La case \(today) t'attend", "A janela \(today) espera por você",
                     "Türchen \(today) wartet auf dich", "Тебя ждёт окошко \(today)")
        }
        return t("지난 칸 \(late)개가 기다려요",
                 late == 1 ? "1 box from before is waiting" : "\(late) boxes from before are waiting",
                 "前のマスが\(late)個待っています",
                 late == 1 ? "Te espera 1 casilla atrasada" : "Te esperan \(late) casillas atrasadas",
                 late == 1 ? "1 case en retard t'attend" : "\(late) cases en retard t'attendent",
                 late == 1 ? "1 janela atrasada espera por você" : "\(late) janelas atrasadas esperam por você",
                 late == 1 ? "1 Türchen von vorher wartet" : "\(late) Türchen von vorher warten",
                 "Ждут пропущенные окошки: \(late)")
    }

    var adventOpen: String { t("열기", "Open", "開ける", "Abrir", "Ouvrir", "Abrir", "Öffnen", "Открыть") }

    func adventBoxOpened(_ day: Int) -> String {
        t("\(day)번 칸을 열었어요", "Box \(day) opened", "\(day)番のマスを開けました", "Casilla \(day) abierta", "Case \(day) ouverte",
          "Janela \(day) aberta", "Türchen \(day) geöffnet", "Окошко \(day) открыто")
    }

    /// What an opened box gave, now in the Bag.
    func adventInBag(_ gifts: String) -> String {
        t("가방에 넣었어요: \(gifts)", "In your Bag: \(gifts)", "バッグに入れました：\(gifts)", "En tu bolsa: \(gifts)",
          "Dans ton Sac : \(gifts)", "Na sua bolsa: \(gifts)", "In deinem Beutel: \(gifts)", "В сумке: \(gifts)")
    }

    /// A box not opened yet: when it opens.
    func adventOpensOn(_ date: String) -> String {
        t("\(date)에 열려요", "Opens on \(date)", "\(date)に開きます", "Se abre el \(date)", "S'ouvre le \(date)",
          "Abre em \(date)", "Öffnet am \(date)", "Откроется \(date)")
    }

    /// A box that waits, to be opened: a surprise until then.
    var adventSurprise: String {
        t("열 때까지 비밀이에요", "A surprise until you open it", "開けるまでのお楽しみ", "Una sorpresa hasta que la abras",
          "Une surprise jusqu'à l'ouverture", "Uma surpresa até você abrir", "Eine Überraschung bis zum Öffnen",
          "Сюрприз до открытия")
    }

    /// Box 24's teaser.
    func adventLastBox(_ egg: String) -> String {
        t("24번 칸에는 \(egg)", "Box 24 holds the \(egg)", "24番のマスには\(egg)", "La casilla 24 guarda el \(egg)",
          "La case 24 cache l'\(egg)", "A janela 24 guarda o \(egg)", "Im Türchen 24 wartet das \(egg)",
          "В окошке 24: \(egg)")
    }

    var adventCatchUp: String {
        t("놓친 칸은 1월 15일까지 열 수 있어요 (12월 24일 전에 앱을 켰다면)",
          "A box missed can be opened until January 15 (if the app ran before December 25)",
          "逃したマスは1月15日まで開けられます（12月25日より前にアプリを開いていれば）",
          "Una casilla perdida se puede abrir hasta el 15 de enero (si abriste la app antes del 25 de diciembre)",
          "Une case manquée se rattrape jusqu'au 15 janvier (si l'app a tourné avant le 25 décembre)",
          "Uma janela perdida pode ser aberta até 15 de janeiro (se o app rodou antes de 25 de dezembro)",
          "Ein verpasstes Türchen lässt sich bis zum 15. Januar öffnen (wenn die App vor dem 25. Dezember lief)",
          "Пропущенное окошко можно открыть до 15 января (если приложение работало до 25 декабря)")
    }

    /// A box that can no longer be opened: after January 15, or after Christmas for a player who did not come before.
    var adventBoxClosed: String {
        t("이 칸은 더 이상 열 수 없어요", "This box can no longer be opened", "このマスはもう開けられません",
          "Esta casilla ya no se puede abrir", "Cette case ne s'ouvre plus", "Esta janela não pode mais ser aberta",
          "Dieses Türchen lässt sich nicht mehr öffnen", "Это окошко больше не открыть")
    }

    func adventGift(_ gift: AdventCalendar.Gift) -> String {
        switch gift {
        case .item(let kind, let count): return count > 1 ? "\(itemName(kind)) ×\(count)" : itemName(kind)
        case .costumeEgg: return costumeEggName(12)
        case .christmasEgg: return eventEggName(.christmas)
        }
    }

    func adventGifts(_ gifts: [AdventCalendar.Gift]) -> String {
        gifts.map(adventGift).joined(separator: t(", ", ", ", "、", ", ", ", ", ", ", ", ", ", "))
    }

    /// The Christmas Egg's line of the events' calendar.
    func adventChristmasContents(_ contents: String) -> String {
        t("어드벤트 캘린더 24번 칸 · \(contents)", "Advent calendar, box 24 · \(contents)", "アドベントカレンダー24番 · \(contents)",
          "Calendario de Adviento, casilla 24 · \(contents)", "Calendrier de l'Avent, case 24 · \(contents)",
          "Calendário do Advento, janela 24 · \(contents)", "Adventskalender, Türchen 24 · \(contents)",
          "Адвент-календарь, окошко 24 · \(contents)")
    }
}
