
internal import llvmc

/// A fixed-length vector type in LLVM IR.
public struct VectorType: IRType, Hashable {
  public let llvm: TypeRef

  public init(temporarilyWrapping llvm: TypeRef) {
    self.llvm = llvm
  }

  /// Creates a fixed-length vector type.
  public static func create<T: IRType>(
    _ count: Int,
    _ element: UnsafeReference<T>,
    in module: inout Module
  ) -> VectorType.UnsafeReference {
    precondition(count > 0 && count <= Int(UInt32.max))
    precondition(LLVMGetTypeContext(element.llvm.raw) == module.context)

    return VectorType.UnsafeReference(
      LLVMVectorType(element.llvm.raw, UInt32(count)))
  }

  /// The element type.
  public var element: AnyType.UnsafeReference {
    .init(LLVMGetElementType(llvm.raw))
  }

  /// The number of elements.
  public var count: Int {
    Int(LLVMGetVectorSize(llvm.raw))
  }
}

extension UnsafeReference<VectorType> {
  public init?(_ t: UnsafeReference<AnyType>) {
    if LLVMGetTypeKind(t.llvm.raw) == LLVMVectorTypeKind {
      self.init(t.llvm)
    } else {
      return nil
    }
  }
}
