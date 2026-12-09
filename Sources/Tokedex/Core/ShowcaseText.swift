import Foundation

/// Tokedex 3's showcase (`UpdateShowcase`): the banner after the update and the pages over the popover.
extension L {
    var showcaseBannerTitle: String {
        t("Tokedex 3 출시", "Tokedex 3 is here", "Tokedex 3 登場", "Llega Tokedex 3", "Tokedex 3 est là",
          "Chegou o Tokedex 3", "Tokedex 3 ist da", "Tokedex 3 уже здесь")
    }

    var showcaseBannerLine: String {
        t("퓨전이 왔어요: 포켓몬 두 마리가 하나로.", "Fusions are here: two Pokémon in one.", "フュージョン登場：2匹のポケモンが1匹に。",
          "Llegan las fusiones: dos Pokémon en uno.", "Les fusions arrivent : deux Pokémon en un seul.",
          "As fusões chegaram: dois Pokémon em um.", "Fusionen sind da: zwei Pokémon in einem.",
          "Слияния уже здесь: два покемона в одном.")
    }

    var showcaseSee: String {
        t("보기", "See", "見る", "Ver", "Voir", "Ver", "Ansehen", "Смотреть")
    }

    /// The word the showcase lands on.
    var showcaseTitle: String {
        t("퓨전.", "Fusions.", "フュージョン。", "Fusiones.", "Fusions.", "Fusões.", "Fusionen.", "Слияния.")
    }

    var showcaseContinue: String {
        t("계속", "Continue", "続ける", "Continuar", "Continuer", "Continuar", "Weiter", "Далее")
    }

    /// Under the count of every fusion there is.
    var showcaseFusionsWord: String {
        t("가지 퓨전", "fusions", "通りのフュージョン", "fusiones", "fusions", "fusões", "Fusionen", "слияний")
    }

    var showcaseOpenNow: String {
        t("열렸어요! 홈에서 퓨전을 고르면 다음 알에서 퓨전이 태어나요.",
          "They're open for you! Pick Fusions on Home and your next egg hatches one.",
          "もう解放されています！ホームでフュージョンを選ぶと、次のタマゴからフュージョンが生まれます。",
          "¡Ya están abiertas! Elige Fusiones en Inicio y tu próximo huevo hará nacer una.",
          "C'est ouvert pour toi ! Choisis Fusions sur l'Accueil et ton prochain œuf en fera éclore une.",
          "Já estão liberadas! Escolha Fusões no Início e seu próximo ovo vai chocar uma.",
          "Für dich sind sie offen! Wähle Fusionen auf der Startseite, dann schlüpft aus deinem nächsten Ei eine.",
          "Уже открыто! Выбери \"Слияния\" на главной, и из следующего яйца вылупится одно.")
    }

    func showcaseOpenLater(_ missing: Int) -> String {
        t("도감의 절반, 513종을 졸업하면 열려요. 앞으로 \(missing)종!",
          "They open at half the Pokédex: 513 species graduated. \(missing) to go!",
          "図鑑の半分、513種を卒業すると解放されます。あと\(missing)種！",
          "Se abren con la mitad de la Pokédex: 513 especies graduadas. ¡Faltan \(missing)!",
          "Elles s'ouvrent à la moitié du Pokédex : 513 espèces diplômées. Plus que \(missing) !",
          "Abrem com metade da Pokédex: 513 espécies formadas. Faltam \(missing)!",
          "Sie öffnen sich beim halben Pokédex: 513 abgeschlossene Arten. Noch \(missing)!",
          "Открываются на половине покедекса: 513 выпущенных видов. Осталось \(missing)!")
    }

    var showcaseFaster: String {
        t("퓨전은 3배 빨리 부화하고 졸업해요.", "Fusions hatch and graduate 3 times faster.",
          "フュージョンは3倍速く孵化して卒業します。", "Las fusiones nacen y se gradúan 3 veces más rápido.",
          "Les fusions éclosent et se diplôment 3 fois plus vite.", "As fusões chocam e se formam 3 vezes mais rápido.",
          "Fusionen schlüpfen und schließen dreimal so schnell ab.", "Слияния вылупляются и выпускаются в 3 раза быстрее.")
    }

    var showcaseDex: String {
        t("퓨전 도감: 도감 위쪽의 스위치로 전환해요.", "The fusion Pokédex: a switch at the top of the Pokédex.",
          "フュージョン図鑑：図鑑の上のスイッチで切り替え。", "La Pokédex de fusiones: un interruptor arriba de la Pokédex.",
          "Le Pokédex des fusions : un switch en haut du Pokédex.", "A Pokédex de fusões: um seletor no topo da Pokédex.",
          "Der Fusions-Pokédex: ein Schalter oben im Pokédex.", "Покедекс слияний: переключатель вверху покедекса.")
    }

    var showcaseLab: String {
        let lab = dungeonName(.cinnabarLab)
        return t("\(lab): 전설 퓨전이 보스인 퓨전 던전.", "\(lab): a fusion dungeon with fused legendary bosses.",
                 "\(lab)：伝説のフュージョンがボスのダンジョン。",
                 "\(lab): una mazmorra de fusiones con jefes legendarios fusionados.",
                 "\(lab) : un donjon de fusions aux boss légendaires fusionnés.",
                 "\(lab): uma masmorra de fusões com chefes lendários fundidos.",
                 "\(lab): ein Fusions-Dungeon mit fusionierten legendären Bossen.",
                 "\(lab): подземелье слияний с легендарными боссами-слияниями.")
    }

    var showcaseItems: String {
        let (a, b, c) = (itemName(.superSplicers), itemName(.dnaReverser), itemName(.fusionCandy))
        return t("상점의 새 아이템: \(a), \(b), \(c), 퓨전 알.", "New in the Shop: \(a), \(b), \(c) and fusion eggs.",
                 "ショップに新アイテム：\(a)、\(b)、\(c)、フュージョンのタマゴ。",
                 "Nuevo en la tienda: \(a), \(b), \(c) y huevos de fusión.",
                 "Nouveau à la Boutique : \(a), \(b), \(c) et œufs de fusion.",
                 "Novo na loja: \(a), \(b), \(c) e ovos de fusão.",
                 "Neu im Shop: \(a), \(b), \(c) und Fusions-Eier.",
                 "Новое в магазине: \(a), \(b), \(c) и яйца слияния.")
    }

    var showcaseArtifacts: String {
        let (dna, gene) = (itemName(.mewDNA), itemName(.mewtwoGene))
        return t("퓨전 업적 6개와 아티팩트: \(dna), \(gene) 등.",
                 "Six fusion achievements and their artifacts, \(dna) and \(gene) among them.",
                 "フュージョンの実績6つと、\(dna)や\(gene)などのアーティファクト。",
                 "Seis logros de fusión y sus artefactos, entre ellos \(dna) y \(gene).",
                 "Six succès de fusion et leurs artefacts, dont l'\(dna) et le \(gene).",
                 "Seis conquistas de fusão e seus artefatos, entre eles o \(dna) e o \(gene).",
                 "Sechs Fusions-Erfolge und ihre Artefakte, darunter \(dna) und \(gene).",
                 "Шесть достижений слияний и их артефакты, среди них \(dna) и \(gene).")
    }

}
