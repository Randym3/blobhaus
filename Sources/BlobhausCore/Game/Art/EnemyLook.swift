/// How one kind of enemy is drawn. Lines are gray, and `color` is only for what makes this one itself.
/// `paint` has the same shape as `art`, with one letter per character:
///
///     e eye   t teeth   r writing in color   a, A a detail in color   z a thin part in color
///     x legs, horns, and other thin parts   a space: see-through   anything else: body
struct EnemyLook: Sendable {
    let color: Ink
    let art: String
    let paint: String
}

extension Enemy {
    var color: Ink { look.color }

    var look: EnemyLook { Self.looks[id]! }

    private static let looks = Dictionary(uniqueKeysWithValues: ID.allCases.map { ($0, look(of: $0)) })

    private static func look(of id: ID) -> EnemyLook {
        switch id {
        case .bug:
            return EnemyLook(color: Ink(0xF0703A), art: #"""
              \   /
             .-----.
            ( o | o )
            /'-.|.-'\
             /     \
            """#, paint: #"""
              x   x
             bbbbbbb
            bbebabebb
            xbbbabbbx
             x     x
            """#)
        case .typo:
            return EnemyLook(color: Ink(0xE9EDFF), art: #"""
            .-------.
            | t e h |
            '~~~~~~~'
              /   \
            """#, paint: #"""
            wwwwwwwww
            wwwwrwwww
            rrrrrrrrr
              x   x
            """#)
        case .meetingInvite:
            return EnemyLook(color: Ink(0x5AA2FF), art: #"""
             _[]___[]_
            |  SYNC?  |
            |  o   o  |
            |   ___   |
            '---------'
            """#, paint: #"""
             AAAAAAAAA
            AAAAAAAAAAA
            wwwewwwewww
            wwwwwwwwwww
            wwwwwwwwwww
            """#)
        case .nullPointer:
            return EnemyLook(color: Ink(0xB79CFF), art: #"""
              .---.
             / o o \
            |  nil  |
            |       |
             \/\/\/\/
            """#, paint: #"""
              bbbbb
             bbebebb
            bbbaaabbb
            bbbbbbbbb
             xxxxxxxx
            """#)
        case .scopeCreep:
            return EnemyLook(color: Ink(0x58D68D), art: #"""
                   .--[+1]---.
               .--'           '--.
             .'    ( o )   ( o )  '.
            /  [+1]                 \
            |      \VVVVVVVVVVV/     |
            |  .    '^^^^^^^^^'  [+1]|
             \_/\__/\___/\___/\__/\_/
              S   S   S   S   S   S
            """#, paint: #"""
                   bbbAAAAbbbb
               bbbbbbbbbbbbbbbbbbb
             bbbbbbbeeebbbbbeeebbbbb
            bbbAAAAbbbbbbbbbbbbbbbbbb
            bbbbbbbttttttttttttttbbbbb
            bbbbbbbbtttttttttttbbAAAAb
             kkkkkkkkkkkkkkkkkkkkkkkk
              x   x   x   x   x   x
            """#)
        case .spaghettiCode:
            return EnemyLook(color: Ink(0xF7CF62), art: #"""
              ~S~~~S~
            (~S(o)S(o)~
            S~~SS~~SS~S)
            (~S~~(@)~S~~
              ~~S  S~~
            """#, paint: #"""
              bbbbbbb
            bbbbebbbebb
            bbbbbbbbbbbb
            bbbbbAAAbbbb
              xxx  xxx
            """#)
        case .zombieProcess:
            return EnemyLook(color: Ink(0x86C06A), art: #"""
              .---.
             | x  o|
             |_===_|__
             / -9  |--=
             |_____|
              U   U
            """#, paint: #"""
              bbbbb
             bbebbeb
             bbtttbbbb
             aAAAAAAbbb
             AAAAAAA
              x   x
            """#)
        case .mergeConflict:
            return EnemyLook(color: Ink(0xFF6B6B), art: #"""
            <<<<<=>>>>>
            <     |    >
            <  o  |  o >
            <  __/|__  >
            <<<<<=>>>>>
            """#, paint: #"""
            bbbbbwAAAAA
            bbbbbbwAAAAA
            bbbebbwAAeAA
            bbbbbbwAAAAA
            bbbbbwAAAAA
            """#)
        case .techDebt:
            return EnemyLook(color: Ink(0xB58B5A), art: #"""
                _\|/_
               (_____)
             .'       '.
            /   o   o   \
            |   -20%-   |
             \_________/
            """#, paint: #"""
                xxxxx
               AAAAAAA
             bbbbbbbbbbb
            bbbbebbbebbbb
            bbbbaaaaabbbb
             kkkkkkkkkkk
            """#)
        case .monolith:
            return EnemyLook(color: Ink(0x9AA7BD), art: #"""
             .=======================.
             |   |      |     |      |
             |---' .--. '---. .--.  -|
             |     |()|     | |()|   |
             |--.  '--'  .--' '--' --|
             |  |        |      |    |
             | -'  \VVVVVVVVVVV/ '---|
             |      '^^^^^^^^^'      |
             |  EST. 1998  |   |     |
             '======================='
            """#, paint: #"""
             kkkkkkkkkkkkkkkkkkkkkkkkk
             bbbbbbbbbbbbbbbbbbbbbbbbb
             bbbbbbbeeeebbbbbbeeeebbbb
             bbbbbbbeAAebbbbbbeAAebbbb
             bbbbbbbeeeebbbbbbeeeebbbb
             bbbbbbbbbbbbbbbbbbbbbbbbb
             bbbbbbttttttttttttttbbbbb
             bbbbbbbtttttttttttbbbbbbb
             bbbbbbbbbbbbbbbbbbbbbbbbb
             kkkkkkkkkkkkkkkkkkkkkkkkk
            """#)
        case .memoryLeak:
            // Drawn as a ball that swells. See EnemyArt.
            return EnemyLook(color: Ink(0x4FC3F7), art: "", paint: "")
        case .scriptKiddie, .blackHat, .ransomer, .zeroDay:
            // Evil blobs. See GunslingerArt.
            return EnemyLook(color: Ink(0x4DF08A), art: "", paint: "")
        case .raceCondition:
            return EnemyLook(color: Ink(0xFF5CA8), art: #"""
              .------.
             /#_#_#_#_\
            |  >o  >o  |>
             \________/
              //    \\
            """#, paint: #"""
              bbbbbbbb
             AwAwAwAwAw
            bbbbebbbebbbz
             bbbbbbbbbb
              xx    xx
            """#)
        case .mysteryPackage:
            return EnemyLook(color: Ink(0xD9A066), art: #"""
             ___.!!.___
            |    ||    |
            |  o || o  |
            |   TNT?   |
            '----------'
            """#, paint: #"""
             kkkkzzkkkk
            bbbbbAAbbbbb
            bbbebAAbebbb
            bbbbrrrrbbbb
            kkkkkkkkkkkk
            """#)
        case .infiniteLoop:
            return EnemyLook(color: Ink(0x3FE0C5), art: #"""
             .---.   .---.
            ( o o '.'     )
            (   -  X   O  )
            (     .'.     )
             '---'   '---'
            """#, paint: #"""
             bbbbb   bbbbb
            bbebebbbbbbbbbb
            bbbbabbabbbAbbb
            bbbbbbbbbbbbbbb
             kkkkk   kkkkk
            """#)
        case .dependencyHell:
            return EnemyLook(color: Ink(0xC65BE0), art: #"""
              .----.    .-----.    .----.
              |o  o|    |O   O|    |o  o|
              |_VV_|    |_VVV_|    |_VV_|
               \\  '.    || ||    .'  //
                \\   '-..|| ||..-'   //
                 \\_____________..__//
                /   npm i everything  \
               |   1,482 packages      |
                \_____________________/
                 /_|_\   /_|_\   /_|_\
            """#, paint: #"""
              AAAAAA    AAAAAAA    AAAAAA
              AeAAeA    AeAAAeA    AeAAeA
              AAttAA    AAtttAA    AAttAA
               bb  xx    bb bb    xx  bb
                bb   xxxxbb bbxxxx   bb
                 bbbbbbbbbbbbbbbbbbbbb
                baaaaaaaaaaaaaaaaaaaaab
               bbbbaaaaaaaaaaaaaabbbbbbb
                kkkkkkkkkkkkkkkkkkkkkkk
                 xxxxx   xxxxx   xxxxx
            """#)
        case .flakyTest:
            return EnemyLook(color: Ink(0xFF6B5E), art: #"""
             .-------.
             | o   o |
            -|  [X]  |-
             |  ___  |
             '-------'
               U   U
            """#, paint: #"""
             bbbbbbbbb
             bbebbbebb
            xbbbAAAbbbx
             bbbbbbbbb
             kkkkkkkkk
               x   x
            """#)
        case .spamBot:
            return EnemyLook(color: Ink(0xA9B4CC), art: #"""
                 (*)
             .----|----.
             | [o] [o] |
            d|  =====  |b
             |  $PAM!  |
             'o--o-o--o'
            """#, paint: #"""
                 zzz
             bbbbbbbbbbb
             bbeeebeeebb
            xbbbtttttbbbx
             bbAAAAAAbbb
             kkkkkkkkkkk
            """#)
        case .phishingEmail:
            return EnemyLook(color: Ink(0xF4F1E6), art: #"""
                       _
            .---------.|
            |\ o   o /||
            |  '-.-'  |J
            |  VVVVV  |
            '---------'
            """#, paint: #"""
                       z
            wwwwwwwwwwwz
            wwweeweewwwz
            wwwrrrrrwwwz
            wwwtttttwww
            wwwwwwwwwww
            """#)
        case .heisenbug:
            return EnemyLook(color: Ink(0x7D8BFF), art: #"""
              ?     ?
               \___/
             .'  ?  '.
            (  o   o  )
             '._____.'
             / /   \ \
            """#, paint: #"""
              z     z
               xxxxx
             bbbbabbbb
            bbbebbbebbb
             kkkkkkkkk
             x x   x x
            """#)
        case .deadline:
            return EnemyLook(color: Ink(0xF5F0E0), art: #"""
                  (__)  ====  (__)
                 .-'''''''''''''-.
               .'       XII       '.
              /    \\_       _//    \
             |     (o)       (o)     |
             |IX          *       III|
             |     .VVVVVVVVVVV.     |
              \     '^^^^^^^^^'     /
               '.       VI        .'
                 '-._____________.-'
                  /_|         |_\
            """#, paint: #"""
                  AAAA  AAAA  AAAA
                 AAAAAAAAAAAAAAAAA
               AAAwwwwwwrrrwwwwwwAAA
              AAwwwrrrwwwwwwwrrrwwwAA
             AAwwwwweeewwwwwwweeewwwAA
             AAwwwwwwwwwwwwwwwwwwwwwAA
             AAwwwwttttttttttttttwwwAA
              AAwwwwwtttttttttttwwwAA
               AAAwwwwwwwwwwwwwwwAAA
                 AAAAAAAAAAAAAAAAAAA
                  zzz         zzz
            """#)
        }
    }
}
