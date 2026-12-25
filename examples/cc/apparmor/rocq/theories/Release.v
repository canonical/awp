(* P26, which speaks of profiles, kept by the policy loader (C3), and of
   labels, kept by the label store (C5). *)
From Stdlib Require Import List.
From AppArmor Require Import Cleanroom DataModel PolicyLoader LabelStore.

(* P26: no lockless lookup returns a profile or a label whose last reference
   was dropped. The lookup of a profile or of a label either adds a reference
   to one that is still referenced, or returns none; and a profile whose last
   reference was dropped, by whatever step, is returned by no later lookup.
   In every reachable state of the loader and of the label store, the last
   lookup did not reach reclaimed memory. Both systems reclaim memory only as
   I5, the statement of A5, allows. *)
Theorem released_never_returned :
  (forall s s' r a, Reachable PolicyLoaderSystem s ->
     loader_step s (LTake r a) s' ->
     exists c, st_heap (ls_store s) a = Some c /\
       ((referenced s a /\ rd_result (ls_readers s') = FoundProfile a c /\
         In a (rd_held (ls_readers s'))) \/
        (~ referenced s a /\ rd_result (ls_readers s') = FoundReleased /\
         rd_held (ls_readers s') = rd_held (ls_readers s)))) /\
  (forall s s' s'' a r b c, Reachable PolicyLoaderSystem s -> freed s a ->
     Steps PolicyLoaderSystem (fun _ => True) s s' ->
     loader_step s' (LTake r b) s'' ->
     rd_result (ls_readers s'') = FoundProfile b c -> b <> a) /\
  Invariant PolicyLoaderSystem no_use_after_release /\
  Invariant LabelStoreSystem lookup_not_released /\
  (forall s s' r v, Reachable LabelStoreSystem s ->
     label_step s (TTake r v) s' ->
     exists c, ts_heap s v = Some c /\
       ((lc_refs c > 0 /\ ts_found s' = LookedLabel v c /\
         ts_heap s' v = Some (get_ref c)) \/
        (lc_refs c = 0 /\ ts_found s' = LookedReleased /\
         ts_heap s' = ts_heap s))).
Proof.
  split; [exact profile_lookup_takes_reference|].
  split; [exact released_profile_not_returned|].
  split; [exact no_use_after_release_holds|].
  split; [exact lookup_not_released_holds|].
  exact lookup_takes_reference.
Qed.
