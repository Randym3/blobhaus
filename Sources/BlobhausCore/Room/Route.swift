/// Finds a way around the furniture.
enum Route {
    /// Straight legs from `start` to `goal`. Empty when there is no way through.
    static func from(_ start: Cell, to goal: Cell) -> [Cell] {
        let steps = shortestSteps(from: start, to: goal)
        guard var corner = steps.first else { return [] }
        var legs: [Cell] = []
        for (step, next) in zip(steps, steps.dropFirst()) where !hasClearWalk(from: corner, to: next) {
            legs.append(step)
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
            let position = Position(
                x: Double(start.column) + Double(end.column - start.column) * share,
                y: Double(start.row) + Double(end.row - start.row) * share
            )
            return FloorPlan.walkableCells.contains(position.cell)
        }
    }
}
