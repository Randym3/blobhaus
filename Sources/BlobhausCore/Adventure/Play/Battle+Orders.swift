/// What the player can tell the hero to do.
enum Order: Equatable, Sendable {
    case attack
    case openSkills
    case openItems
    case skill(Skill)
    case item(Item)
    case guardUp
    case run
}

extension Battle {
    /// Where the menus are on screen, in cells.
    enum Layout {
        static let commands = (left: 5.0, top: 35.9, width: 23.0)
        static let list = (left: 33.0, top: 36.2, width: 30.0)
    }

    // MARK: Menus

    mutating func openCommands() {
        let isTrapped = isBossFight
        var menu = Menu<Order>(rows: [
            .init(name: "Attack", hint: "Costs nothing. Press again as it lands to hit harder.", choice: .attack),
            .init(name: "Skills", hint: "What you have learned so far.", choice: .openSkills),
            .init(name: "Items", hint: "What is in your bag.", isReady: bag.contains { $0.value > 0 && $0.key != .spareHeart }, choice: .openItems),
            .init(name: "Defend", hint: "Take half, block better, and rest until your next turn.", choice: .guardUp),
            .init(name: "Run", hint: isTrapped ? "There is no running from this one." : "Works \(Int(chanceToRun * 100))% of the time.", isReady: !isTrapped, choice: .run),
        ], left: Layout.commands.left, top: Layout.commands.top, columnWidth: Layout.commands.width)
        menu.put(cursor: lastCommand)
        menus = [menu]
        aiming = nil
    }

    private mutating func openSkills() {
        let rows = heroClass.skills(at: hero.level).map { skill in
            Menu<Order>.Row(name: skill.name, detail: skill.price, hint: skill.summary, isReady: canPay(for: skill), choice: .skill(skill))
        }
        open(rows)
    }

    private mutating func openItems() {
        let rows = Item.allCases.filter { (bag[$0] ?? 0) > 0 }.map { item in
            let isReady = item != .spareHeart && !(item == .smokeBall && isBossFight)
            return Menu<Order>.Row(name: item.name, detail: "x\(bag[item] ?? 0)", hint: item.summary, isReady: isReady, choice: .item(item))
        }
        open(rows)
    }

    private mutating func open(_ rows: [Menu<Order>.Row]) {
        menus.append(Menu(rows: rows, left: Layout.list.left, top: Layout.list.top, columnWidth: Layout.list.width, columns: 2))
    }

    func canPay(for skill: Skill) -> Bool { hero.energy >= skill.energy && hero.mana >= skill.mana }

    // MARK: Listening

    mutating func point(at pointer: Position, underneath: Position) {
        guard case .choosing = phase else { return }
        if aiming != nil {
            if let foe = foe(near: underneath) { aiming?.target = foe }
        } else if !menus.isEmpty {
            menus[menus.count - 1].point(at: pointer)
        }
    }

    /// `underneath` is the spot in the place where the mouse points.
    mutating func hear(_ press: Press, underneath: Position?) {
        switch phase {
        case .acting:
            switch press {
            case .confirm, .click: pressInTime()
            default: break
            }
        case .choosing: choose(press, underneath: underneath)
        default: break
        }
    }

    private mutating func choose(_ press: Press, underneath: Position?) {
        if press.movesCursor { cues.append(.move) }
        if aiming != nil { return aim(press, underneath: underneath) }
        if press == .back, menus.count > 1 {
            menus.removeLast()
            return
        }
        // A click on the first menu while the second one is open goes back.
        if case .click(let pointer) = press, menus.count > 1, menus[menus.count - 1].row(under: pointer) == nil, menus[0].row(under: pointer) != nil {
            menus.removeLast()
        }
        guard let order = menus[menus.count - 1].hear(press) else { return }
        lastCommand = menus[0].cursor
        cues.append(.pick)
        switch order {
        case .openSkills: openSkills()
        case .openItems: openItems()
        case .attack: aimOrCarryOut(order, reach: heroClass.attack.reach)
        case .skill(let skill): aimOrCarryOut(order, reach: skill.action.reach)
        case .item, .guardUp, .run: carryOut(order, on: Battle.heroID)
        }
    }

    // MARK: Aiming

    private mutating func aimOrCarryOut(_ order: Order, reach: Action.Reach) {
        guard let first = foes.first else { return }
        if reach == .one, foes.count > 1 {
            aiming = Aiming(order: order, target: first.id)
        } else {
            carryOut(order, on: first.id)
        }
    }

    private mutating func aim(_ press: Press, underneath: Position?) {
        guard let aiming else { return }
        let ids = foes.sorted { $0.home.x < $1.home.x }.map(\.id)
        let index = ids.firstIndex(of: aiming.target) ?? 0
        switch press {
        case .left, .up: self.aiming?.target = ids[(index + ids.count - 1) % ids.count]
        case .right, .down: self.aiming?.target = ids[(index + 1) % ids.count]
        case .confirm: carryOut(aiming.order, on: ids[index])
        case .click:
            guard let underneath, let foe = foe(near: underneath) else { return }
            carryOut(aiming.order, on: foe)
        case .back: self.aiming = nil
        case .bag, .swap, .notebook: break
        }
    }

    private func foe(near spot: Position) -> Fighter.ID? {
        func distance(_ foe: Fighter) -> Double { Position(x: foe.home.x, y: foe.home.y - 2.5).distance(to: spot) }
        guard let nearest = foes.min(by: { distance($0) < distance($1) }), distance(nearest) < nearest.girth + 6 else { return nil }
        return nearest.id
    }

    // MARK: Doing it

    mutating func carryOut(_ order: Order, on target: Fighter.ID) {
        menus = []
        aiming = nil
        switch order {
        case .attack: perform(heroClass.attack, by: Battle.heroID, on: target)
        case .skill(let skill):
            hero.energy -= skill.energy
            hero.mana -= skill.mana
            perform(skill.action, by: Battle.heroID, on: target)
        case .item(let item): use(item)
        case .guardUp:
            hero.isGuarding = true
            hero.gain(energy: 16)
            hero.gain(mana: hero.stats.mana * 0.08)
            show(.sparkle, at: hero.home)
            cues.append(.charge)
            endTurn(of: Battle.heroID)
        case .run:
            let succeeds = Double.random(in: 0..<1, using: &dice) < chanceToRun
            turnsSpentRunning += 1
            show(.dust, at: hero.home)
            cues.append(.away)
            change(to: .running(succeeds: succeeds))
        case .openSkills, .openItems: break
        }
    }

    /// Better for quick heroes, and better with every try.
    var chanceToRun: Double {
        let fastest = foes.map(\.speed).max() ?? 1
        return min(0.95, max(0.3, 0.5 + 0.35 * (hero.speed / fastest - 1)) + 0.2 * Double(turnsSpentRunning))
    }

    private mutating func use(_ item: Item) {
        bag[item] = max(0, (bag[item] ?? 0) - 1)
        switch item {
        case .potion: perform(Action(name: item.name, style: .gather, reach: .me, healing: 0.5), by: Battle.heroID, on: Battle.heroID)
        case .ether:
            hero.gain(mana: hero.stats.mana * 0.5)
            show(.number("+\(Int(hero.stats.mana * 0.5)) MP", .shield), at: hero.home)
            perform(Action(name: item.name, style: .gather, reach: .me), by: Battle.heroID, on: Battle.heroID)
        case .tonic:
            hero.gain(energy: 60)
            show(.number("+60 EN", .gold), at: hero.home)
            perform(Action(name: item.name, style: .gather, reach: .me), by: Battle.heroID, on: Battle.heroID)
        case .bomb: perform(Action(name: item.name, style: .spell(.fire), reach: .everyone, power: bombPower), by: Battle.heroID, on: Battle.heroID)
        case .smokeBall:
            show(.puff, at: hero.home)
            cues.append(.away)
            change(to: .running(succeeds: true))
        case .spareHeart: endTurn(of: Battle.heroID)
        }
    }

    /// A bomb is worth the same for every class, so it makes up for a weak arm.
    private var bombPower: Double { 1.4 * HeroClass.knight.stats(at: hero.level).attack / hero.stats.attack }
}
