import Cleanroom
import MLDSA.Contracts.Defs
import MLDSA.Contracts.Arith

namespace MLDSA

/-! Key compression, transforms, sampling (C2/C3). -/

def c_ossl_ml_dsa_key_compress_power2_round : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "ossl_ml_dsa_key_compress_power2_round" power2Round
    ⟨0, 1, by decide⟩

def c_ossl_ml_dsa_key_compress_high_bits : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "ossl_ml_dsa_key_compress_high_bits"
    (fun x : UInt32 × UInt32 => highBits x.1 x.2)
    ⟨(0, 261888), (4190208, 261888), by decide⟩

def c_ossl_ml_dsa_key_compress_decompose : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "ossl_ml_dsa_key_compress_decompose"
    (fun x : UInt32 × UInt32 => decompose x.1 x.2)
    ⟨(0, 261888), (4190208, 261888), by decide⟩

def c_ossl_ml_dsa_key_compress_low_bits : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "ossl_ml_dsa_key_compress_low_bits"
    (fun x : UInt32 × UInt32 => lowBits x.1 x.2)
    ⟨(0, 261888), (1, 261888), by decide⟩

/-- Input order of the entry: `ct0, cs2, gamma2, w`. -/
def c_ossl_ml_dsa_key_compress_make_hint : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "ossl_ml_dsa_key_compress_make_hint"
    (fun x : UInt32 × UInt32 × UInt32 × UInt32 => makeHint x.1 x.2.1 x.2.2.1 x.2.2.2)
    ⟨(0, 0, 261888, 0), (4190208, 0, 261888, 0), by decide⟩

def c_ossl_ml_dsa_key_compress_use_hint : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "ossl_ml_dsa_key_compress_use_hint"
    (fun x : UInt32 × UInt32 × UInt32 => useHint x.1 x.2.1 x.2.2)
    ⟨(0, 0, 261888), (1, 0, 261888), by decide⟩

def c_ossl_ml_dsa_params_get : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 3 "ossl_ml_dsa_params_get"

def c_reduce_montgomery : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "reduce_montgomery" reduceMontgomery
    ⟨0, 4294967296, by decide⟩

def c_poly_ntt_mult_scalar : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "poly_ntt_mult_scalar" polyMult
    ⟨(zeroPoly, zeroPoly), (onePoly, onePoly), fun_ne 0 (by decide)⟩

def c_ossl_ml_dsa_poly_ntt_scalar : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_poly_ntt_scalar"
def c_poly_ntt_inverse_scalar : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "poly_ntt_inverse_scalar"
def c_poly_ntt_mult_avx2_wrapper : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "poly_ntt_mult_avx2_wrapper"
def c_poly_ntt_avx2_wrapper : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "poly_ntt_avx2_wrapper"
def c_poly_ntt_inverse_avx2_wrapper : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "poly_ntt_inverse_avx2_wrapper"
def c_poly_ntt_armv8_wrapper : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "poly_ntt_armv8_wrapper"
def c_poly_ntt_inverse_armv8_wrapper : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "poly_ntt_inverse_armv8_wrapper"
def c_poly_ntt_mult_ppc64le_wrapper : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "poly_ntt_mult_ppc64le_wrapper"
def c_poly_ntt_ppc64le_wrapper : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "poly_ntt_ppc64le_wrapper"
def c_poly_ntt_inverse_ppc64le_wrapper : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "poly_ntt_inverse_ppc64le_wrapper"
def c_ml_dsa_ntt_init : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "ml_dsa_ntt_init"

def c_ossl_ml_dsa_poly_ntt_mult : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "ossl_ml_dsa_poly_ntt_mult" polyMult
    ⟨(zeroPoly, zeroPoly), (onePoly, onePoly), fun_ne 0 (by decide)⟩

def c_ossl_ml_dsa_poly_ntt : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_poly_ntt"
def c_ossl_ml_dsa_poly_ntt_inverse : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_poly_ntt_inverse"

def c_reduce_once_signed : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "reduce_once_signed" reduceOnceSigned
    ⟨fun _ => 0, fun _ => -1, fun_ne 0 (by decide)⟩

def c_reduce_twice_signed : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "reduce_twice_signed" reduceTwiceSigned
    ⟨fun _ => 0, fun _ => -1, fun_ne 0 (by decide)⟩

def c_montgomery_multiplication_vectorized : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "montgomery_multiplication_vectorized"
def c_reduce_fully : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "reduce_fully"

def c_ossl_poly_ntt_mult_scalar_vec128 : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "ossl_poly_ntt_mult_scalar_vec128" polyMult
    ⟨(zeroPoly, zeroPoly), (onePoly, onePoly), fun_ne 0 (by decide)⟩

def c_ossl_ml_dsa_poly_ntt_vec128 : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_poly_ntt_vec128"
def c_ossl_ml_dsa_poly_ntt_inverse_vec128 : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_poly_ntt_inverse_vec128"

def c_coeff_from_three_bytes : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "coeff_from_three_bytes" coeffThreeBytes
    ⟨(0, 0, 0), (1, 0, 0), by decide⟩

def c_coeff_from_nibble_4 : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "coeff_from_nibble_4" coeffNibble4 ⟨0, 9, by decide⟩

def c_coeff_from_nibble_2 : Cleanroom.Contract :=
  Cleanroom.Contract.functional 2 "coeff_from_nibble_2" coeffNibble2 ⟨0, 15, by decide⟩

def c_rej_ntt_poly : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "rej_ntt_poly"
def c_rej_bounded_poly : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "rej_bounded_poly"
def c_matrix_expand_A_scalar : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "matrix_expand_A_scalar"
def c_vector_expand_S_scalar : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "vector_expand_S_scalar"
def c_ossl_ml_dsa_poly_expand_mask : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_poly_expand_mask"
def c_ossl_ml_dsa_poly_sample_in_ball : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_poly_sample_in_ball"
def c_vector_expand_mask_scalar : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "vector_expand_mask_scalar"
def c_ossl_ml_dsa_sample_ops : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_sample_ops"

/-! Keys (C1). -/

def c_ossl_ml_dsa_key_params : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "ossl_ml_dsa_key_params"
def c_ossl_ml_dsa_key_get_seed : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "ossl_ml_dsa_key_get_seed"
def c_ossl_ml_dsa_key_get_prov_flags : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "ossl_ml_dsa_key_get_prov_flags"
def c_ossl_ml_dsa_key_fetch_digests : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "ossl_ml_dsa_key_fetch_digests"
def c_ossl_ml_dsa_key_new : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "ossl_ml_dsa_key_new"
def c_ossl_ml_dsa_key_dup : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "ossl_ml_dsa_key_dup"

def keyOf (v : Variant) (c : KeyContent) : KeyState := ⟨v, c, none⟩

/-- The key is one the load decision of the system layer accepts a request
on: no request is refused as `alreadySet`. -/
def LoadNotRefused (k : KeyState) : Prop :=
  ∀ q : LoadReq, loadDecision k.variant k.content q ≠ .err .alreadySet

/-- The content is what the load decision of the system layer makes of a
private key without a supplied public key: the pair, public part generated. -/
def GeneratedPair (v : Variant) (c : KeyContent) : Prop :=
  ∃ sk : PrivKey, privateDecision v sk none = .ok c

/-- The key holds a private key and the public key derived from it
(`derivePub`), written directly. -/
def HoldsDerivedPair (v : Variant) (c : KeyContent) : Prop :=
  ∃ sk : PrivKey, c = .pair (derivePub v sk) sk

theorem generatedPair_of_derived {v : Variant} {c : KeyContent} (h : HoldsDerivedPair v c) :
    GeneratedPair v c := by
  obtain ⟨sk, hsk⟩ := h
  exact ⟨sk, by simp [privateDecision, hsk]⟩

/-- After a failure the key content is kept or reset to empty. -/
def ResetOrKept (c c' : KeyContent) : Prop := c' = c ∨ c' = .empty

/-- P2 on the content afterwards: a key that holds a component has, afterwards,
the content the system's `nextKey` gives it for any load request, which is its
own content. -/
def ContentAsSystem (x : KeyState) (c' : KeyContent) : Prop :=
  x.content ≠ .empty → ∀ r : LoadReq, (nextKey x r).content = c'

theorem not_contentAsSystem_empty (v : Variant) :
    ¬ ContentAsSystem (keyOf v (.pubOnly 0)) .empty := by
  intro h
  have := h (by simp [keyOf]) (.loadPublic 0)
  simp [nextKey, loadDecision, keyOf] at this

theorem loadNotRefused_of_empty{k : KeyState} (h : k.content = .empty) : LoadNotRefused k := by
  intro q
  unfold loadDecision
  rw [h]
  cases q with
  | loadPublic pk => simp
  | loadPrivate sk s => cases s <;> simp [privateDecision] <;> split <;> simp
  | loadSeed sd => simp [privateDecision]

theorem not_loadNotRefused_of_set {k : KeyState} (h : k.content ≠ .empty) : ¬ LoadNotRefused k := by
  intro hl
  have := hl (.loadPublic 0)
  revert this
  cases hc : k.content with
  | empty => exact absurd hc h
  | pubOnly _ => simp [loadDecision]
  | pair _ _ => simp [loadDecision]

/-- P2 on a load or decode: a success means the load decision accepted the key. -/
def SuccessLoadNotRefused (k : KeyState) (r : Int) : Prop := r = 1 → LoadNotRefused k

/-- P1 on a pairwise check: a pass means the pair is the one the load decision
accepts with the held public part supplied. -/
def PassIsLoadable (k : KeyState) (r : Int) : Prop :=
  r = 1 → ∀ pk sk, k.content = .pair pk sk →
    privateDecision k.variant sk (some pk) = .ok k.content

/-- Input: the key, the flag sets to add and clear, an optional seed, an
optional secret key. Refuses (0) when the key already holds a component. -/
def c_ossl_ml_dsa_set_prekey : Cleanroom.Contract :=
  Cleanroom.Contract.relates 1 "ossl_ml_dsa_set_prekey"
    (fun _ : KeyState × Nat × Nat × Option Seed × Option PrivKey => True)
    (fun x r => refusesIf AnySet x.1 r)
    (refuses_binds (fun x : KeyState × Nat × Nat × Option Seed × Option PrivKey => x.1)
      (a := (keyOf .mldsa44 .empty, 0, 0, none, none))
      (a' := (keyOf .mldsa44 (.pubOnly 0), 0, 0, none, none))
      (by simp [keyOf, AnySet]) (by simp [keyOf, AnySet]))

/-- Input: the key and the input bytes (its length is the list length). -/
def c_ossl_ml_dsa_pk_decode : Cleanroom.Contract :=
  Cleanroom.Contract.relates 1 "ossl_ml_dsa_pk_decode"
    (fun _ : KeyState × List UInt8 => True)
    (fun x r => refusesIf AnySet x.1 r)
    (refuses_binds (fun x : KeyState × List UInt8 => x.1)
      (a := (keyOf .mldsa44 .empty, []))
      (a' := (keyOf .mldsa44 (.pubOnly 0), []))
      (by simp [keyOf, AnySet]) (by simp [keyOf, AnySet]))

/-- Input: the key and the input bytes. Output: the key afterwards and the
result. A key that holds a public encoding and no private part (`pubOnly`) is
refused (0); on 1 the key holds the private key and the public part generated
from it. A key that holds a public encoding (`HasPub`: `pubOnly` or `pair`) is
refused (0), as the entry says. The wipe of the seed and the partial state after
a failure are not expressed. -/
def c_ossl_ml_dsa_sk_decode : Cleanroom.Contract :=
  Cleanroom.Contract.relates 1 "ossl_ml_dsa_sk_decode"
    (fun _ : KeyState × List UInt8 => True)
    (fun (x : KeyState × List UInt8) (y : KeyState × Int) =>
      (HasPub x.1.content → y.2 = 0) ∧
      (y.2 = 1 → HoldsDerivedPair x.1.variant y.1.content))
    ⟨(keyOf .mldsa44 .empty, []), (keyOf .mldsa44 (.pair (derivePub .mldsa44 0) 0), 1),
     (keyOf .mldsa44 (.pubOnly 0), []), (keyOf .mldsa44 (.pubOnly 0), 0),
     trivial,
     ⟨fun h => absurd h (by simp [keyOf, HasPub, pubOf]), fun _ => ⟨0, rfl⟩⟩,
     trivial,
     ⟨fun _ => rfl, fun h => absurd h (by decide)⟩,
     fun h => absurd (h.1 (by simp [keyOf, HasPub, pubOf])) (by decide)⟩

/-- Input: a key. Returns 0 when t1 already has storage; in `KeyContent` t1
storage is the public part (`HasPub`). -/
def c_ossl_ml_dsa_key_pub_alloc : Cleanroom.Contract :=
  Cleanroom.Contract.relates 1 "ossl_ml_dsa_key_pub_alloc"
    (fun _ : KeyState => True)
    (fun (k : KeyState) (r : Int) => refusesIf HasPub k r)
    (refuses_binds (fun k : KeyState => k) (a := keyOf .mldsa44 .empty)
      (a' := keyOf .mldsa44 (.pubOnly 0)) (by simp [keyOf, HasPub, pubOf])
      (by simp [keyOf, HasPub, pubOf]))

/-- Input: a key. Returns 0 when s1 already has storage; in `KeyContent` s1
storage is the private part (`HasPriv`). A key holding only t1 is a success. -/
def c_ossl_ml_dsa_key_priv_alloc : Cleanroom.Contract :=
  Cleanroom.Contract.relates 1 "ossl_ml_dsa_key_priv_alloc"
    (fun _ : KeyState => True)
    (fun (k : KeyState) (r : Int) => refusesIf HasPriv k r)
    (refuses_binds (fun k : KeyState => k) (a := keyOf .mldsa44 .empty)
      (a' := keyOf .mldsa44 (.pair 0 0)) (by simp [keyOf, HasPriv, privOf])
      (by simp [keyOf, HasPriv, privOf]))

/-- Returns 1 only when the stored public part equals the one recomputed from
the private part. -/
def c_ossl_ml_dsa_key_pairwise_check : Cleanroom.Contract :=
  Cleanroom.Contract.relates 1 "ossl_ml_dsa_key_pairwise_check"
    (fun _ : KeyState => True)
    (fun (k : KeyState) (r : Int) => r = 1 → PairConsistent k.variant k.content)
    ⟨keyOf .mldsa44 (.pair 1 0), 1, keyOf .mldsa44 .empty, 0, trivial,
     fun _ => rfl, trivial,
     fun h => absurd h (by decide), fun h => h rfl⟩

theorem pairwise_check_implies_p1 :
    Cleanroom.Implies c_ossl_ml_dsa_key_pairwise_check PassIsLoadable := by
  refine ⟨?_, keyOf .mldsa44 (.pair 0 5), (1 : Int), trivial, ?_⟩
  · intro k _ r h hr pk sk hc
    have := h hr
    simp only [hc, PairConsistent] at this
    simp [privateDecision, this, hc]
  · intro h
    have := h rfl 0 5 rfl
    simp [privateDecision, derivePub, keyOf] at this

theorem set_prekey_implies_p2 :
    Cleanroom.Implies c_ossl_ml_dsa_set_prekey
      (fun (x : KeyState × Nat × Nat × Option Seed × Option PrivKey) (r : Int) =>
        SuccessLoadNotRefused x.1 r) := by
  refine ⟨?_, (keyOf .mldsa44 (.pubOnly 0), 0, 0, none, none), (1 : Int), trivial, ?_⟩
  · intro x _ r h hr
    by_cases he : x.1.content = .empty
    · exact loadNotRefused_of_empty he
    · exact absurd (h he) (by omega)
  · intro h
    exact not_loadNotRefused_of_set (k := keyOf .mldsa44 (.pubOnly 0)) (by simp [keyOf]) (h rfl)

theorem pk_decode_implies_p2 :
    Cleanroom.Implies c_ossl_ml_dsa_pk_decode
      (fun (x : KeyState × List UInt8) (r : Int) => SuccessLoadNotRefused x.1 r) := by
  refine ⟨?_, (keyOf .mldsa44 (.pubOnly 0), []), (1 : Int), trivial, ?_⟩
  · intro x _ r h hr
    by_cases he : x.1.content = .empty
    · exact loadNotRefused_of_empty he
    · exact absurd (h he) (by omega)
  · intro h
    exact not_loadNotRefused_of_set (k := keyOf .mldsa44 (.pubOnly 0)) (by simp [keyOf]) (h rfl)

theorem not_hasPub_empty{c : KeyContent} (h : ¬ HasPub c) : c = .empty := by
  cases c <;> simp_all [HasPub, pubOf]

/-- A success means the key held no public encoding, so no key content. -/
theorem sk_decode_implies_p2 :
    Cleanroom.Implies c_ossl_ml_dsa_sk_decode
      (fun (x : KeyState × List UInt8) (y : KeyState × Int) => SuccessLoadNotRefused x.1 y.2) := by
  refine ⟨?_, (keyOf .mldsa44 (.pubOnly 0), []), (keyOf .mldsa44 .empty, (1 : Int)), trivial, ?_⟩
  · intro x _ y h hr
    by_cases he : HasPub x.1.content
    · exact absurd (h.1 he) (by omega)
    · exact loadNotRefused_of_empty (not_hasPub_empty he)
  · intro h
    exact not_loadNotRefused_of_set (k := keyOf .mldsa44 (.pubOnly 0)) (by simp [keyOf]) (h rfl)

/-- Input: a key. Output: the key afterwards. The key holds no key material and
keeps its parameter set. -/
def c_ossl_ml_dsa_key_reset : Cleanroom.Contract :=
  Cleanroom.Contract.relates 1 "ossl_ml_dsa_key_reset"
    (fun _ : KeyState => True)
    (fun (x : KeyState) (y : KeyState) => y.content = .empty ∧ y.variant = x.variant)
    ⟨keyOf .mldsa44 .empty, keyOf .mldsa44 .empty,
     keyOf .mldsa65 .empty, keyOf .mldsa65 .empty, trivial, ⟨rfl, rfl⟩, trivial, ⟨rfl, rfl⟩,
     fun h => absurd h.2 (by decide)⟩

theorem key_reset_differs_p2 :
    Cleanroom.Differs c_ossl_ml_dsa_key_reset
      (fun (x : KeyState) (y : KeyState) => ContentAsSystem x y.content) :=
  ⟨keyOf .mldsa44 (.pubOnly 0), keyOf .mldsa44 .empty, trivial, ⟨rfl, rfl⟩,
   not_contentAsSystem_empty .mldsa44⟩

/-- Input: a key. Output: the key afterwards and the result. The entry sets the
key's public encoding on 1; the parameter set is kept. Nothing more is stated. -/
def c_ossl_ml_dsa_pk_encode : Cleanroom.Contract :=
  Cleanroom.Contract.relates 1 "ossl_ml_dsa_pk_encode"
    (fun _ : KeyState => True)
    (fun (x : KeyState) (y : KeyState × Int) =>
      y.1.variant = x.variant ∧ (y.2 = 1 → HasPub y.1.content))
    ⟨keyOf .mldsa44 .empty, (keyOf .mldsa44 (.pubOnly 0), 1), keyOf .mldsa65 .empty,
     (keyOf .mldsa65 .empty, 0), trivial, ⟨rfl, fun _ => by simp [keyOf, HasPub, pubOf]⟩,
     trivial, ⟨rfl, fun h => by simp at h⟩, fun hh => nomatch hh.1⟩

/-- As `pk_encode`, for the private encoding: on 1 the key's private part is set. -/
def c_ossl_ml_dsa_sk_encode : Cleanroom.Contract :=
  Cleanroom.Contract.relates 1 "ossl_ml_dsa_sk_encode"
    (fun _ : KeyState => True)
    (fun (x : KeyState) (y : KeyState × Int) =>
      y.1.variant = x.variant ∧ (y.2 = 1 → HasPriv y.1.content))
    ⟨keyOf .mldsa44 .empty, (keyOf .mldsa44 (.pair 0 0), 1), keyOf .mldsa65 .empty,
     (keyOf .mldsa65 .empty, 0), trivial, ⟨rfl, fun _ => by simp [keyOf, HasPriv, privOf]⟩,
     trivial, ⟨rfl, fun h => by simp at h⟩, fun hh => nomatch hh.1⟩

theorem pk_encode_differs_p2 :
    Cleanroom.Differs c_ossl_ml_dsa_pk_encode
      (fun (x : KeyState) (y : KeyState × Int) => SuccessLoadNotRefused x y.2) := by
  refine ⟨keyOf .mldsa44 (.pubOnly 0), (keyOf .mldsa44 (.pubOnly 0), (1 : Int)), trivial,
    ⟨rfl, fun _ => by simp [keyOf, HasPub, pubOf]⟩, ?_⟩
  intro h
  exact not_loadNotRefused_of_set (k := keyOf .mldsa44 (.pubOnly 0)) (by simp [keyOf]) (h rfl)

theorem sk_encode_differs_p2 :
    Cleanroom.Differs c_ossl_ml_dsa_sk_encode
      (fun (x : KeyState) (y : KeyState × Int) => SuccessLoadNotRefused x y.2) := by
  refine ⟨keyOf .mldsa44 (.pair 0 0), (keyOf .mldsa44 (.pair 0 0), (1 : Int)), trivial,
    ⟨rfl, fun _ => by simp [keyOf, HasPriv, privOf]⟩, ?_⟩
  intro h
  exact not_loadNotRefused_of_set (k := keyOf .mldsa44 (.pair 0 0)) (by simp [keyOf]) (h rfl)

/-- Input: a key. Output: the key's content as the entry leaves it before the
object is freed: the entry runs `key_reset`, so the key holds no key material and
keeps its parameter set. -/
def c_ossl_ml_dsa_key_free : Cleanroom.Contract :=
  Cleanroom.Contract.relates 1 "ossl_ml_dsa_key_free"
    (fun _ : KeyState => True)
    (fun (x : KeyState) (y : KeyState) => y.content = .empty ∧ y.variant = x.variant)
    ⟨keyOf .mldsa44 .empty, keyOf .mldsa44 .empty,
     keyOf .mldsa65 .empty, keyOf .mldsa65 .empty, trivial, ⟨rfl, rfl⟩, trivial, ⟨rfl, rfl⟩,
     fun h => absurd h.2 (by decide)⟩

theorem key_free_differs_p2 :
    Cleanroom.Differs c_ossl_ml_dsa_key_free
      (fun (x : KeyState) (y : KeyState) => ContentAsSystem x y.content) :=
  ⟨keyOf .mldsa44 (.pubOnly 0), keyOf .mldsa44 .empty, trivial, ⟨rfl, rfl⟩,
   not_contentAsSystem_empty .mldsa44⟩

/-- Input: the two keys and the selection mask. -/
def c_ossl_ml_dsa_key_equal : Cleanroom.Contract :=
  Cleanroom.Contract.functional 1 "ossl_ml_dsa_key_equal" keyEqual
    ⟨(keyOf .mldsa44 .empty, keyOf .mldsa44 .empty, ⟨false, false⟩),
     (keyOf .mldsa44 .empty, keyOf .mldsa65 .empty, ⟨false, false⟩), by decide⟩

def c_ossl_ml_dsa_key_has : Cleanroom.Contract :=
  Cleanroom.Contract.functional 1 "ossl_ml_dsa_key_has" keyHas
    ⟨(keyOf .mldsa44 .empty, ⟨false, false⟩), (keyOf .mldsa44 (.pubOnly 0), ⟨true, false⟩),
     by decide⟩

def c_public_from_private : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "public_from_private"

/-- The key afterwards keeps its parameter set, and on 1 holds the private key
with the public part derived from it. -/
def KeygenPost (v : Variant) (y : KeyState × Int) : Prop :=
  y.1.variant = v ∧ (y.2 = 1 → HoldsDerivedPair v y.1.content)

/-- The key-generating post: a key that already holds a part `p` is refused (0),
the parameter set is kept, and on 1 the key holds the derived pair. -/
def KeygenRefuse (p : KeyContent → Prop) (k : KeyState) (y : KeyState × Int) : Prop :=
  (p k.content → y.2 = 0) ∧ KeygenPost k.variant y

theorem keygen_binds {α : Type} (p : KeyContent → Prop) (key : α → KeyState) {a a' : α}
    (hp : ¬ p (key a).content) (h : (key a).variant ≠ (key a').variant) :
    Cleanroom.RelatesBinds (fun _ : α => True)
      (fun (x : α) (y : KeyState × Int) => KeygenRefuse p (key x) y) :=
  ⟨a, (keyOf (key a).variant (.pair (derivePub (key a).variant 0) 0), 1), a', (key a', 0),
   trivial, ⟨fun h => absurd h hp, rfl, fun _ => ⟨0, rfl⟩⟩, trivial,
   ⟨fun _ => rfl, rfl, fun h => by simp at h⟩,
   fun hh => h hh.2.1⟩

theorem keygen_binds0{α : Type} (key : α → KeyState) {a a' : α}
    (h : (key a).variant ≠ (key a').variant) :
    Cleanroom.RelatesBinds (fun _ : α => True)
      (fun (x : α) (y : KeyState × Int) => KeygenPost (key x).variant y) :=
  ⟨a, (keyOf (key a).variant (.pair (derivePub (key a).variant 0) 0), 1), a', (key a', 0),
   trivial, ⟨rfl, fun _ => ⟨0, rfl⟩⟩, trivial, ⟨rfl, fun h => by simp at h⟩,
   fun hh => h hh.1⟩

theorem not_anySet_empty {c : KeyContent} (h : ¬ AnySet c) : c = .empty := by
  simpa [AnySet] using h

theorem keygen_not_generated (v : Variant) : ¬ GeneratedPair v .empty := by
  rintro ⟨sk, hsk⟩
  simp [privateDecision] at hsk

/-- Input: a key holding the private vectors. Output: the key afterwards and
the result. A key whose t1 already has storage (`HasPub`) is refused (0). On 1
the key holds the derived pair, and the parameter set is kept. -/
def c_ossl_ml_dsa_key_public_from_private : Cleanroom.Contract :=
  Cleanroom.Contract.relates 1 "ossl_ml_dsa_key_public_from_private"
    (fun _ : KeyState => True)
    (fun (x : KeyState) (y : KeyState × Int) => KeygenRefuse HasPub x y)
    (keygen_binds HasPub (fun k : KeyState => k) (a := keyOf .mldsa44 .empty)
      (a' := keyOf .mldsa65 .empty) (by simp [keyOf, HasPub, pubOf]) (by decide))

theorem public_from_private_implies_p2 :
    Cleanroom.Implies c_ossl_ml_dsa_key_public_from_private
      (fun (x : KeyState) (y : KeyState × Int) => SuccessLoadNotRefused x y.2) := by
  refine ⟨?_, keyOf .mldsa44 (.pubOnly 0), (keyOf .mldsa44 .empty, (1 : Int)), trivial, ?_⟩
  · intro x _ y h hr
    by_cases he : HasPub x.content
    · exact absurd (h.1 he) (by omega)
    · exact loadNotRefused_of_empty (not_hasPub_empty he)
  · intro h
    exact not_loadNotRefused_of_set (k := keyOf .mldsa44 (.pubOnly 0)) (by simp [keyOf]) (h rfl)

/-- Input: a key with a parameter set and a seed. Returns 0 when the vectors
are already allocated, that is when the key holds a component. -/
def c_keygen_internal : Cleanroom.Contract :=
  Cleanroom.Contract.relates 1 "keygen_internal"
    (fun _ : KeyState => True)
    (fun (x : KeyState) (y : KeyState × Int) => KeygenRefuse AnySet x y)
    (keygen_binds AnySet (fun k : KeyState => k) (a := keyOf .mldsa44 .empty)
      (a' := keyOf .mldsa65 .empty) (by simp [keyOf, AnySet]) (by decide))

theorem keygen_internal_implies_p2 :
    Cleanroom.Implies c_keygen_internal
      (fun (x : KeyState) (y : KeyState × Int) => SuccessLoadNotRefused x y.2) := by
  refine ⟨?_, keyOf .mldsa44 (.pubOnly 0), (keyOf .mldsa44 .empty, (1 : Int)), trivial, ?_⟩
  · intro x _ y h hr
    by_cases he : AnySet x.content
    · exact absurd (h.1 he) (by omega)
    · exact loadNotRefused_of_empty (not_anySet_empty he)
  · intro h
    exact not_loadNotRefused_of_set (k := keyOf .mldsa44 (.pubOnly 0)) (by simp [keyOf]) (h rfl)

theorem pub_alloc_implies_p2 :
    Cleanroom.Implies c_ossl_ml_dsa_key_pub_alloc
      (fun (k : KeyState) (r : Int) => SuccessLoadNotRefused k r) := by
  refine ⟨?_, keyOf .mldsa44 (.pubOnly 0), (1 : Int), trivial, ?_⟩
  · intro x _ r h hr
    by_cases he : HasPub x.content
    · exact absurd (h he) (by omega)
    · exact loadNotRefused_of_empty (not_hasPub_empty he)
  · intro h
    exact not_loadNotRefused_of_set (k := keyOf .mldsa44 (.pubOnly 0)) (by simp [keyOf]) (h rfl)

theorem priv_alloc_differs_p2 :
    Cleanroom.Differs c_ossl_ml_dsa_key_priv_alloc
      (fun (k : KeyState) (r : Int) => SuccessLoadNotRefused k r) := by
  refine ⟨keyOf .mldsa44 (.pubOnly 0), (1 : Int), trivial, ?_, ?_⟩
  · intro h
    exact absurd h (by simp [keyOf, HasPriv, privOf])
  · intro h
    exact not_loadNotRefused_of_set (k := keyOf .mldsa44 (.pubOnly 0)) (by simp [keyOf]) (h rfl)

/-- Input: a key with a parameter set, an optional seed, an optional private
encoding. The entry runs `keygen_internal`, which returns 0 when the vectors are
already allocated (the key holds a component); on 1 the key holds the derived
pair. The parameter set is kept. -/
def c_ossl_ml_dsa_generate_key : Cleanroom.Contract :=
  Cleanroom.Contract.relates 1 "ossl_ml_dsa_generate_key"
    (fun _ : KeyState × Option Seed × Option PrivKey => True)
    (fun (x : KeyState × Option Seed × Option PrivKey) (y : KeyState × Int) =>
      KeygenRefuse AnySet x.1 y)
    (keygen_binds AnySet (fun x : KeyState × Option Seed × Option PrivKey => x.1)
      (a := (keyOf .mldsa44 .empty, none, none)) (a' := (keyOf .mldsa65 .empty, none, none))
      (by simp [keyOf, AnySet]) (by decide))

theorem generate_key_implies_p2 :
    Cleanroom.Implies c_ossl_ml_dsa_generate_key
      (fun (x : KeyState × Option Seed × Option PrivKey) (y : KeyState × Int) =>
        SuccessLoadNotRefused x.1 y.2) := by
  refine ⟨?_, (keyOf .mldsa44 (.pubOnly 0), none, none), (keyOf .mldsa44 .empty, (1 : Int)),
    trivial, ?_⟩
  · intro x _ y h hr
    by_cases he : AnySet x.1.content
    · exact absurd (h.1 he) (by omega)
    · exact loadNotRefused_of_empty (not_anySet_empty he)
  · intro h
    exact not_loadNotRefused_of_set (k := keyOf .mldsa44 (.pubOnly 0)) (by simp [keyOf]) (h rfl)

def c_ossl_ml_dsa_key_matches: Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "ossl_ml_dsa_key_matches"
def c_ossl_ml_dsa_key_get_pub : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "ossl_ml_dsa_key_get_pub"
def c_ossl_ml_dsa_key_get_pub_len : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "ossl_ml_dsa_key_get_pub_len"

def c_ossl_ml_dsa_key_get_collision_strength_bits : Cleanroom.Contract :=
  Cleanroom.Contract.functional 1 "ossl_ml_dsa_key_get_collision_strength_bits"
    (fun k : KeyState => lambdaOf k.variant)
    ⟨keyOf .mldsa44 .empty, keyOf .mldsa65 .empty, by decide⟩

def c_ossl_ml_dsa_key_get_security_category : Cleanroom.Contract :=
  Cleanroom.Contract.functional 1 "ossl_ml_dsa_key_get_security_category"
    (fun k : KeyState => categoryOf k.variant)
    ⟨keyOf .mldsa44 .empty, keyOf .mldsa65 .empty, by decide⟩

def c_ossl_ml_dsa_key_get_priv : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "ossl_ml_dsa_key_get_priv"
def c_ossl_ml_dsa_key_get_priv_len : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "ossl_ml_dsa_key_get_priv_len"
def c_ossl_ml_dsa_key_get_sig_len : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "ossl_ml_dsa_key_get_sig_len"
def c_ossl_ml_dsa_key_get0_libctx : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 1 "ossl_ml_dsa_key_get0_libctx"

def c_ossl_ml_dsa_key_get_name : Cleanroom.Contract :=
  Cleanroom.Contract.functional 1 "ossl_ml_dsa_key_get_name"
    (fun k : KeyState => nameOf k.variant)
    ⟨keyOf .mldsa44 .empty, keyOf .mldsa65 .empty, by decide⟩

/-! Signature (C2). -/

def c_signature_init : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "signature_init"
def c_ossl_ml_dsa_mu_init_int : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_mu_init_int"
def c_ossl_ml_dsa_mu_init : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_mu_init"
def c_ossl_ml_dsa_mu_update : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_mu_update"
def c_ossl_ml_dsa_mu_finalize : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_mu_finalize"
def c_ml_dsa_sign_internal : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ml_dsa_sign_internal"
def c_ml_dsa_verify_internal : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ml_dsa_verify_internal"
def c_ossl_ml_dsa_sign : Cleanroom.Contract := Cleanroom.Contract.opaque 2 "ossl_ml_dsa_sign"
def c_ossl_ml_dsa_verify : Cleanroom.Contract :=
  Cleanroom.Contract.opaque 2 "ossl_ml_dsa_verify"

end MLDSA
