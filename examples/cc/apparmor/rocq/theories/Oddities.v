(* The oddities of the outline: what looks unusual in the behaviour that the
   entries describe. Which of them are defects is not decided here. *)
From Stdlib Require Import String List.
Import ListNotations.
Open Scope string_scope.
Open Scope list_scope.

(* The key of the entry, and what is odd. *)
Record Oddity : Type := {
  odd_key : string;
  odd_text : string }.

Definition odd (k t : string) : Oddity := {| odd_key := k; odd_text := t |}.

Definition allOddities : list Oddity :=
  [ odd "__aafs_setup_d_inode"
      "the superblock of the directory is used before the checks for a null directory and dentry";
    odd "__create_missing_ancestors"
      "the placeholders are not added to the list of children, so later lookups do not find them, and only the last one is referred to";
    odd "__unix_needs_revalidation" "the request is accepted and never read";
    odd "aa_alloc_root_ns"
      "when the second allocation fails, the global root namespace still points to freed memory";
    odd "aa_apply_modes_to_perms"
      "in kill mode the kill mask is replaced by what is not allowed, and the kill bits that it held are lost, where the complain and user modes add bits to their masks; what is both allowed and denied gets no kill bit";
    odd "aa_audit_rule_match"
      "a field or an operator that is not known gives 0, after the subset test, and no error";
    odd "aa_change_profile"
      "when the ptrace check fails and a profile is in complain mode, the call goes on, and for the next exec that error is kept for the audit";
    odd "aa_compute_profile_mediates"
      "for an unconfined profile, either of the two classes looked for sets the bit of the namespace class";
    odd "aa_create_aafs"
      "the error path removes the static entries only: the internal mount and the dentries of the root namespace stay";
    odd "aa_label_merge"
      "the test for a label not found is always true, the lookup before it being left out";
    odd "aa_label_replace"
      "the result of the removal is overwritten by the comparison that follows, and never used";
    odd "aa_label_snxprint"
      "when no profile is visible the length of the prefix is left out of the result, and the text is written after it";
    odd "aa_lookupn_profile"
      "any prefix of the word unconfined, the empty one too, gives the unconfined profile when it is not found";
    odd "aa_mk_null_file"
      "an error pointer from the start of the creation is passed to its end";
    odd "aa_new_mount"
      "without a type the data is taken as binary, and is neither matched nor audited";
    odd "aa_ploaddata_kref"
      "the pointer to the object that holds the count is tested for null";
    odd "aa_policy_view_capable"
      "the test for root reads the running task, not the credentials passed in";
    odd "aa_profile_capget"
      "the bits of a chunk are shifted by 5 times its index, not by 32 times, and the loop stops before the chunk of the last capability";
    odd "aa_replace_stale_label_tw_func" "the result of the replacement is discarded";
    odd "aa_secmark_perm"
      "the check writes the identifiers of the entries of a shared ruleset, without a lock in sight";
    odd "aa_set_current_onexec" "the stacking flag is stored in the field of the token";
    odd "aa_umount" "the flags are accepted and never read";
    odd "aa_unix_file_perm"
      "the path given for the reverse check is always null, and a socket bound to a file has no check of its peer";
    odd "aa_write_access" "the label query is made in view-only mode, like the profile query";
    odd "apparmor_current_getlsmprop_subj"
      "the pointer to the label is kept without a reference";
    odd "apparmor_file_open"
      "the permissions of the file context are set even when the check failed";
    odd "apparmor_inet_conn_request"
      "the label of the socket is used without the test for an empty label that the receiving hook makes";
    odd "apparmor_init"
      "a failure of the system controls or of the buffers does not free the root namespace";
    odd "apparmor_secctx_to_secid"
      "the label that the parse returns is not released after its identifier is read";
    odd "apparmor_task_getlsmprop_obj"
      "the reference to the label is dropped at once, and the pointer is kept";
    odd "begin_current_label_crit_section"
      "the label that is read first is overwritten without being used";
    odd "change_profile_perms_wrapper"
      "the guard on the error is always true, and the information for the audit is always null";
    odd "decompress_zstd"
      "equal lengths copy the source as it is, and the length of what was decompressed is not compared with that of the destination";
    odd "destroy_buffers"
      "the count of the buffers is not lowered, and the buffers of the processors stay";
    odd "end_current_label_crit_section"
      "the flag is ignored: the label is compared with that of the credentials";
    odd "is_profile_priv_restricted_to_stack"
      "the credentials passed in are ignored, those of the current task are read";
    odd "label_cmp" "only the second label is checked for null";
    odd "label_compound_match" "one of the two definitions does not use the request";
    odd "label_merge_insert"
      "when one profile is left, its label is returned and the new label is neither inserted nor released";
    odd "map_addr" "a null address is both asserted against and handled, and a caller passes one";
    odd "match_mnt_flags"
      "the bit test shifts a signed number up to bit 31, and the higher bits of the flags are never looked at";
    odd "next_name" "the next name is always null, so only the first name of an entry is tried";
    odd "ns_ls_double_lock" "the first lock carries no nesting annotation";
    odd "ns_mkdir_op"
      "when the namespace can not be created after its inode was set up, the inode is not undone here";
    odd "ns_revision_read"
      "the position is reset to zero before the text is read from it";
    odd "param_set_aauint"
      "the size is raised and logged even when the text is not a number";
    odd "policy_unpack_test_unpack_blob_out_of_bounds"
      "the end of the data is set earlier than one byte short, the length field being left out of the count";
    odd "profile_onexec"
      "when the name can not be made and the profile has the flag for it, the call succeeds without any check of the permission for the next exec";
    odd "profile_peer_perm" "a null peer label is asserted against, and a comment allows it";
    odd "profile_transition"
      "in complain mode an error is set and the learning label is returned all the same; the local variable for no new privileges is never set";
    odd "unique" "a comment promises a terminator that is not written";
    odd "unpack_perms_table"
      "on a failure the array is freed and the output still points to it, until the caller clears it";
    odd "unpack_tag_headers" "success is 1, which the caller takes for a failure";
    odd "unpack_tags"
      "the 1 of the headers ends in the failure path and is returned, and the caller takes only negative values for a failure";
    odd "update_sk_ctx"
      "the pointer to the peer seen last is overwritten without dropping a reference on the old one";
    odd "verify_perms"
      "labels are checked against the size of the transition table, which is then destroyed when no exec index uses it" ].

Theorem oddity_count : length allOddities = 56.
Proof. reflexivity. Qed.
