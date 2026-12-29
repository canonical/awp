import Cleanroom
import MLDSA.Contracts.Arith
import MLDSA.Contracts.Core
import MLDSA.Contracts.Encode

namespace MLDSA

/-- One contract per key of the outline, in the order of the outline. -/
def allContracts : List Cleanroom.Contract := [
  c_reduce_once, c_mod_sub, c_abs_signed, c_abs_mod_prime, c_maximum,
  c_poly_zero, c_poly_add, c_poly_sub, c_poly_equal, c_poly_ntt,
  c_poly_sample_in_ball_ntt, c_poly_expand_mask, c_poly_power2_round,
  c_poly_scale_power2_round, c_poly_high_bits, c_poly_low_bits, c_poly_make_hint,
  c_poly_use_hint, c_poly_max, c_poly_max_signed,
  c_vector_init, c_vector_alloc, c_vector_secure_alloc, c_vector_free,
  c_vector_secure_free, c_vector_zero, c_vector_copy, c_vector_equal, c_vector_add,
  c_vector_sub, c_vector_ntt, c_vector_ntt_inverse, c_vector_mult_scalar,
  c_vector_scale_power2_round_ntt, c_vector_power2_round, c_vector_high_bits,
  c_vector_low_bits, c_vector_max, c_vector_max_signed, c_vector_count_ones,
  c_vector_make_hint, c_vector_use_hint,
  c_matrix_init, c_matrix_mult_vector, c_ossl_ml_dsa_matrix_mult_vector,
  c_shake_xof, c_shake_xof_2, c_shake_xof_3,
  c_ossl_ml_dsa_key_compress_power2_round, c_ossl_ml_dsa_key_compress_high_bits,
  c_ossl_ml_dsa_key_compress_decompose, c_ossl_ml_dsa_key_compress_low_bits,
  c_ossl_ml_dsa_key_compress_make_hint, c_ossl_ml_dsa_key_compress_use_hint,
  c_ossl_ml_dsa_params_get, c_reduce_montgomery, c_poly_ntt_mult_scalar,
  c_ossl_ml_dsa_poly_ntt_scalar, c_poly_ntt_inverse_scalar,
  c_poly_ntt_mult_avx2_wrapper, c_poly_ntt_avx2_wrapper, c_poly_ntt_inverse_avx2_wrapper,
  c_poly_ntt_armv8_wrapper, c_poly_ntt_inverse_armv8_wrapper,
  c_poly_ntt_mult_ppc64le_wrapper, c_poly_ntt_ppc64le_wrapper,
  c_poly_ntt_inverse_ppc64le_wrapper, c_ml_dsa_ntt_init,
  c_ossl_ml_dsa_poly_ntt_mult, c_ossl_ml_dsa_poly_ntt, c_ossl_ml_dsa_poly_ntt_inverse,
  c_reduce_once_signed, c_reduce_twice_signed, c_montgomery_multiplication_vectorized,
  c_reduce_fully, c_ossl_poly_ntt_mult_scalar_vec128, c_ossl_ml_dsa_poly_ntt_vec128,
  c_ossl_ml_dsa_poly_ntt_inverse_vec128,
  c_coeff_from_three_bytes, c_coeff_from_nibble_4, c_coeff_from_nibble_2,
  c_rej_ntt_poly, c_rej_bounded_poly, c_matrix_expand_A_scalar, c_vector_expand_S_scalar,
  c_ossl_ml_dsa_poly_expand_mask, c_ossl_ml_dsa_poly_sample_in_ball,
  c_vector_expand_mask_scalar, c_ossl_ml_dsa_sample_ops,
  c_ossl_ml_dsa_key_params, c_ossl_ml_dsa_key_get_seed, c_ossl_ml_dsa_key_get_prov_flags,
  c_ossl_ml_dsa_set_prekey, c_ossl_ml_dsa_key_fetch_digests, c_ossl_ml_dsa_key_new,
  c_ossl_ml_dsa_key_pub_alloc, c_ossl_ml_dsa_key_priv_alloc, c_ossl_ml_dsa_key_free,
  c_ossl_ml_dsa_key_reset, c_ossl_ml_dsa_key_dup, c_ossl_ml_dsa_key_equal,
  c_ossl_ml_dsa_key_has, c_public_from_private, c_ossl_ml_dsa_key_public_from_private,
  c_ossl_ml_dsa_key_pairwise_check, c_keygen_internal, c_ossl_ml_dsa_generate_key,
  c_ossl_ml_dsa_key_matches, c_ossl_ml_dsa_key_get_pub, c_ossl_ml_dsa_key_get_pub_len,
  c_ossl_ml_dsa_key_get_collision_strength_bits, c_ossl_ml_dsa_key_get_security_category,
  c_ossl_ml_dsa_key_get_priv, c_ossl_ml_dsa_key_get_priv_len, c_ossl_ml_dsa_key_get_sig_len,
  c_ossl_ml_dsa_key_get0_libctx, c_ossl_ml_dsa_key_get_name,
  c_signature_init, c_ossl_ml_dsa_mu_init_int, c_ossl_ml_dsa_mu_init,
  c_ossl_ml_dsa_mu_update, c_ossl_ml_dsa_mu_finalize, c_ml_dsa_sign_internal,
  c_ml_dsa_verify_internal, c_ossl_ml_dsa_sign, c_ossl_ml_dsa_verify,
  c_poly_encode_4_bits, c_poly_encode_6_bits, c_poly_encode_10_bits,
  c_poly_decode_10_bits, c_poly_encode_signed_4, c_poly_decode_signed_4,
  c_poly_encode_signed_2, c_poly_decode_signed_2,
  c_poly_encode_signed_two_to_power_12, c_poly_decode_signed_two_to_power_12,
  c_poly_encode_signed_two_to_power_19, c_poly_decode_signed_two_to_power_19,
  c_poly_encode_signed_two_to_power_17, c_poly_decode_signed_two_to_power_17,
  c_ossl_ml_dsa_pk_encode, c_ossl_ml_dsa_pk_decode, c_ossl_ml_dsa_sk_encode,
  c_ossl_ml_dsa_sk_decode, c_hint_bits_encode, c_hint_bits_decode,
  c_ossl_ml_dsa_sig_encode, c_ossl_ml_dsa_sig_decode,
  c_ossl_ml_dsa_poly_decode_expand_mask, c_ossl_ml_dsa_w1_encode]

set_option maxRecDepth 100000 in
theorem total_count : allContracts.length = 150 := rfl

end MLDSA
