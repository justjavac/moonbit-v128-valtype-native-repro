///|
#valtype
priv struct Packed(V128, Int32)

///|
#inline(never)
fn pack() -> Packed {
  Packed(@simd.i8x16_splat(0x80), 0)
}

///|
fn main {
  let Packed(vector, offset) = pack()
  println(@simd.i8x16_bitmask(vector) + offset)
}
