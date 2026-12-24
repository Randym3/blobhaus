/// The words of the story, world 1. World 2 is in Script+World2.
///
/// Mochi has nothing on the slip that says what to do today, sees a light blink on a far mountain, and goes to find out who is calling.
/// Rules for new lines: nobody explains a joke, nobody names an enemy, and nobody says what the story means before Mochi knows it.
extension Moment {
    var cinematic: Cinematic {
        switch self {
        case .blankSlip: return Cinematic(moment: self, track: .home, shots: [
            .init(set: .workroom, quiet: 2.2, lines: [
                .thought("There is a board on our wall. Every morning, everybody's work is on it."),
                .thought("Pickle fixes. Bloop finds. Nacho builds things, and then builds them again."),
                .thought("I have a desk, and a lamp, and a very good chair."),
            ]),
            .init(set: .desk(slip: ""), lines: [
                .thought("This morning there was a slip with my name on it, same as always.", .paper),
                .thought("I turned it over. I held it up to the lamp. It was blank on both sides."),
                .thought("I asked if there was some mistake. Everybody was very kind about it. That was the worst part."),
                .thought("So I stayed late, to look like somebody with something to stay late for."),
                .thought("My lamp has a bad wire. I keep meaning to fix it."),
            ]),
            .init(set: .window, quiet: 1.6, lines: [
                .thought("And then, on the mountain, past everything I know the name of:"),
                .signal("Long. Long. Long. Short."),
                .thought("I waited for somebody else to look up. The keys went on clicking."),
                .thought("It's a strange thing, to be called from very far away, in the middle of having nothing to do."),
                .thought("I put the blank slip in my pocket. By the door there were three coats.", .door),
            ]),
        ])

        case .firstSteps: return Cinematic(moment: self, track: .fields, shots: [
            .init(set: .place(.backlogFields), cast: [.init(role: .mochi, from: .init(x: 10, y: 30), to: .init(x: 46, y: 30), seconds: 5)], lines: [
                .thought("I had never been past the fence. I expected it to feel bigger. Mostly it feels damp.", .wind),
                .thought("The light is still there. Three long, one short. It doesn't hurry, and it doesn't explain."),
                .thought("If somebody asks where I'm going, I'll say: over there. If they ask why, I'll walk faster."),
            ]),
        ])

        case .afterTheFirst: return Cinematic(moment: self, track: .fields, shots: [
            .init(set: .place(.backlogFields), cast: [.init(role: .mochi, from: .init(x: 62, y: 30), to: .init(x: 74, y: 30), seconds: 4)], lines: [
                .thought("Things that bite. Nobody mentioned things that bite."),
                .thought("But for a little while, back there, I forgot to wonder what I was for. I was only there, doing the next thing."),
                .thought("I'd like to learn how to do that on purpose."),
            ]),
        ])

        case .whatGrew: return Cinematic(moment: self, track: .shadow, shots: [
            .init(set: .place(.backlogFields), cast: [
                .init(role: .foe(.scopeCreep), from: .init(x: 104, y: 29)),
                .init(role: .mochi, from: .init(x: 30, y: 31), to: .init(x: 48, y: 31)),
            ], quiet: 1.6, lines: [
                .thought("It was small once. You can still see it in the eyes.", .growl),
                .thought("Somebody let it in, because it was only a little thing. Then it asked for one little thing more."),
                .thought("I know how that goes. I said yes to a whole life that way, one small thing at a time, and never once chose."),
                .mochi("Excuse me. You're standing on the road."),
            ]),
        ])

        case .theLantern: return Cinematic(moment: self, track: .home, shots: [
            .init(set: .place(.backlogFields), cast: [
                .init(role: .lantern(isLit: false), from: .init(x: 82, y: 31)),
                .init(role: .mochi, from: .init(x: 54, y: 31), to: .init(x: 70, y: 31)),
            ], lines: [
                .thought("It had been sitting on a lantern. Only sitting on it, the way you sit on something you've forgotten you have.", .glass),
                .thought("No oil. No flame. The glass is so clean that somebody must have wiped it every day, until they didn't."),
                .thought("There are four words scratched into the bottom. BRING IT BACK LIT."),
                .thought("Finally. Instructions."),
            ]),
        ])

        case .wick: return Cinematic(moment: self, track: .camp, shots: [
            .init(set: .place(.legacyWoods), cast: [
                .init(role: .wick(height: 1), from: .init(x: 92, y: 31), facesLeft: true),
                .init(role: .lantern(isLit: false), from: .init(x: 70, y: 32)),
                .init(role: .mochi, from: .init(x: 34, y: 31), to: .init(x: 58, y: 31), seconds: 4),
            ], quiet: 1.8, lines: [
                .wick("That's mine. No, keep it. My arms aren't what they were. I don't have arms."),
                .mochi("You're a candle."),
                .wick("I'm a lamplighter. The candle is only how far along I am."),
                .mochi("There's a light on the mountain. It's calling me."),
                .wick("Is it. What does it say?"),
                .mochi("Long, long, long, short."),
                .thought("The flame jumped. Only once. I thought it was the wind.", .flare),
                .wick("That's how it blinks. I asked what it says."),
                .wick("I lit the lamps on this road for forty years. Everybody who came past was following something. Not one of them could tell me what it said."),
                .wick("They could all tell me how bright it was."),
                .thought("I wanted to say something wise. I said that I was cold. Wick moved over."),
                .wick("Something came up the road for you, by the way. A spark. They do that, when somebody finishes a piece of work, back where you live.", .spark),
                .mochi("I never noticed."),
                .wick("No. You'd have been standing in it. Good work gives off light. Hold on to them, there are locks that want nothing else."),
                .wick("I'm going as far as the water. You carry the glass, I'll carry the fire. Between us, we're a lamp."),
            ]),
        ])

        case .darkWindows: return Cinematic(moment: self, track: .woods, shots: [
            .init(set: .place(.legacyWoods), cast: [
                .init(role: .mochi, from: .init(x: 24, y: 31), to: .init(x: 66, y: 31), seconds: 7),
                .init(role: .wick(height: 0.86), from: .init(x: 40, y: 32), to: .init(x: 82, y: 32), seconds: 7),
            ], lines: [
                .wick("There were houses here. People put them up in a hurry and moved away, and then other people leaned on them."),
                .mochi("Why doesn't anybody clear it all out?"),
                .wick("Because one window in there is still lit, and nobody remembers which."),
                .thought("We walked softly after that."),
            ]),
        ])

        case .theLitWindow: return Cinematic(moment: self, track: .woods, shots: [
            .init(set: .litWindow, quiet: 1.8, lines: [
                .thought("We found it. Behind the glass sat somebody very old, doing sums by a stub of light."),
                .thought("I asked what the sums were for. Somebody had asked for them. Who? Well. It was a while ago."),
                .mochi("Doesn't it bother you? Not knowing?"),
                .thought("They thought about it for some time. Then they moved the light over, so that I could see the steps.", .glass),
            ]),
            .init(set: .place(.legacyWoods), cast: [
                .init(role: .mochi, from: .init(x: 60, y: 31)),
                .init(role: .wick(height: 0.78), from: .init(x: 84, y: 32), facesLeft: true),
            ], lines: [
                .wick("Well?"),
                .mochi("They didn't answer."),
                .wick("Didn't they."),
            ]),
        ])

        case .shorter: return Cinematic(moment: self, track: .camp, shots: [
            .init(set: .place(.legacyWoods), cast: [
                .init(role: .mochi, from: .init(x: 58, y: 31)),
                .init(role: .wick(height: 0.6), from: .init(x: 84, y: 32), facesLeft: true),
            ], lines: [
                .mochi("You're shorter than you were this morning."),
                .wick("I should hope so."),
                .mochi("Doesn't it frighten you?"),
                .wick("Somewhere there's a candle in a drawer that has never been lit. Perfect. Full height. That one frightens me."),
                .wick("What was on that slip? You keep touching your pocket."),
                .mochi("Nothing. It's blank. Both sides."),
                .wick("Hm. Mine had so much on it that I never found room for a word of my own."),
                .wick("Do you sleep well, back where you live?"),
                .mochi("Not very. I leave the lamp on."),
                .thought("Wick looked at me for a long time, and then said it was getting late.", .flare),
            ]),
        ])

        case .theWall: return Cinematic(moment: self, track: .shadow, shots: [
            .init(set: .place(.legacyWoods), cast: [
                .init(role: .foe(.monolith), from: .init(x: 106, y: 29)),
                .init(role: .mochi, from: .init(x: 28, y: 31), to: .init(x: 46, y: 31)),
                .init(role: .wick(height: 0.45), from: .init(x: 14, y: 33), to: .init(x: 32, y: 33)),
            ], quiet: 1.6, lines: [
                .wick("This was one stone, once. Somebody leaned another one on it, for the night.", .rumble),
                .mochi("It's looking at us."),
                .wick("It isn't angry. It's holding up everything that anybody was ever afraid to move. You'd look like that too."),
                .mochi("How do we get past it?"),
                .wick("The way it got here. One at a time."),
            ]),
        ])

        case .theCrossing: return Cinematic(moment: self, track: .farewell, shots: [
            .init(set: .water(bridge: .hidden), cast: [
                .init(role: .mochi, from: .init(x: 12, y: 31), to: .init(x: 30, y: 31), seconds: 4),
                .init(role: .wick(height: 0.34), from: .init(x: 2, y: 33), to: .init(x: 17, y: 33), seconds: 4),
            ], quiet: 2.4, lines: [
                .thought("After the wall there was no road. There was water, and it was the color of nothing.", .waves),
                .wick("There's a bridge. It's only there where there's light on it. Whoever built it had a sense of humor."),
                .mochi("The lantern won't reach."),
                .wick("No. It wants something bigger."),
                .thought("I understood a moment before I wanted to."),
                .mochi("We can wait until morning."),
                .wick("This far out, morning is one of the things you have to bring."),
                .mochi("Then I'll go home. I'll get oil. I'll get a hundred candles, I'll"),
                .wick("Mochi."),
                .wick("I lit lamps for forty years, and I never saw where anybody was going. I'd like to see one get there."),
                .wick("This isn't sad. This is what light costs. I was always going to spend it. I get to pick on what."),
                .wick("Go on. Don't look at me. Look at the planks."),
            ]),
            .init(set: .water(bridge: .appearing), cast: [
                .init(role: .mochi, from: .init(x: 30, y: 31), to: .init(x: 128, y: 31), seconds: 15),
                .init(role: .wick(height: 0.2), from: .init(x: 17, y: 33)),
            ], quiet: 3.4, lines: [
                .thought("I looked back once. I'm telling you, because I said I wouldn't.", .blaze),
                .thought("It was the brightest thing I have ever seen, and it was about as tall as a button."),
            ]),
            .init(set: .water(bridge: .gone), cast: [
                .init(role: .mochi, from: .init(x: 122, y: 31)),
                .init(role: .lantern(isLit: true), from: .init(x: 110, y: 32)),
            ], quiet: 3, lines: [
                .thought("Then I was on the other side, and it was dark, and the bridge was only water.", .blowOut),
                .thought("I stood there until I was sure."),
                .thought("The lantern was warm. There was a flame in it, the size of a seed. I don't know when that happened.", .spark),
            ]),
        ])

        default: return laterCinematic
        }
    }
}
