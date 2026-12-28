import Cleanroom

namespace MLDSA

/-- An oddity of the outline: the key it concerns and its statement. -/
structure Oddity where
  key : String
  text : String

def odd_set_prekey : Oddity := ⟨"ossl_ml_dsa_set_prekey",
  "ml_dsa_key.c:69-70: on an allocation failure the two secure frees are called with the caller-supplied sk_len and seed_len as sizes, including when the matching pointer was not provided or the length is unrelated to what was allocated."⟩
def odd_pairwise_check : Oddity := ⟨"ossl_ml_dsa_key_pairwise_check",
  "ml_dsa_key.c:432: the private-encoding pointer is compared with the integer 0 where the public-encoding pointer is compared with NULL."⟩
def odd_key_equal : Oddity := ⟨"ossl_ml_dsa_key_equal",
  "ml_dsa_key.c:284-300: the public encodings are compared with the ordinary memcmp while the private encodings are compared with the constant-time comparison; with only the public bit selected and no public encoding on either key the result is 0 rather than 1."⟩
def odd_key_has : Oddity := ⟨"ossl_ml_dsa_key_has",
  "ml_dsa_key.c:308-319: a selection with no key pair bits returns 0, even though ossl_ml_dsa_key_equal returns 1 for such a selection."⟩
def odd_sk_decode : Oddity := ⟨"ossl_ml_dsa_sk_decode",
  "ml_dsa_encoders.c:798-799: when reading rho, K or tr from the packet fails, the function returns 0 directly without wiping or releasing the secure storage already allocated for s1, s2 and t0; the local input_tr copy is not wiped on any path."⟩
def odd_pk_decode : Oddity := ⟨"ossl_ml_dsa_pk_decode",
  "ml_dsa_encoders.c:680-692: when decoding or hashing fails after the t1 allocation, t1 stays allocated and rho and t1 hold partly decoded data while the public encoding stays null."⟩
def odd_hint_bits_encode : Oddity := ⟨"hint_bits_encode",
  "ml_dsa_encoders.c:858: the index bytes are written without checking the running count against omega, so more than omega non-zero coefficients write beyond the omega plus k bytes reserved."⟩
def odd_encode_signed_2 : Oddity := ⟨"poly_encode_signed_2",
  "ml_dsa_encoders.c:273-283: the comment block states both 128 and 64 bytes as the amount written, while the reservation is 96 bytes."⟩
def odd_encode_6_bits : Oddity := ⟨"poly_encode_6_bits",
  "ml_dsa_encoders.c:86-95: the comment says 96 bytes are written while the reservation is 192 bytes."⟩
def odd_sign_internal : Oddity := ⟨"ml_dsa_sign_internal",
  "ml_dsa_sign.c:262-265: a comment states that kappa cannot exceed 2^16, yet the loop has no bound on its iteration count and the mask seed uses only the low 16 bits of kappa plus the index. The results of the mask-expansion call (line 271) and of the w1 encoding call (line 280) are not examined."⟩
def odd_expand_mask_scalar : Oddity := ⟨"vector_expand_mask_scalar",
  "ml_dsa_sample.c:420: the return value of poly_expand_mask is discarded, so a hash failure leaves the polynomial unwritten and the function reports nothing."⟩
def odd_expand_S_scalar : Oddity := ⟨"vector_expand_S_scalar",
  "ml_dsa_sample.c:287,293: only the low byte of the two-byte counter is incremented; the high byte stays zero."⟩
def odd_expand_A_scalar : Oddity := ⟨"matrix_expand_A_scalar",
  "ml_dsa_sample.c:233-234: row and column indices are cast to one byte each."⟩
def odd_rej_ntt_poly : Oddity := ⟨"rej_ntt_poly",
  "ml_dsa_sample.c:137: the candidate value is written into the next coefficient slot before the acceptance test, so a rejected candidate sits in the slot until a later candidate overwrites it."⟩
def odd_use_hint : Oddity := ⟨"ossl_ml_dsa_key_compress_use_hint",
  "ml_dsa_key_compress.c:162-175: the gamma2 test uses the literal (q-1)/32 expression while sibling functions use a named constant; any gamma2 other than that value takes the 44-level branch."⟩
def odd_decompose : Oddity := ⟨"ossl_ml_dsa_key_compress_decompose",
  "ml_dsa_local.h:105-108: the prototype is declared twice with identical text."⟩
def odd_scale_power2_round : Oddity := ⟨"poly_scale_power2_round",
  "ml_dsa_poly.h:139: the input parameter is non-const although it is not modified; the shifted result is not reduced modulo q."⟩
def odd_count_ones : Oddity := ⟨"vector_count_ones",
  "ml_dsa_vector.h:304-312: the function sums coefficient values rather than counting non-zero coefficients."⟩
def odd_mu_finalize : Oddity := ⟨"ossl_ml_dsa_mu_finalize",
  "ml_dsa_sign.c:141: the length check goes through the assertion helper, which in builds with assertions disabled is never a failing test, so any length is accepted there."⟩
def odd_sign : Oddity := ⟨"ossl_ml_dsa_sign",
  "ml_dsa_sign.c:516-520: sig_len is written before the output-buffer and size checks, and when the buffer is null the function returns 0 when sig_len is also null."⟩
def odd_vector_alloc : Oddity := ⟨"vector_alloc",
  "ml_dsa_vector.h:66-79: in the s390x build the byte count is computed without an overflow check, while the generic build at line 121 uses the checked array allocator."⟩
def odd_public_from_private : Oddity := ⟨"public_from_private",
  "ml_dsa_key.c:394: the wipe covers k plus l polynomials (t and the s1 transform) and leaves the matrix polynomials unwiped."⟩
def odd_key_public_from_private : Oddity := ⟨"ossl_ml_dsa_key_public_from_private",
  "ml_dsa_key.c:399-421: the call returns 0 when the key's t1 vector already has storage."⟩

def allOddities : List Oddity := [
  odd_set_prekey, odd_pairwise_check, odd_key_equal, odd_key_has, odd_sk_decode,
  odd_pk_decode, odd_hint_bits_encode, odd_encode_signed_2, odd_encode_6_bits,
  odd_sign_internal, odd_expand_mask_scalar, odd_expand_S_scalar, odd_expand_A_scalar,
  odd_rej_ntt_poly, odd_use_hint, odd_decompose, odd_scale_power2_round, odd_count_ones,
  odd_mu_finalize, odd_sign, odd_vector_alloc, odd_public_from_private,
  odd_key_public_from_private]

theorem oddities_count : allOddities.length = 23 := rfl

end MLDSA
