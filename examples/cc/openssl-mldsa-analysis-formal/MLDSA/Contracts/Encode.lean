import Cleanroom
import MLDSA.Contracts.Defs
import MLDSA.Contracts.Arith

namespace MLDSA

theorem enc_binds (w size : Nat) (m : UInt32 → Nat) (hm : m 0 < 2 ^ w) (hs : 0 < size) :
    Cleanroom.RelatesBinds (EncodePre w m)
      (fun (x : Poly × Nat) (r : Option (List UInt8)) => r = encodeSpec w size m x) :=
  relates_binds_of (encodeSpec w size m) (a := (zeroPoly, size)) (a' := (zeroPoly, 0))
    (fun _ => hm) (fun _ => hm) (by simp [encodeSpec, hs])

theorem dec_varies (w size : Nat) (f : Nat → Option UInt32)
    (h : (decodeSpec w size f (List.replicate size 0)).isSome = true) (hs : 0 < size) :
    ∃ a b, decodeSpec w size f a ≠ decodeSpec w size f b :=
  ⟨[], List.replicate size 0, ne_of_isSome (by simp [decodeSpec, hs]) h⟩

/-! Encoders and decoders of polynomials. The input of an encoder is the
polynomial and the room left in the packet. -/

def c_poly_encode_4_bits : Cleanroom.Contract :=
  Cleanroom.Contract.relates 2 "poly_encode_4_bits"
    (EncodePre 4 (fun c => c.toNat))
    (fun (x : Poly × Nat) (r : Option (List UInt8)) =>
      r = encodeSpec 4 128 (fun c => c.toNat) x)
    (enc_binds 4 128 _ (by decide) (by decide))

def c_poly_encode_6_bits : Cleanroom.Contract :=
  Cleanroom.Contract.relates 2 "poly_encode_6_bits"
    (EncodePre 6 (fun c => c.toNat))
    (fun (x : Poly × Nat) (r : Option (List UInt8)) =>
      r = encodeSpec 6 192 (fun c => c.toNat) x)
    (enc_binds 6 192 _ (by decide) (by decide))

def c_poly_encode_10_bits : Cleanroom.Contract :=
  Cleanroom.Contract.relates 2 "poly_encode_10_bits"
    (EncodePre 10 (fun c => c.toNat))
    (fun (x : Poly × Nat) (r : Option (List UInt8)) =>
      r = encodeSpec 10 320 (fun c => c.toNat) x)
    (enc_binds 10 320 _ (by decide) (by decide))

def c_poly_decode_10_bits : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_decode_10_bits"
    (decodeSpec 10 320 (fun n => some (UInt32.ofNat n)))
    (dec_varies 10 320 _ (by decide +kernel) (by decide))

def c_poly_encode_signed_4 : Cleanroom.Contract :=
  Cleanroom.Contract.relates 2 "poly_encode_signed_4"
    (EncodePre 4 (fun c => (modSub 4 c).toNat))
    (fun (x : Poly × Nat) (r : Option (List UInt8)) =>
      r = encodeSpec 4 128 (fun c => (modSub 4 c).toNat) x)
    (enc_binds 4 128 _ (by decide) (by decide))

def c_poly_decode_signed_4 : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_decode_signed_4"
    (decodeSpec 4 128 (fun n => if n > 8 then none else some (modSub 4 (UInt32.ofNat n))))
    (dec_varies 4 128 _ (by decide +kernel) (by decide))

def c_poly_encode_signed_2 : Cleanroom.Contract :=
  Cleanroom.Contract.relates 2 "poly_encode_signed_2"
    (EncodePre 3 (fun c => (modSub 2 c).toNat))
    (fun (x : Poly × Nat) (r : Option (List UInt8)) =>
      r = encodeSpec 3 96 (fun c => (modSub 2 c).toNat) x)
    (enc_binds 3 96 _ (by decide) (by decide))

def c_poly_decode_signed_2 : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_decode_signed_2"
    (decodeSpec 3 96 (fun n => if n > 4 then none else some (modSub 2 (UInt32.ofNat n))))
    (dec_varies 3 96 _ (by decide +kernel) (by decide))

def c_poly_encode_signed_two_to_power_12 : Cleanroom.Contract :=
  Cleanroom.Contract.relates 2 "poly_encode_signed_two_to_power_12"
    (EncodePre 13 (fun c => (modSub 4096 c).toNat))
    (fun (x : Poly × Nat) (r : Option (List UInt8)) =>
      r = encodeSpec 13 416 (fun c => (modSub 4096 c).toNat) x)
    (enc_binds 13 416 _ (by decide) (by decide))

def c_poly_decode_signed_two_to_power_12 : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_decode_signed_two_to_power_12"
    (decodeSpec 13 416 (fun n => some (modSub 4096 (UInt32.ofNat n))))
    (dec_varies 13 416 _ (by decide +kernel) (by decide))

def c_poly_encode_signed_two_to_power_19 : Cleanroom.Contract :=
  Cleanroom.Contract.relates 2 "poly_encode_signed_two_to_power_19"
    (EncodePre 20 (fun c => (modSub 524288 c).toNat))
    (fun (x : Poly × Nat) (r : Option (List UInt8)) =>
      r = encodeSpec 20 640 (fun c => (modSub 524288 c).toNat) x)
    (enc_binds 20 640 _ (by decide) (by decide))

def c_poly_decode_signed_two_to_power_19 : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_decode_signed_two_to_power_19"
    (decodeSpec 20 640 (fun n => some (modSub 524288 (UInt32.ofNat n))))
    (dec_varies 20 640 _ (by decide +kernel) (by decide))

def c_poly_encode_signed_two_to_power_17 : Cleanroom.Contract :=
  Cleanroom.Contract.relates 2 "poly_encode_signed_two_to_power_17"
    (EncodePre 18 (fun c => (modSub 131072 c).toNat))
    (fun (x : Poly × Nat) (r : Option (List UInt8)) =>
      r = encodeSpec 18 576 (fun c => (modSub 131072 c).toNat) x)
    (enc_binds 18 576 _ (by decide) (by decide))

def c_poly_decode_signed_two_to_power_17 : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_decode_signed_two_to_power_17"
    (decodeSpec 18 576 (fun n => some (modSub 131072 (UInt32.ofNat n))))
    (dec_varies 18 576 _ (by decide +kernel) (by decide))

/-! Key encodings pk_encode and sk_encode: see `Core.lean` (they speak of key state). -/

theorem hintEnc_binds :
    Cleanroom.RelatesBinds HintEncPre
      (fun (x : Vec × Nat × Nat) (r : Option (List UInt8)) => r = hintEncSpec x) :=
  relates_binds_of hintEncSpec (a := ([], 0, 0)) (a' := ([zeroPoly], 0, 0))
    (by simp [HintEncPre]) (by unfold HintEncPre; decide +kernel) (by decide +kernel)

/-- Input: the hint vector, omega and the room left in the packet. -/
def c_hint_bits_encode : Cleanroom.Contract :=
  Cleanroom.Contract.relates 2 "hint_bits_encode" HintEncPre
    (fun (x : Vec × Nat × Nat) (r : Option (List UInt8)) => r = hintEncSpec x)
    hintEnc_binds

/-- Input: `k`, omega and the remaining bytes. -/
def c_hint_bits_decode : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "hint_bits_decode" hintDecSpec
    ⟨(1, 0, []), (0, 0, []), ne_of_isSome (by decide +kernel) (by decide +kernel)⟩

def c_ossl_ml_dsa_sig_encode : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_sig_encode"
def c_ossl_ml_dsa_sig_decode : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_sig_decode"

/-- Input: the bytes and gamma1. -/
def decodeMaskSpec (x : List UInt8 × UInt32) : Option Poly :=
  (if x.2 = 524288 then
    decodeSpec 20 640 (fun n => some (modSub 524288 (UInt32.ofNat n))) x.1
  else decodeSpec 18 576 (fun n => some (modSub 131072 (UInt32.ofNat n))) x.1).map Prod.fst

def c_ossl_ml_dsa_poly_decode_expand_mask : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "ossl_ml_dsa_poly_decode_expand_mask" decodeMaskSpec
    ⟨([], 524288), (List.replicate 640 0, 524288),
     ne_of_isSome (by decide +kernel) (by decide +kernel)⟩

theorem w1_binds :
    Cleanroom.RelatesBinds W1Pre
      (fun (x : Vec × UInt32 × Nat) (r : Option (List UInt8)) => r = w1Spec x) :=
  relates_binds_of w1Spec (a := ([], 261888, 0)) (a' := ([zeroPoly], 261888, 0))
    (by simp [W1Pre])
    (by
      intro p hp i
      simp only [List.mem_singleton] at hp
      subst hp
      simp [zeroPoly, w1Bits])
    (by decide +kernel)

/-- Input: the vector, gamma2 and the length of the output buffer. -/
def c_ossl_ml_dsa_w1_encode : Cleanroom.Contract :=
  Cleanroom.Contract.relates 2 "ossl_ml_dsa_w1_encode" W1Pre
    (fun (x : Vec × UInt32 × Nat) (r : Option (List UInt8)) => r = w1Spec x)
    w1_binds

end MLDSA
