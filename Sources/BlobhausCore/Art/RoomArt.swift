import Foundation

/// The empty office, looked at from above: walls, floor, and all the furniture. Put together and looked at once.
final class RoomArt: @unchecked Sendable {
    /// High up in front of the room, so everybody can be seen at the same time.
    static let eye: Eye = {
        let down = 0.7, middle = Vector(75, 9, 45), distance: Float = 250
        return Eye(at: middle + Vector(0, Float(sin(down)) * distance, Float(cos(down)) * distance), lookingDown: down, spread: 0.335)
    }()

    static func of(_ lighting: Lighting) -> RoomArt { lighting == .night ? night : day }

    private static let night = RoomArt(.night), day = RoomArt(.day)

    /// Everything that never moves. The light on the mountain does, so it is put in later.
    let still: Exposure
    private let empty: Diorama

    static let sign = Vector(46, 17, 1)
    static let windowMiddle = Vector(14, 17, 0)
    private static let wallHeight = 30.0

    private init(_ lighting: Lighting) {
        var world = Diorama(eye: Self.eye), dice = Dice(seed: 7)
        world.ground = Ground(kind: .planks, near: Glow(0.15, 0.125, 0.12), far: Glow(0.13, 0.11, 0.105), backEdge: 0, sides: -2...152)
        world.hazeStart = 4000
        world.moonlight = lighting == .night ? 0.34 : 0.85
        world.dusk = lighting == .night ? 0.15 : 0.3
        Self.addLamps(to: &world, strength: lighting == .night ? 1 : 0.35)
        // Movers get the same light, but none of the walls.
        empty = world
        world.add(Self.walls(lighting, &dice), at: .zero)
        Self.furnish(&world, &dice)
        still = Exposure(columns: Sheet.usualColumns, rows: Sheet.usualRows)
        still.take(world)
    }

    /// A fresh picture that only needs whatever moves.
    func diorama(clock: Double) -> Diorama {
        var world = empty
        world.clock = clock
        world.writings = Self.writings
        return world
    }

    // MARK: Light

    /// Over the desks, the table, and the lounge.
    private static func addLamps(to world: inout Diorama, strength: Double) {
        for row in [38.0, 64] { for x in [14.0, 36, 58, 80] { world.lamp(at: Vector(Float(x), 20, Float(row)), Ink(0xFFC98A), reach: 11, 0.95 * strength) } }
        world.lamp(at: Vector(124, 24, 38), Ink(0xFFC98A), reach: 19, 1.05 * strength)
        world.lamp(at: Vector(124, 22, 72), Ink(0xFFC98A), reach: 17, 1.05 * strength)
        world.lamp(at: Vector(46, 17, 9), Ink(0xFF9AC0), reach: 13, 0.9 * strength)
    }

    // MARK: Walls

    private static func walls(_ lighting: Lighting, _ dice: inout Dice) -> Model {
        var model = Model()
        let wall = Material(Ink(0x7F86A0), 0.36), trim = Material(Ink(0xA5ACC2), 0.55), glass = lighting == .night ? Ink(0x141C38) : Ink(0x8FB8D8)
        model.block(75, wallHeight / 2, -1.5, 78, wallHeight / 2, 1.2, wall)
        model.block(75, 1, 0, 78, 1, 0.6, trim)
        model.block(75, wallHeight, -1, 79, 0.7, 2, trim)
        for x in [-2.4, 152.4] { model.block(x, 4, 46, 1.2, 4, 48, wall) }
        addWindow(glass, trim, isNight: lighting == .night, to: &model)
        // The sign, on a dark board.
        model.block(46, 17, 0.2, 21, 7, 0.4, Material(Ink(0x2A2E3E), 0.35, edge: Ink(0x6A7086)))
        // The whiteboard.
        model.block(127, 17, 0.2, 14.6, 8, 0.5, FurnitureModels.metal)
        model.block(127, 17, 0.6, 14, 7.4, 0.3, Material(Ink(0x4A5166), 0.5))
        addPartition(trim, to: &model)
        return model
    }

    private static func addWindow(_ glass: Ink, _ trim: Material, isNight: Bool, to model: inout Model) {
        let x = Double(windowMiddle.x), up = Double(windowMiddle.y)
        model.block(x, up, 0, 10.6, 8.2, 0.3, .light(glass, isNight ? 0.8 : 0.55))
        // Hills, and the mountain behind them.
        model.cone(x - 3, up - 3.4, 0.5, 7, top: 0.05, 4.4, Material(Ink(0x7F8CA6), 0.45).rough)
        model.cone(x + 5.4, up - 5, 0.8, 6, top: 0.05, 2.8, Material(Ink(0x5E6C84), 0.45).rough)
        model.ball(x + 5.6, up + 4.2, 0.4, 1.7, .light(isNight ? Ink(0xEDF2FF) : Ink(0xFFE08A), 0.95))
        for side in [-1.0, 0, 1] { model.block(x + side * 10.8, up, 1, side == 0 ? 0.35 : 0.7, 8.6, 0.6, trim) }
        for side in [-1.0, 0, 1] { model.block(x, up + side * 8.4, 1, 11.4, side == 0 ? 0.35 : 0.7, 0.6, trim) }
        model.block(x, up - 9.2, 2, 12, 0.5, 1.8, trim)
    }

    /// The walls of the meeting room are low, so you can look over them.
    private static func addPartition(_ trim: Material, to model: inout Model) {
        let left = Double(FloorPlan.meetingRoomLeftWall) + 1, front = Double(FloorPlan.meetingRoomFrontWall) * 2 + 1.6, door = FloorPlan.meetingRoomDoorway
        let wall = Material(Ink(0x7F86A0), 0.45)
        model.block(left, 3.6, front / 2, 0.8, 3.6, front / 2, wall)
        model.block(left, 7.4, front / 2, 1.1, 0.4, front / 2, trim)
        for (from, to) in [(left, Double(door.lowerBound)), (Double(door.upperBound) + 1, 152)] {
            model.block((from + to) / 2, 3.6, front, (to - from) / 2, 3.6, 0.8, wall)
            model.block((from + to) / 2, 7.4, front, (to - from) / 2 + 0.3, 0.4, 1.1, trim)
        }
    }

    // MARK: Furniture

    /// The middle of a desk, on the floor.
    static func deskSpot(_ corner: Cell) -> Vector { Vector(Float(corner.column) + 10.5, 0, Float(corner.row) * 2 + 15.6) }

    private static func furnish(_ world: inout Diorama, _ dice: inout Dice) {
        func put(_ model: Model, _ x: Double, _ z: Double, halfWidth: Double, halfDepth: Double) {
            let spot = Vector(Float(x), 0, Float(z))
            world.add(model, at: spot)
            world.shade(at: spot, halfWidth: halfWidth, halfDepth: halfDepth, strength: 0.65)
        }
        for corner in FloorPlan.desks {
            let spot = deskSpot(corner)
            put(FurnitureModels.desk(), Double(spot.x), Double(spot.z), halfWidth: 12, halfDepth: 6)
            world.add(FurnitureModels.laptop(color: nil), at: spot + FurnitureModels.laptop, facing: Heading(-0.12, 1))
        }
        put(FurnitureModels.meetingTable(), 124, 37, halfWidth: 16, halfDepth: 8)
        put(FurnitureModels.couch(), 120.5, 64, halfWidth: 14, halfDepth: 7)
        put(FurnitureModels.coffeeBar(), 141.5, 63, halfWidth: 8, halfDepth: 6)
        put(FurnitureModels.bookshelf(&dice), 86, 2.2, halfWidth: 18, halfDepth: 5)
        for (x, row) in [(6.5, 13.0), (101, 43), (147, 13), (84, 43)] { put(FurnitureModels.plant(), x, (row + 1) * 2, halfWidth: 4, halfDepth: 4) }
        var rugs = Model()
        rugs.ball(47.5, 0, 82, 25, 0.3, 6.4, Material(Ink(0x7580A6), 0.42, edge: Ink(0x8E9AC8)))
        rugs.ball(47.5, 0.1, 82, 17, 0.4, 4, Material(Ink(0x9AA4CC), 0.55))
        rugs.block(8.5, 0.1, 88.6, 5.6, 0.2, 2, Material(Ink(0xA0866F), 0.6))
        world.add(rugs, at: .zero)
    }

    // MARK: Words on the walls

    private static let writings: [Diorama.Writing] = {
        var world = Diorama(eye: eye)
        let chalk = Ink(0xE6EAF6), red = Ink(0xFF7A6A)
        for (row, line) in ["TODO", "[x] blobs", "[ ] bugs", "[ ] sleep"].enumerated() { world.write(line, at: Vector(118.5, Float(22.4 - Double(row) * 3.4), 1.4), row == 2 ? red : chalk, brightness: row == 0 ? 1 : 0.8) }
        // Somebody drew boxes and arrows. It explains everything.
        for (row, line) in ["+---+   /\\", "| ? |->/  \\", "+---+  ----", "~~^~~^~~~"].enumerated() { world.write(line, at: Vector(133, Float(22.4 - Double(row) * 3.4), 1.4), row == 3 ? red : Ink(0x9CC4FF), brightness: 0.85) }
        world.write("THE TABLE", at: Vector(111.5, 4, 53), Ink(0xC4CAE0), brightness: 0.8)
        world.write("LOUNGE", at: Vector(142.5, 4, 53), Ink(0xC4CAE0), brightness: 0.8)
        world.write(":: EXIT ::", at: Vector(8.5, 1, 88.6), Ink(0x9AF0B0))
        return world.writings
    }()
}
