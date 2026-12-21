
import SwiftyLLVM
import XCTest

final class VectorTypeTests: XCTestCase {

  func testCount() throws {
    var m = try Module("foo", targetMachine: .host())
    let v4 = VectorType.create(4, m.float, in: &m)
    let v16 = VectorType.create(16, m.float, in: &m)

    XCTAssertEqual(v4.unsafe[].count, 4)
    XCTAssertEqual(v16.unsafe[].count, 16)
  }

  func testElement() throws {
    var m = try Module("foo", targetMachine: .host())
    let f = m.float
    let v = VectorType.create(4, f, in: &m)

    XCTAssertEqual(FloatingPointType.UnsafeReference(v.unsafe[].element), f)
  }

  func testConversion() throws {
    var m = try Module("foo", targetMachine: .host())

    let v = VectorType.create(4, m.float, in: &m)
    XCTAssertNotNil(VectorType.UnsafeReference(v.t))

    let a = m.arrayType(4, m.float)
    XCTAssertNil(VectorType.UnsafeReference(a.t))
  }

  func testEquality() throws {
    var m = try Module("foo", targetMachine: .host())

    let v4a = VectorType.create(4, m.float, in: &m).unsafe[]
    let v4b = VectorType.create(4, m.float, in: &m).unsafe[]
    XCTAssertEqual(v4a, v4b)

    let v16 = VectorType.create(16, m.float, in: &m).unsafe[]
    XCTAssertNotEqual(v4a, v16)
  }

  func testMatrixMultiplyIntrinsicCall() throws {
    var m = try Module("foo", targetMachine: .host())

    let f32 = m.float
    let result = VectorType.create(4, f32, in: &m)
    let matrix = VectorType.create(16, f32, in: &m)
    let vector = VectorType.create(4, f32, in: &m)

    let intrinsic = try XCTUnwrap(m.intrinsic(
      named: IntrinsicFunction.llvm.matrix.multiply,
      for: [result.t, matrix.t, vector.t]
    ))

    let function = m.declareFunction(
      "matrix_vector_multiply",
      m.functionType(from: [matrix.t, vector.t], to: result.t)
    )
    let entry = m.appendBlock(to: function)

    let call = m.insertCall(
      intrinsic,
      on: [
        function.unsafe[].parameters[0].v,
        function.unsafe[].parameters[1].v,
        m.i32.unsafe[].constant(4).v,
        m.i32.unsafe[].constant(4).v,
        m.i32.unsafe[].constant(1).v
      ],
      at: m.endOf(entry)
    )

    m.insertReturn(call, at: m.endOf(entry))

    XCTAssertNoThrow(try m.verify())

    XCTAssertEqual(
      m.llCode().trimmingCharacters(in: .whitespacesAndNewlines),
      """
      ; ModuleID = 'foo'
      source_filename = "foo"

      ; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
      declare <4 x float> @llvm.matrix.multiply.v4f32.v16f32.v4f32(<16 x float>, <4 x float>, i32 immarg, i32 immarg, i32 immarg) #0

      define <4 x float> @matrix_vector_multiply(<16 x float> %0, <4 x float> %1) {
        %3 = call <4 x float> @llvm.matrix.multiply.v4f32.v16f32.v4f32(<16 x float> %0, <4 x float> %1, i32 4, i32 4, i32 1)
        ret <4 x float> %3
      }

      attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
      """
    )
  }
}
