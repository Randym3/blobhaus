extension Enemy {
    public static func named(_ id: ID) -> Enemy { byID[id]! }

    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    /// Every enemy, in the order you meet them. Change a number here and the game and the enemy list both follow.
    public static let all: [Enemy] = [
        // MARK: Backlog Fields
        Enemy(
            id: .bug, name: "Bug",
            story: "The original. Nobody knows who let it in.",
            advice: "Weak alone, but it brings friends.",
            place: .backlogFields, health: 16, damage: 6, speed: 13, gold: 2...4, radius: 5, movement: .chases
        ),
        Enemy(
            id: .typo, name: "Typo",
            story: "One wrong letter that took the afternoon.",
            advice: "Hops from side to side. Wait for it to come to you.",
            place: .backlogFields, health: 9, damage: 4, speed: 21, gold: 1...3, radius: 4, movement: .zigzags
        ),
        Enemy(
            id: .meetingInvite, name: "Meeting Invite",
            story: "Could have been an email.",
            advice: "Throws calendar invites from afar. A hit slows you down.",
            place: .backlogFields, health: 22, damage: 5, speed: 11, gold: 4...7, radius: 5, movement: .keepsDistance,
            tricks: [.shoots(.invite, every: 2.6)]
        ),
        Enemy(
            id: .nullPointer, name: "Null Pointer",
            story: "Points at something that isn't there.",
            advice: "Disappears and comes back closer. Strike right after it lands.",
            place: .backlogFields, health: 20, damage: 9, speed: 9, gold: 4...8, radius: 5, movement: .blinks
        ),
        Enemy(
            id: .scriptKiddie, name: "Script Kiddie",
            story: "Copied an exploit off a forum. Can't explain it.",
            advice: "Leans out, aims, then fires once. Duck while it aims, shoot while it recovers.",
            place: .backlogFields, health: 40, damage: 8, speed: 20, gold: 6...10, radius: 5, movement: .takesCover, shield: 18, shotsInARow: 1
        ),
        Enemy(
            id: .scopeCreep, name: "Scope Creep",
            story: "\"Just one more small thing.\"",
            advice: "Keeps adding Typos. Clear them, then go back to the boss.",
            place: .backlogFields, isBoss: true, health: 260, damage: 14, speed: 8, gold: 60...80, radius: 12, movement: .chases,
            tricks: [.summons(.typo, every: 4), .grows], shield: 60
        ),

        // MARK: Legacy Woods
        Enemy(
            id: .spaghettiCode, name: "Spaghetti Code",
            story: "Pull one string and everything moves.",
            advice: "Slow and tough. Touching it tangles your feet.",
            place: .legacyWoods, health: 44, damage: 7, speed: 9, gold: 5...9, radius: 6, movement: .chases,
            tricks: [.slowsYou], shield: 30
        ),
        Enemy(
            id: .zombieProcess, name: "Zombie Process",
            story: "You stopped it. It is still running.",
            advice: "Stands up once after it falls. Hit it a second time.",
            place: .legacyWoods, health: 28, damage: 9, speed: 11, gold: 5...8, radius: 5, movement: .chases,
            tricks: [.standsUpAgain]
        ),
        Enemy(
            id: .mergeConflict, name: "Merge Conflict",
            story: "Both sides are right, and that is the problem.",
            advice: "Falls apart into two Bugs. A fireball gets both.",
            place: .legacyWoods, health: 34, damage: 9, speed: 12, gold: 5...9, radius: 6, movement: .chases,
            tricks: [.fallsApart(into: .bug, count: 2)]
        ),
        Enemy(
            id: .techDebt, name: "Tech Debt",
            story: "Borrowed from next quarter, with interest.",
            advice: "Takes gold when it touches you, and gets bigger while you ignore it.",
            place: .legacyWoods, health: 46, damage: 5, speed: 10, gold: 10...16, radius: 6, movement: .chases,
            tricks: [.takesGold(8), .grows]
        ),
        Enemy(
            id: .blackHat, name: "Black Hat",
            story: "Has been in your network since March.",
            advice: "Fires twice in a row. Wait for the second shot before you lean out.",
            place: .legacyWoods, health: 58, damage: 9, speed: 22, gold: 9...14, radius: 5, movement: .takesCover, shield: 36, shotsInARow: 2
        ),
        Enemy(
            id: .monolith, name: "The Monolith",
            story: "Nine hundred thousand lines. One file.",
            advice: "Throws bricks in every direction. Stand between them.",
            place: .legacyWoods, isBoss: true, health: 420, damage: 18, speed: 5, gold: 90...120, radius: 13, movement: .chases,
            tricks: [.shoots(.brick, every: 2.8)], shield: 90
        ),

        // MARK: Dependency Swamp
        Enemy(
            id: .memoryLeak, name: "Memory Leak",
            story: "Small on Monday. Everywhere by Friday.",
            advice: "Grows for as long as it lives, so deal with it first.",
            place: .dependencySwamp, health: 36, damage: 8, speed: 9, gold: 6...10, radius: 5, movement: .chases,
            tricks: [.grows]
        ),
        Enemy(
            id: .raceCondition, name: "Race Condition",
            story: "Works every time, unless you are watching the demo.",
            advice: "Stops, then dashes in a straight line. Step aside.",
            place: .dependencySwamp, health: 30, damage: 13, speed: 16, gold: 7...11, radius: 5, movement: .charges
        ),
        Enemy(
            id: .mysteryPackage, name: "Mystery Package",
            story: "Eleven lines of code with four hundred dependencies.",
            advice: "Blows up when it reaches you. Kill it from a distance.",
            place: .dependencySwamp, health: 18, damage: 20, speed: 14, gold: 5...9, radius: 5, movement: .chases,
            tricks: [.blowsUp]
        ),
        Enemy(
            id: .infiniteLoop, name: "Infinite Loop",
            story: "Has been about to finish since Tuesday.",
            advice: "Circles you and closes in. Swing as it passes.",
            place: .dependencySwamp, health: 34, damage: 9, speed: 25, gold: 7...11, radius: 6, movement: .circles, shield: 36
        ),
        Enemy(
            id: .ransomer, name: "Ransomer",
            story: "Your files are fine. Your files are very expensive.",
            advice: "Takes gold if it touches you. Keep something solid between you.",
            place: .dependencySwamp, health: 80, damage: 11, speed: 21, gold: 14...20, radius: 5, movement: .takesCover, tricks: [.takesGold(12)], shield: 50, shotsInARow: 2
        ),
        Enemy(
            id: .dependencyHell, name: "Dependency Hell",
            story: "Three heads, and each needs a different version.",
            advice: "Unpacks Mystery Packages and spits venom. Keep moving.",
            place: .dependencySwamp, isBoss: true, health: 560, damage: 18, speed: 7, gold: 130...160, radius: 14, movement: .chases,
            tricks: [.summons(.mysteryPackage, every: 5), .shoots(.venom, every: 2.2)], shield: 110
        ),

        // MARK: Production Cave
        Enemy(
            id: .flakyTest, name: "Flaky Test",
            story: "Failed. Ran it again. Passed. Nobody asked why.",
            advice: "Only takes damage while it shows a red X.",
            place: .productionCave, health: 34, damage: 10, speed: 13, gold: 8...12, radius: 5, movement: .chases,
            tricks: [.flickers]
        ),
        Enemy(
            id: .spamBot, name: "Spam Bot",
            story: "Ten thousand sign-ups, all named Kevin.",
            advice: "Shoots quickly from far away. Close in with a dash.",
            place: .productionCave, health: 32, damage: 8, speed: 13, gold: 8...12, radius: 5, movement: .keepsDistance,
            tricks: [.shoots(.spam, every: 1.5)], shield: 40
        ),
        Enemy(
            id: .phishingEmail, name: "Phishing Email",
            story: "Your package is waiting. Kindly click.",
            advice: "Looks like a pile of gold until you come close.",
            place: .productionCave, health: 40, damage: 14, speed: 23, gold: 12...20, radius: 5, movement: .lurks
        ),
        Enemy(
            id: .heisenbug, name: "Heisenbug",
            story: "Goes away as soon as you attach the debugger.",
            advice: "Stands still while you look at it and creeps up when you don't.",
            place: .productionCave, health: 38, damage: 16, speed: 24, gold: 10...15, radius: 5, movement: .sneaks
        ),
        Enemy(
            id: .zeroDay, name: "Zero Day",
            story: "You learn about it at the same time as everyone else.",
            advice: "Three fast shots. Dash across the gap, then finish it up close.",
            place: .productionCave, health: 92, damage: 12, speed: 28, gold: 18...26, radius: 5, movement: .takesCover, shield: 60, shotsInARow: 3
        ),
        Enemy(
            id: .deadline, name: "The Deadline",
            story: "It was always Friday.",
            advice: "Gets faster the closer you are to winning. Save your focus for the end.",
            place: .productionCave, isBoss: true, health: 760, damage: 22, speed: 9, gold: 220...260, radius: 13, movement: .chases,
            tricks: [.speedsUpWhenHurt, .shoots(.minute, every: 2.4), .summons(.bug, every: 6)], shield: 140
        ),
    ]
}
