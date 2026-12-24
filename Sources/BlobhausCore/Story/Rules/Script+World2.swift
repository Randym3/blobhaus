/// The words of the story, world 2 and the way home.
extension Moment {
    var laterCinematic: Cinematic {
        switch self {
        case .farShore: return Cinematic(moment: self, track: .shore, shots: [
            .init(set: .place(.dependencySwamp), cast: [
                .init(role: .lantern(isLit: true), from: .init(x: 28, y: 32), to: .init(x: 66, y: 32), seconds: 8),
                .init(role: .mochi, from: .init(x: 16, y: 31), to: .init(x: 54, y: 31), seconds: 8),
            ], quiet: 2, lines: [
                .thought("I walked until I noticed that I was walking.", .drip),
                .thought("The light on the mountain is closer. I hate it a little. Nobody asked me if it was worth a Wick."),
                .thought("Everything here drips. It suits me."),
                .thought("The flame leans forward when I walk. It knows the way, or it's only the wind. I've decided not to check."),
            ]),
        ])

        case .letterFromHome: return Cinematic(moment: self, track: .home, shots: [
            .init(set: .place(.dependencySwamp), cast: [
                .init(role: .lantern(isLit: true), from: .init(x: 88, y: 32)),
                .init(role: .mochi, from: .init(x: 74, y: 31)),
            ], lines: [
                .thought("There was a letter at the milestone. From home.", .paper),
                .thought("It said that the coffee machine was broken again. It said that Pickle had finished, and that Bloop had finished, and did I know where the good chair went?"),
                .thought("I'm sitting on a wet rock, reading about a chair. I've read it four times."),
                .thought("Nobody wrote that they missed me. At the bottom somebody wrote: your lamp's still on, should we switch it off?"),
                .thought("I wrote back: leave it."),
            ]),
        ])

        case .threeHeads: return Cinematic(moment: self, track: .shadow, shots: [
            .init(set: .place(.dependencySwamp), cast: [
                .init(role: .foe(.dependencyHell), from: .init(x: 104, y: 29)),
                .init(role: .mochi, from: .init(x: 28, y: 31), to: .init(x: 46, y: 31)),
            ], quiet: 1.6, lines: [
                .thought("Three heads. Each of them told me that the other two started it.", .growl),
                .thought("The first can't move without the second. The second can't move without the third. The third is waiting for the first to be the way it used to be."),
                .mochi("What would happen if one of you just stopped?"),
                .thought("They looked at me as if I'd said something filthy."),
            ]),
        ])

        case .theThirdHead: return Cinematic(moment: self, track: .shore, shots: [
            .init(set: .place(.dependencySwamp), cast: [
                .init(role: .lantern(isLit: true), from: .init(x: 80, y: 32)),
                .init(role: .mochi, from: .init(x: 68, y: 31)),
            ], quiet: 1.6, lines: [
                .thought("When it was over, the quiet was enormous. I think it had been arguing since before there was a road."),
                .thought("I do that. One head says go home. One says keep going. One says you're only walking so that you don't have to sit still."),
                .thought("I listened to the third one for a while. It had a point."),
                .thought("I kept walking anyway. But slower, and I looked at things."),
            ]),
        ])

        case .sorrel: return Cinematic(moment: self, track: .camp, shots: [
            .init(set: .place(.productionCave), cast: [
                .init(role: .sorrel, from: .init(x: 98, y: 31), facesLeft: true),
                .init(role: .lantern(isLit: true), from: .init(x: 62, y: 32)),
                .init(role: .mochi, from: .init(x: 28, y: 31), to: .init(x: 50, y: 31), seconds: 4),
            ], quiet: 1.8, lines: [
                .sorrel("Leave the glass on that, please. All the way. Thank you. I'm a moth. I have to be careful around new people's lanterns.", .flutter),
                .mochi("You're afraid of it?"),
                .sorrel("I love it. That's a different problem, and it looks the same from the outside."),
                .sorrel("Every moth I grew up with flew at the first bright thing and named it destiny. I decided to measure first. That was eleven years ago."),
                .mochi("And you never went up?"),
                .sorrel("I have four hundred maps of how to. They're excellent."),
                .sorrel("Here is the part that nobody likes. I've timed it. The light doesn't start on the mountain. It reaches the mountain, and then it comes here."),
                .mochi("Reaches it from where?"),
                .sorrel("Off the edge of my paper. I'd have to go and look."),
                .thought("Neither of us said anything for a bit. The flame leaned toward the cave."),
                .sorrel("If you get up there, would you come back and tell me? People always say they will."),
                .mochi("Come with me."),
                .sorrel("Ha. No."),
                .thought("And then, much later, when I thought Sorrel was asleep:"),
                .sorrel("Ask me again sometime.", .flutter),
            ]),
        ])

        case .insideTheMountain: return Cinematic(moment: self, track: .cave, shots: [
            .init(set: .place(.productionCave), cast: [
                .init(role: .lantern(isLit: true), from: .init(x: 26, y: 32), to: .init(x: 62, y: 32), seconds: 7),
                .init(role: .mochi, from: .init(x: 14, y: 31), to: .init(x: 50, y: 31), seconds: 7),
            ], lines: [
                .thought("There's no sky in here. So there's no light on the mountain. I'm in the mountain. I'm following it by memory.", .drip),
                .thought("It's funny how quickly you begin to wonder if you made it up."),
                .thought("Some of what lives here lets you pass once, and stops you the next time, and nothing about you has changed."),
            ]),
        ])

        case .theDark: return Cinematic(moment: self, track: .farewell, shots: [
            .init(set: .dark, quiet: 2.8, lines: [
                .thought("The flame went out an hour ago. I've been carrying the lantern as though it hadn't.", .blowOut),
                .thought("So. Here is everything I know. I left a warm room, because a piece of paper was blank."),
                .thought("I let the best person I ever met burn down to a button, so that I could cross some water."),
                .thought("And I still couldn't tell you what the light says. Only how bright it was."),
                .thought("I sat down. It was completely dark. There was nobody there to be anything for."),
                .thought("And I noticed that I was tapping. On the glass."),
                .signal("Long. Long. Long. Short."),
                .thought("I'd been doing it for miles. You don't tap a thing like that because you've seen it a few times on a mountain."),
                .thought("I'm not following it, I thought. I know it. I've known it for years."),
                .thought("And at the bottom of the lantern, something the size of a seed thought: well, finally.", .spark),
            ]),
        ])

        case .theClock: return Cinematic(moment: self, track: .shadow, shots: [
            .init(set: .place(.productionCave), cast: [
                .init(role: .foe(.deadline), from: .init(x: 104, y: 29)),
                .init(role: .lantern(isLit: true), from: .init(x: 34, y: 32)),
                .init(role: .mochi, from: .init(x: 24, y: 31), to: .init(x: 46, y: 31)),
            ], quiet: 1.8, lines: [
                .clock("LATE.", .toll),
                .mochi("For what?"),
                .clock("LATE. YOU SHOULD HAVE BEEN SOMEBODY BY NOW.", .toll),
                .thought("It had my voice. I hadn't expected that."),
                .mochi("I had a friend who took forty years, and went out exactly on time. I don't think you know what that word means."),
                .clock("TICK.", .tick),
                .mochi("Yes, all right. Come on, then."),
            ]),
        ])

        case .theMirror: return Cinematic(moment: self, track: .light, shots: [
            .init(set: .mirror, quiet: 2.6, lines: [
                .thought("After that there were stairs. I'd like to say that I ran.", .wind),
                .thought("At the top is a small round room. No keeper. No voice. Nobody waiting."),
                .thought("There's a mirror. That's all. It's as big as a house, and somebody used to polish it."),
                .thought("I had come all this way to ask a mirror what I'm for."),
                .signal("And it answered, the way it always does. Long. Long. Long. Short."),
                .thought("So I did what Sorrel would do. I turned around, to see where it came from."),
            ]),
            .init(set: .below(othersShow: false), quiet: 3, lines: [
                .thought("The cave. The water. The woods, the fields. And at the very end of it all, no bigger than a crumb, a window."),
                .thought("It's my window."),
                .thought("It's my lamp. It has a bad wire. I keep meaning to fix it."),
                .signal("Long. Long. Long. Short."),
            ]),
            .init(set: .below(othersShow: true), quiet: 2.6, lines: [
                .thought("And then I saw the others. The one with the sums has a window that faces this way. There are boats out there. There are people on the road.", .shimmer),
                .thought("All of them with their heads up. All of them finding their way by a thing that I was embarrassed about."),
                .thought("Nobody ever told me. I suppose nobody knew that it was a person."),
                .thought("I wasn't being called. I was the one calling. Every night, with my back to the window, wondering what I was for."),
            ]),
            .init(set: .mirror, quiet: 1.4, lines: [
                .thought("Low on the frame, where you'd only see it sitting down, there's a letter in old wax. A W."),
                .thought("You did see one get there, Wick.", .flare),
            ]),
        ], question: .init(
            text: "What about the wire?",
            answers: [(.leaveTheWire, "Leave it the way it is."), (.doItByHand, "Fix it, and give the signal by hand.")],
            replies: [
                .leaveTheWire: [
                    .thought("If I fix it, it's one more steady light, and nobody can tell it from a star."),
                    .thought("I think I'll leave it. All this time I was trying to get rid of the only part of me that anybody could see."),
                ],
                .doItByHand: [
                    .thought("I'll fix it. And then I'll stand there every night and do it by hand. Three long, one short."),
                    .thought("If it's going to be me, I'd like it to be on purpose."),
                ],
            ]
        ))

        case .homeAgain: return Cinematic(moment: self, track: .light, shots: [
            .init(set: .place(.productionCave), cast: [
                .init(role: .sorrel, from: .init(x: 92, y: 31), facesLeft: true),
                .init(role: .lantern(isLit: true), from: .init(x: 62, y: 32)),
                .init(role: .mochi, from: .init(x: 50, y: 31)),
            ], lines: [
                .sorrel("You came back.", .flutter),
                .mochi("You said to ask again."),
                .sorrel("It's a window, isn't it. Off the edge of my paper."),
                .sorrel("Somebody came down past here, my first winter. Soaked through. Tove, she was called. I offered her a map. She said she didn't need one, there was a light now."),
                .mochi("Do you want to go and look?"),
                .thought("Sorrel left the maps. Then went back for one. Then left it."),
            ]),
            .init(set: .water(bridge: .appearing), cast: [
                .init(role: .lantern(isLit: true), from: .init(x: 116, y: 32), to: .init(x: 66, y: 32), seconds: 9),
                .init(role: .mochi, from: .init(x: 128, y: 31), to: .init(x: 78, y: 31), seconds: 9, facesLeft: true),
                .init(role: .sorrel, from: .init(x: 146, y: 30), to: .init(x: 96, y: 30), seconds: 9, facesLeft: true),
            ], quiet: 2.4, lines: [
                .thought("The water was easier from this side. I had light with me, and I knew where the planks were.", .waves),
                .thought("I stopped in the middle, for Wick. You couldn't tell that it was the middle. I could."),
            ]),
            .init(set: .workroom, quiet: 2.2, lines: [
                .thought("Nobody stopped typing when I came in. Somebody said there was coffee. There wasn't. I've never been so happy.", .door),
                .thought("Things were breaking, and getting fixed. People finished, and went and lay down."),
                .thought("And every time, for a second, the whole room got a little brighter. I'd never noticed. You can only see it from outside.", .shimmer),
            ]),
            .init(set: .sill, quiet: 1.8, lines: [
                .thought("I stood the lantern on the sill. BRING IT BACK LIT. There you are.", .glass),
            ]),
            .init(set: .desk(slip: ""), lines: [
                .thought("The slip was still in my pocket. Still blank. Both sides.", .paper),
                .thought("I'd thought it meant that nobody had anything for me. I think it meant that nobody had got there first."),
                .thought("So I borrowed a pen from Pickle.", .scribble),
            ]),
            .init(set: .desk(slip: "KEEP A LIGHT ON"), quiet: 1.6, lines: [
                .signal("Long. Long. Long. Short."),
            ]),
        ])

        default: preconditionFailure("World 1 is in Script.swift")
        }
    }
}
