/// A notebook that somebody left along the road, one page to a locked chest. Whoever finds all of it knows something that Mochi doesn't.
enum Notebook {
    /// In the order of the stops they are found at.
    static let pages: [String] = [
        "Lamp 1. Lit at dusk. Nobody came. Lit it anyway. I think that's the job. The anyway.",
        "Lamp 9. Somebody stopped and thanked the lamp. Not me. The lamp. I've decided that this is as good as it gets, and it's very good.",
        "They ask me which road is the right one. I tell them I only do the light. You'd be surprised how angry that makes them.",
        "Tove wants to know when she'll be done learning. I said I'd tell her as soon as I was.",
        "Tove has gone across the water. She said there had to be more to it than lamps. I said write. I said take a coat.",
        "No letters. I've left lamp 31 burning all day, as if that helps.",
        "Went over to look for her. Found where she'd camped. She'd drawn the mountain eleven times, and every time she'd drawn a light on it. There is no light on it.",
        "Climbed up to be sure. No light. It's a bald rock with a good view.",
        "If she's out there steering by something that doesn't exist, then I can at least see to it that it does.",
        "Carried the glass up in pieces. Forty trips. It has to be a mirror. I can't be up here every night with a match. It'll have to borrow.",
        "Borrow from whom, though? Turned it half the night. Everybody sensible is asleep. Everybody sensible has curtains.",
        "Four in the morning. Found one! All the way back, past the woods, some poor soul with the lamp on. Terrible wire. Long, long, long, short. You could tell it from a thousand stars. Whoever you are: thank you. Don't fix it.",
    ]

    /// Which page lies in the chest of a stop. Camps have none.
    static func page(at stage: Stage) -> Int? {
        Stage.all.filter { $0.kind != .camp }.firstIndex(of: stage)
    }
}

/// What goes through Mochi's head on the way into a stop, when there is no scene.
enum Musings {
    static func thought(at stage: Stage, visit: Int) -> String {
        if visit == 0, let first = firsts[stage.id] { return first }
        return later[(stage.index * 5 + visit) % later.count]
    }

    private static let firsts = [
        "1-2": "All the signposts say the same thing. SOON.",
        "2-2": "I passed that reed before. Or it passed me.",
    ]

    private static let later = [
        "I know this road now. It doesn't seem to know me.",
        "Somebody swept here. I wonder who, and whether they were thanked.",
        "I used to think that everybody else had been told something.",
        "My feet have stopped asking.",
        "It's easier to be brave about a road than about a desk.",
        "I counted my steps for a while. Then I counted birds.",
        "If this is a detour, I'd like to know from what.",
    ]
}
