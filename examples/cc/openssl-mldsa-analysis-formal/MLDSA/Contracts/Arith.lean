import Cleanroom
import MLDSA.Contracts.Defs

namespace MLDSA

theorem prod_ne_snd {a b : Poly × Poly} (h : a.2 0 ≠ b.2 0) : a ≠ b :=
  fun e => h (congrArg (fun p => p.2 0) e)

theorem zero_ne_one_poly : zeroPoly ≠ onePoly := fun_ne 0 (by decide)

def c_reduce_once : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "reduce_once" reduceOnce ⟨0, 8380418, by decide⟩

def c_mod_sub : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "mod_sub" (fun x : UInt32 × UInt32 => modSub x.1 x.2)
    ⟨(0, 0), (1, 0), by decide⟩

def c_abs_signed : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "abs_signed" absSigned ⟨0, 4294967295, by decide⟩

def c_abs_mod_prime : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "abs_mod_prime" absModPrime ⟨0, 1, by decide⟩

def c_maximum : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "maximum" (fun x : UInt32 × UInt32 => maximum x.1 x.2)
    ⟨(0, 0), (5, 0), by decide⟩

def c_poly_zero : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "poly_zero"

def c_poly_add : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_add" polyAdd
    ⟨(zeroPoly, zeroPoly), (onePoly, onePoly), fun_ne 0 (by decide)⟩

def c_poly_sub : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_sub" polySub
    ⟨(zeroPoly, zeroPoly), (onePoly, zeroPoly), fun_ne 0 (by decide)⟩

theorem polyEqual_varies : polyEqual (zeroPoly, zeroPoly) ≠ polyEqual (zeroPoly, onePoly) := by
  have h : ¬ (∀ i : Fin 256, zeroPoly i = onePoly i) := fun h => zero_ne_one_poly (funext h)
  have h1 : polyEqual (zeroPoly, zeroPoly) = 1 := by
    unfold polyEqual
    rw [decide_eq_true (fun _ => rfl)]
    rfl
  have h2 : polyEqual (zeroPoly, onePoly) = 0 := by
    unfold polyEqual
    rw [decide_eq_false h]
    rfl
  rw [h1, h2]
  decide

def c_poly_equal : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_equal" polyEqual
    ⟨(zeroPoly, zeroPoly), (zeroPoly, onePoly), polyEqual_varies⟩

def c_poly_ntt : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "poly_ntt"
def c_poly_sample_in_ball_ntt : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "poly_sample_in_ball_ntt"
def c_poly_expand_mask : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "poly_expand_mask"

def c_poly_power2_round : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_power2_round" polyPower2
    ⟨zeroPoly, onePoly, prod_ne_snd (by decide)⟩

def c_poly_scale_power2_round : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_scale_power2_round" polyScale
    ⟨zeroPoly, onePoly, fun_ne 0 (by decide)⟩

def c_poly_high_bits : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_high_bits" polyHigh
    ⟨(zeroPoly, 261888), (fun _ => 4190208, 261888), fun_ne 0 (by decide)⟩

def c_poly_low_bits : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_low_bits" polyLow
    ⟨(zeroPoly, 261888), (onePoly, 261888), fun_ne 0 (by decide)⟩

def c_poly_make_hint : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_make_hint" polyMakeHint
    ⟨(zeroPoly, zeroPoly, zeroPoly, 261888),
     ((fun _ => 4190208), zeroPoly, zeroPoly, 261888), fun_ne 0 (by decide)⟩

def c_poly_use_hint : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_use_hint" polyUseHint
    ⟨(zeroPoly, zeroPoly, 261888), (onePoly, zeroPoly, 261888), fun_ne 0 (by decide)⟩

def c_poly_max : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_max" polyMax
    ⟨(zeroPoly, 0), (zeroPoly, 5), by decide +kernel⟩

def c_poly_max_signed : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_max_signed" polyMaxSigned
    ⟨(zeroPoly, 0), (zeroPoly, 5), by decide +kernel⟩

def c_vector_init : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "vector_init"
def c_vector_alloc : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "vector_alloc"
def c_vector_secure_alloc : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "vector_secure_alloc"
def c_vector_free : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "vector_free"
def c_vector_secure_free : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "vector_secure_free"

def c_vector_zero : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_zero" vecZero ⟨[], [zeroPoly], by simp [vecZero]⟩

def c_vector_copy : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_copy" (fun x : Vec × Vec => x.2)
    ⟨([], []), ([], [zeroPoly]), by simp⟩

theorem vecEqual_varies :
    vecEqual (([] : Vec), ([] : Vec)) ≠ vecEqual (([] : Vec), [zeroPoly]) := by
  have h1 : vecEqual (([] : Vec), ([] : Vec)) = 1 := by
    unfold vecEqual
    rw [decide_eq_true rfl]
    rfl
  have h2 : vecEqual (([] : Vec), [zeroPoly]) = 0 := by
    unfold vecEqual
    rw [decide_eq_false (by intro h; cases h)]
    rfl
  rw [h1, h2]
  decide

def c_vector_equal : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_equal" vecEqual
    ⟨([], []), ([], [zeroPoly]), vecEqual_varies⟩

def c_vector_add : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_add" vecAdd
    ⟨([], []), ([zeroPoly], [zeroPoly]), by simp [vecAdd]⟩

def c_vector_sub : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_sub" vecSub
    ⟨([], []), ([zeroPoly], [zeroPoly]), by simp [vecSub]⟩

def c_vector_ntt : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "vector_ntt"
def c_vector_ntt_inverse : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "vector_ntt_inverse"

def c_vector_mult_scalar : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_mult_scalar" vecMultScalar
    ⟨([], zeroPoly), ([zeroPoly], zeroPoly), by simp [vecMultScalar]⟩

def c_vector_scale_power2_round_ntt : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "vector_scale_power2_round_ntt"

def c_vector_power2_round : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_power2_round" vecPower2
    ⟨[], [zeroPoly], fun h => by simpa [vecPower2] using congrArg Prod.fst h⟩

def c_vector_high_bits : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_high_bits" vecHigh
    ⟨([], 261888, 0), ([], 261888, 1), by simp [vecHigh]⟩

def c_vector_low_bits : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_low_bits" vecLow
    ⟨([], 261888, 0), ([], 261888, 1), by simp [vecLow]⟩

def c_vector_max : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_max" vecMax
    ⟨[], [fun _ => 4190208], by decide +kernel⟩

def c_vector_max_signed : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_max_signed" vecMaxSigned
    ⟨[], [onePoly], by decide +kernel⟩

def c_vector_count_ones : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_count_ones" vecCountOnes
    ⟨[], [onePoly], by decide +kernel⟩

def c_vector_make_hint : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_make_hint" vecMakeHint
    ⟨([], [], [], 261888, 0), ([], [], [], 261888, 1), by simp [vecMakeHint]⟩

def c_vector_use_hint : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "vector_use_hint" vecUseHint
    ⟨([], [], 261888, 0), ([], [], 261888, 1), by simp [vecUseHint]⟩

def c_matrix_init : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "matrix_init"

def c_matrix_mult_vector : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "matrix_mult_vector" matMulVec
    ⟨(0, 0, [], []), (1, 0, [], []), by simp [matMulVec]⟩

def c_ossl_ml_dsa_matrix_mult_vector : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "ossl_ml_dsa_matrix_mult_vector" matMulVec
    ⟨(0, 0, [], []), (1, 0, [], []), by simp [matMulVec]⟩

def c_shake_xof : Cleanroom.Contract := Cleanroom.Contract.opaque 4 "shake_xof"
def c_shake_xof_2 : Cleanroom.Contract := Cleanroom.Contract.opaque 4 "shake_xof_2"
def c_shake_xof_3 : Cleanroom.Contract := Cleanroom.Contract.opaque 4 "shake_xof_3"

end MLDSA
