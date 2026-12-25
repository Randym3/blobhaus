/// The second chest of a stop. It has a lock, better things in it, and a page of the notebook.
struct Vault: Equatable, Sendable {
    /// What it takes to open it.
    enum Lock: Equatable, Sendable {
        /// Stop three pins at the right moment.
        case pins
        /// Repeat a row of long and short blinks.
        case echo
        /// Costs a spark, which only finished work gives off.
        case spark
    }

    let lock: Lock
    let gold: Int
    let items: [Item]
    var charm: Charm?
    let position: Position
}

extension Stage {
    /// Nil for camps.
    var vault: Vault? {
        let near = Position(x: 30, y: 40), far = Position(x: 133, y: 38)
        switch id {
        case "1-1": return Vault(lock: .pins, gold: 15, items: [.potion], position: near)
        case "1-2": return Vault(lock: .echo, gold: 20, items: [.tonic], position: far)
        case "1-3": return Vault(lock: .spark, gold: 25, items: [.potion], charm: .waxButton, position: near)
        case "1-5": return Vault(lock: .pins, gold: 40, items: [.ether, .smokeBall], position: far)
        case "1-6": return Vault(lock: .echo, gold: 50, items: [.bomb, .potion], position: near)
        case "1-7": return Vault(lock: .spark, gold: 60, items: [.ether], charm: .boatWhistle, position: near)
        case "2-1": return Vault(lock: .echo, gold: 80, items: [.potion, .tonic], position: far)
        case "2-2": return Vault(lock: .pins, gold: 90, items: [.bomb, .ether], position: near)
        case "2-3": return Vault(lock: .spark, gold: 100, items: [.potion], charm: .mothDust, position: near)
        case "2-5": return Vault(lock: .pins, gold: 120, items: [.ether, .bomb], position: far)
        case "2-6": return Vault(lock: .echo, gold: 140, items: [.spareHeart], position: near)
        case "2-7": return Vault(lock: .spark, gold: 160, items: [.potion], charm: .oldCompass, position: near)
        default: return nil
        }
    }
}

/// Small things with a story. They always work, as soon as they are found.
public enum Charm: String, CaseIterable, Codable, Sendable {
    case waxButton, boatWhistle, mothDust, oldCompass

    var name: String {
        switch self {
        case .waxButton: return "Wax Button"
        case .boatWhistle: return "Boat Whistle"
        case .mothDust: return "Moth Dust"
        case .oldCompass: return "Old Compass"
        }
    }

    var summary: String {
        switch self {
        case .waxButton: return "8% more health. Still warm."
        case .boatWhistle: return "6% more speed. Only you can hear it."
        case .mothDust: return "12% more focus. It gets everywhere."
        case .oldCompass: return "6% harder hits. It doesn't point north."
        }
    }

    func improve(_ gear: inout Gear) {
        switch self {
        case .waxButton: gear.health = (gear.health * 1.08).rounded()
        case .boatWhistle: gear.speed *= 1.06
        case .mothDust: gear.focus = (gear.focus * 1.12).rounded()
        case .oldCompass:
            gear.revolverDamage *= 1.06
            gear.strikeDamage *= 1.06
            gear.firstDamage *= 1.06
            gear.secondDamage *= 1.06
            gear.finaleDamage *= 1.06
        }
    }
}
