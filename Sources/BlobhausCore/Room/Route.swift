/// Finds a way around the furniture.
enum Route {
    /// Straight legs from `start` to `goal`. Empty when there is no way through.
    static func from(_ start: Position, to goal: Position) -> [Position] {
        let steps = shortestSteps(from: start.cell, to: goal.cell)
        guard var corner = steps.first else { return [] }
        var legs: [Position] = []
        for (step, next) in zip(steps, steps.dropFirst()) where !hasClearWalk(from: corner, to: next) {
            legs.append(step.center)
            corner = step
        }
        return legs + [goal]
    }

    private static func shortestSteps(from start: Cell, to goal: Cell) -> [Cell] {
        var cameFrom: [Cell: Cell] = [start: start]
        var frontier = [start]
        var visited = 0
        while visited < frontier.count, cameFrom[goal] == nil {
            let cell = frontier[visited]
            visited += 1
            for neighbor in neighbors(of: cell) where cameFrom[neighbor] == nil && FloorPlan.walkableCells.contains(neighbor) {
                cameFrom[neighbor] = cell
                frontier.append(neighbor)
            }
        }
        guard cameFrom[goal] != nil else { return [] }

        var steps = [goal]
        while let previous = cameFrom[steps[steps.count - 1]], previous != steps[steps.count - 1] {
            steps.append(previous)
        }
        return steps.reversed()
    }

    private static func neighbors(of cell: Cell) -> [Cell] {
        [(1, 0), (-1, 0), (0, 1), (0, -1)].map { Cell(column: cell.column + $0.0, row: cell.row + $0.1) }
    }

    private static func hasClearWalk(from start: Cell, to end: Cell) -> Bool {
        let strides = max(abs(end.column - start.column), abs(end.row - start.row))
        guard strides > 0 else { return true }
        return (0...strides).allSatisfy { stride in
            let share = Double(stride) / Double(strides)
            let stride = Position(
                x: start.center.x + (end.center.x - start.center.x) * share,
                y: start.center.y + (end.center.y - start.center.y) * share
            )
            return FloorPlan.walkableCells.contains(stride.cell)
        }
    }
}
