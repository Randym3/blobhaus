/// The scenes of the story, in the order they happen.
///
/// The names are saved in the player's game, so a scene can get new words, but not a new name.
enum Moment: String, CaseIterable, Codable, Sendable {
    // World 1
    case blankSlip, firstSteps, afterTheFirst, whatGrew, theLantern, wick, darkWindows, theLitWindow, shorter, theWall, theCrossing
    // World 2
    case farShore, letterFromHome, threeHeads, theThirdHead, sorrel, insideTheMountain, theDark, theClock, theMirror, homeAgain

    /// What happens on the way into a stop. Nil when you simply walk in.
    static func before(_ stage: Stage) -> Moment? {
        switch stage.id {
        case "1-1": return .firstSteps
        case "1-3": return .whatGrew
        case "1-4": return .wick
        case "1-5": return .darkWindows
        case "1-6": return .shorter
        case "1-7": return .theWall
        case "2-1": return .farShore
        case "2-3": return .threeHeads
        case "2-4": return .sorrel
        case "2-5": return .insideTheMountain
        case "2-6": return .theDark
        case "2-7": return .theClock
        default: return nil
        }
    }

    /// What happens once everybody there is beaten.
    static func after(_ stage: Stage) -> Moment? {
        switch stage.id {
        case "1-1": return .afterTheFirst
        case "1-3": return .theLantern
        case "1-5": return .theLitWindow
        case "1-7": return .theCrossing
        case "2-2": return .letterFromHome
        case "2-3": return .theThirdHead
        case "2-7": return .theMirror
        default: return nil
        }
    }

    /// For the list of scenes in the notebook.
    var title: String {
        switch self {
        case .blankSlip: return "The Blank Slip"
        case .firstSteps: return "Past the Fence"
        case .afterTheFirst: return "Things That Bite"
        case .whatGrew: return "What Grew"
        case .theLantern: return "The Lantern"
        case .wick: return "Wick"
        case .darkWindows: return "Dark Windows"
        case .theLitWindow: return "The Lit One"
        case .shorter: return "Shorter"
        case .theWall: return "One Stone, Once"
        case .theCrossing: return "What Light Costs"
        case .farShore: return "The Far Shore"
        case .letterFromHome: return "A Letter About a Chair"
        case .threeHeads: return "Three Heads"
        case .theThirdHead: return "The Third One"
        case .sorrel: return "Sorrel"
        case .insideTheMountain: return "Inside the Mountain"
        case .theDark: return "The Dark"
        case .theClock: return "Late"
        case .theMirror: return "The Mirror"
        case .homeAgain: return "Bring It Back Lit"
        }
    }
}

/// What the player decides on top of the mountain. It decides how the lamp in the workroom burns from then on.
public enum Ending: String, Codable, Sendable {
    /// The bad wire stays. Long, long, long, short.
    case leaveTheWire
    /// The wire gets fixed, and the signal is given by hand.
    case doItByHand
}
