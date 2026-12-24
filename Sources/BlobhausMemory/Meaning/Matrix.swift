#if canImport(Accelerate)
import Accelerate
#else
import CBLAS
#endif

/// Rows of numbers, one after another.
struct Matrix {
    let rows: Int
    let columns: Int
    var numbers: [Float]

    init(rows: Int, columns: Int, numbers: [Float]) {
        precondition(numbers.count == rows * columns)
        self.rows = rows
        self.columns = columns
        self.numbers = numbers
    }

    /// The Mac does this on its matrix hardware, which makes it fast enough to run on every request.
    static func * (left: Matrix, right: Matrix) -> Matrix {
        precondition(left.columns == right.rows)
        var product = [Float](repeating: 0, count: left.rows * right.columns)
        #if canImport(Accelerate)
        vDSP_mmul(left.numbers, 1, right.numbers, 1, &product, 1, vDSP_Length(left.rows), vDSP_Length(right.columns), vDSP_Length(left.columns))
        #else
        cblas_sgemm(
            CblasRowMajor, CblasNoTrans, CblasNoTrans, blasint(left.rows), blasint(right.columns), blasint(left.columns),
            1, left.numbers, blasint(left.columns), right.numbers, blasint(right.columns), 0, &product, blasint(right.columns)
        )
        #endif
        return Matrix(rows: left.rows, columns: right.columns, numbers: product)
    }

    static func + (left: Matrix, right: Matrix) -> Matrix {
        Matrix(rows: left.rows, columns: left.columns, numbers: zip(left.numbers, right.numbers).map(+))
    }

    var turned: Matrix {
        var result = [Float](repeating: 0, count: numbers.count)
        for row in 0..<rows {
            for column in 0..<columns { result[column * rows + row] = numbers[row * columns + column] }
        }
        return Matrix(rows: columns, columns: rows, numbers: result)
    }

    /// Some neighboring columns.
    func slice(_ range: Range<Int>) -> Matrix {
        var result: [Float] = []
        result.reserveCapacity(rows * range.count)
        for row in 0..<rows { result += numbers[(row * columns + range.lowerBound)..<(row * columns + range.upperBound)] }
        return Matrix(rows: rows, columns: range.count, numbers: result)
    }

    /// Changes one row at a time.
    mutating func updateRows(_ change: (UnsafeMutableBufferPointer<Float>) -> Void) {
        numbers.withUnsafeMutableBufferPointer { all in
            for row in 0..<rows { change(UnsafeMutableBufferPointer(rebasing: all[(row * columns)..<((row + 1) * columns)])) }
        }
    }
}
