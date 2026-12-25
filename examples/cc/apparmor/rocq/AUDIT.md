# Audit

outline-sha256: a3917bbb06ea86c7da1204ca2b500bcc496504742c2552173ed5830500d1a727
architecture-sha256: eca4e2b66a5892a35ea68fe11fe786a41bc27ade631368173a7b96527e80db30
model-sha256: 6cf371b259cba336dda620c4d869050b7db60fc7adf977e44f0db050e298aac0
actors: model-author-30 model-auditor-27
barrier: HELD
prompts: TEMPLATE
sandbox: yes
records: clean
changed-modules: theories/Contracts/All.v theories/Contracts/Files.v theories/Contracts/Hooks.v theories/Contracts/Labels.v theories/Contracts/Loader.v theories/Contracts/Match.v theories/Contracts/Perms.v theories/Contracts/Spaces.v theories/Contracts/Tasks.v theories/Contracts/Unpack.v theories/Oddities.v

Auditor: PASS
Check 1, build: the 26 files of `model/theories/` compile with Rocq 9.2, each after the files it requires, with no output and no error; `_RocqProject` lists every `.v` file under `theories/`, and its order agrees with the requirements that `rocq dep` reads.
Check 2, axioms of the theorems: `Print Assumptions` on each of the 562 names graded `[thm]` in `README.md` prints `Closed under the global context`; none prints an `Axioms:` list. No proof is `Admitted`; the only `Defined` are six decisions of equality, each a `Definition`: `perm_dec` of `DataModel.v`, `regex_dec`, `exec_dec`, `node_dec` and `st_dec` of `PolicyCompiler.v`, `pair_nat_dec` of `PolicyLoader.v`.
Check 3, rocqchk: run on all 26 modules, `Axioms: <none>`, and the three other lists (type-in-type, unsafe fixpoints, assumed positivity) are `<none>`.
Check 4, coverage: `allContracts` has 745 contracts with 745 different names, computed in Rocq; they are the 745 keys of `fun`, in the order of the outline; `total_count` says 745. The forms are 354 functional, 268 relates, 87 opaque, 20 codes, 16 performs. `allOddities` has the 56 oddities of the outline, and `oddity_count` says 56.
Check 5, idealizations: one home line, I12, on one physical line; its code span names one declaration, `AppArmor.MatchEngine.I12`, which `Locate` and `About` place at line 319 of `MatchEngine.v`: a predicate used as a guard of the load of a machine, not an axiom. Its non-vacuity theorem `I12_assumes` and its `I12_moves` are closed. No logical axiom is used.
Check 6, refused sentences: a search of the sources finds no control prefix, `Include`, `Declare`, `Let`, obligation command, `Instance`, axiom, parameter, section variable, notation, tactic definition, module, functor, attribute, theorem with a second statement or character outside ASCII; no proof uses `nia` or `psatz`.
Check 7, the system layer: no file of `theories/Contracts/` defines a value of type `System`; the ten systems are in the system layer. The line counts, and the counts of two other line patterns, of each file of that layer are the same in `model/` and in `previous/`; the two were not compared byte by byte, as no allowed command does it.
Check 8, grades: each `[thm]` names a constant that check 2 finds closed; the four `[def]` lines are the definitions `allContracts` and `allOddities`, and the two liveness properties P5 and P37, stated by the intent only.
Check 9, change against `previous/`: the contract of `aa_apply_modes_to_perms` now takes the mode and the audit mode of the whole module, as its entry says; its row of P4 went from `implies` to `differs`, and it has a new `differs` row of P1. No `differs` row of `previous/RELIES.tsv` is gone.
Sample, functional: aa_inbounds, aa_unpack_nameX, aa_unpack_u16_chunk, process_strs_entry, verify_perm, verify_tags, table_size, map_addr, bind_map_addr, disconnect, xindex_is_subset, mangle_name: each specification follows from its entry.
Sample, relates: unpack_table, verify_header, verify_perms, compress_loaddata, decompress_zstd, aa_get_data_from_compressed, aa_audit_rule_init, do_setattr, gen_symlink_name, label_match, x_to_label: each relation follows from its entry, or says less with a comment.
Sample, codes: alloc_buffers, __aafs_setup_d_inode, aa_alloc_root_ns, apparmor_init_sysctl, apparmor_nf_ip_init, aa_setup_dfa_engine, apparmor_socket_getpeersec_dgram, aa_hash_size, set_init_ctx, policy_unpack_test_init: the codes are those of the entries.
Sample, opaque: aa_audit_msg, aa_path_name, d_namespace_path, strhash, audit_mnt_flags, aa_create_aafs, aafs_create, label_free_rcu, free_attachment, apparmor_nf_register, audit_signal_cb: nothing is said, so nothing is overstated; of these only audit_signal_cb has a row, `unlinked`, whose note says why.
Sample, component C9, which has no system: aa_write_access, query_data, multi_transaction_new, multi_transaction_set, multi_transaction_read: each follows from its entry.
Carrier search: every entry of the outline was read against the safety properties; no key was found whose entry itself makes the decision or the state change of a property and that is neither a member nor a row. The hooks that only hand on to a check that has a row were not counted.
carrier P1 __aa_path_perm follows — contract: under the socket condition the entry returns 0 before any rule is read, and Q is the denial that the system decides.
carrier P1 aa_apply_modes_to_perms follows — input: the two settings of the module are inputs beside the two fields of the profile, and Q asks the system with the profile's own mode.
carrier P1 aa_do_perms follows — contract: a complain bit already in the policy makes the record an ALLOWED one, whose error becomes 0.
carrier P1 aa_check_perms follows — contract: all denied bits in the complain mask give an ALLOWED record and 0, as the entry says.
carrier P1 profile_capable follows — contract: the mediated branch ends in aa_check_perms, and the older sets give -EPERM, both as in the entry.
carrier P1 profile_transition follows — contract: a naming error with the ix-on-name-error flag gives the profile's own label without a look at the rules.
carrier P1 profile_onexec follows — contract: the same flag resets the error to 0 and the onexec permission is not asked.
carrier P1 profile_setrlimit follows — contract: the error is set only when the mask of the rules names the resource.
carrier P2 aa_do_perms follows — Q: what the system logs of a refusal is compared with the record written under a quiet audit mode.
carrier P2 aa_check_perms follows — contract: without an event the error is returned and nothing is logged.
carrier P2 __aa_path_perm follows — contract: the check ends in the audit of files, where a quiet mode returns the error without a record.
carrier P2 aa_audit_file follows — pre: an error comes with a requested bit that is not allowed, which is the assumption of the entry.
carrier P2 aa_audit follows — contract: a quiet audit mode returns the error of the event without logging.
carrier P2 audit_caps follows — contract: a hit in the per-CPU cache returns the error without an audit.
carrier P2 aa_apply_modes_to_perms follows — contract: with the quiet audit mode every bit clear in allow is added to the quiet mask.
carrier P2 profile_capable follows — contract: the option for no audit drops the audit data unless the request is a complain bit.
carrier P3 profile_capable follows — contract: a quieted bit is removed from the denied set and the error is returned without a record.
carrier P2 change_hat follows — contract: the failure is audited only for more than one name or in complain mode, as the entry says.
carrier P3 change_hat follows — contract: a learning hat that can not be made turns the change into an error.
carrier P3 build_change_hat follows — contract: ENOMEM when the learning hat of complain mode can not be created.
carrier P3 __aa_path_perm follows — contract: quieted bits are removed before the record type is chosen, in complain mode too.
carrier P3 aa_apply_modes_to_perms follows — contract: complain bits and quiet bits are both set under a quiet audit mode, by the two steps of the entry.
carrier P3 aa_do_perms follows — contract: the adjustment and the check compose as in the entry, and a quieted access stays refused.
carrier P3 aa_audit_file follows — contract: the error is returned without auditing if nothing remains after the quiet bits.
carrier P3 aa_audit follows — contract: the quiet test comes before the mapping of the error of an ALLOWED record.
carrier P3 aa_check_perms follows — Q: it is read for permissions whose open bits are all complain bits, as the assumption on the modes has it.
carrier P3 audit_caps follows — contract: the cached case gives complain_error of the error and no record.
carrier P3 profile_transition follows — contract: ENOMEM for the learning profile gives an error pointer.
carrier P4 __aa_path_perm follows — contract: the early return for the socket condition comes before aa_audit_file.
carrier P4 aa_apply_modes_to_perms follows — contract: a module audit mode that is not the normal one replaces that of the profile, and AUDIT_QUIET clears the audit mask.
carrier P4 aa_do_perms follows — contract: with every access audited in effect, all audit bits are set and no quiet bit is left, so each request is logged.
carrier P4 aa_audit follows — contract: AUDIT_ALL is neither of the quiet modes, and a success is then logged too.
carrier P4 aa_audit_file follows — contract: in audit-all mode all requested bits are kept, and quieted ones are not removed.
carrier P4 audit_caps follows — contract: the cache is looked at after the type is chosen and whatever the audit mode.
carrier P4 aa_file_perm follows — Q: the invariant of the system is read on the state after the short cut, which makes no check.
carrier P4 aa_check_perms follows — contract: no event means no record, on success too.
carrier P4 __file_path_perm follows — contract: the first way out returns 0 when nothing was denied and the file's label is a subset of the task's.
carrier P4 __file_sock_perm follows — contract: the same first way out, before aa_sock_file_perm.
carrier P4 profile_capable follows — contract: the audit data is dropped by the option before aa_check_perms.
carrier P4 aa_profile_ns_perm follows — contract: a class without a start state returns 0 before the permissions are looked up.
carrier P4 profile_signal_perm follows — contract: the same return for rules that do not mediate signals.
carrier P4 aa_profile_af_perm follows — contract: the entry returns zero when the ruleset does not mediate network.
carrier P4 aa_profile_af_sk_perm follows — contract: it is the check above for the fields of the socket.
carrier P4 profile_remote_perm follows — contract: the addresses are not used, and the check is that of the family.
carrier P4 profile_uring follows — contract: a class that is not mediated returns 0.
carrier P4 match_mnt follows — contract: the test for the mount class is the first thing the entry does.
carrier P4 match_mnt_path_str follows — contract: the same first test, before the names are resolved.
carrier P4 profile_umount follows — contract: the same first test, before the name is resolved.
carrier P4 build_pivotroot follows — contract: the label is given back when the ruleset does not mediate the mount class.
carrier P4 profile_sk_perm follows — contract: with the unix class not mediated the check is that of the older class, which returns zero when it is not either.
carrier P4 profile_accept_perm follows — contract: the same two looks, for the accept permission.
carrier P4 profile_listen_perm follows — contract: the same two looks, for the listen permission.
carrier P4 profile_opt_perm follows — contract: the same two looks, for the request on an option.
carrier P4 profile_create_perm follows — contract: the same two looks, without a path, since the socket is not made yet.
carrier P4 profile_bind_perm follows — contract: the entry returns zero for a file-system address when unix is mediated.
carrier P4 profile_peer_perm follows — contract: only the case with neither class mediated is said to leave no record.
carrier P4 profile_tracee_perm follows — contract: the three early returns of the entry are the unconfined tracee, the unconfined tracer and the unmediated class.
carrier P4 profile_tracer_perm follows — contract: for an unmediated class a tracee with the tracer's own label returns 0 before aa_audit.
carrier P4 aa_secmark_perm follows — contract: no secmark entry returns zero at once.
carrier P4 match_label follows — contract: it ends in aa_do_perms for the state reached.
carrier P4 profile_ptrace_perm follows — contract: modes applied, then aa_check_perms with an event.
carrier P4 profile_setrlimit follows — contract: it always returns audit_resource, with an error or without.
carrier P4 audit_resource follows — contract: it is aa_audit with the automatic type.
carrier P4 profile_path_link follows — contract: the entry says that all paths end in aa_audit_file.
carrier P4 profile_onexec follows — contract: but for an unconfined profile the result is that of aa_audit_file.
carrier P4 profile_transition follows — contract: the entry says that it always audits.
carrier P4 change_profile_perms_wrapper follows — contract: only a nonzero result is audited.
carrier P4 change_hat follows — contract: one name, no complain profile in scope and no hat give an error without a record.
carrier P4 build_change_hat follows — contract: the change_hat attempt is audited in every case.
carrier P4 apparmor_file_open follows — contract: the exec marker returns 0 before aa_path_perm.
carrier P4 aa_change_profile follows — contract: in test mode the entry stops before its last audit, and the wrapper audits errors only.
carrier P4 aa_change_hat follows — contract: only failures are audited, so the return with the token leaves no record.
carrier P7 common_perm follows — contract: aa_path_perm is called only when the label is not unconfined.
carrier P7 aa_label_sk_perm follows — contract: an unconfined label is skipped, zero being returned.
carrier P7 apparmor_capable follows — contract: 0 for an unconfined label, as the output says.
carrier P7 apparmor_sb_mount follows — contract: the dispatch is made only for a label that is not unconfined.
carrier P7 apparmor_path_link follows — contract: 0 when unmediated or unconfined.
carrier P7 apparmor_userns_create follows — contract: the profiles are asked only when the label is not unconfined.
carrier P7 apparmor_socket_create follows — contract: a kernel socket or an unconfined label gives 0; the stack with one unconfined profile is kept apart.
carrier P7 apparmor_sb_umount follows — contract: otherwise 0, says the entry of an unconfined label.
carrier P7 apparmor_move_mount follows — contract: otherwise 0, says the entry of an unconfined label.
carrier P7 apparmor_task_setrlimit follows — contract: aa_task_setrlimit is called only for a label that is not unconfined.
carrier P7 apparmor_sb_pivotroot follows — contract: aa_pivotroot is called only for a label that is not unconfined, and the task then keeps its label.
carrier P7 apparmor_path_rename follows — contract: the checks are made for a confined current label only.
carrier P7 profile_uring follows — contract: the entry has no test for an unconfined profile.
carrier P7 apparmor_uring_override_creds follows — contract: profile_uring runs for each profile of the label.
carrier P7 apparmor_uring_sqpoll follows — contract: profile_uring runs for each profile of the label.
carrier P7 aa_inet_create_perm follows — contract: every profile is asked, not only confined ones, in the words of the entry.
carrier P7 aa_unix_bind_perm follows — contract: the length is validated before the label is taken.
carrier P7 aa_file_perm follows — contract: the null dentry gives -EACCES before the labels are looked at.
carrier P7 __aa_path_perm follows — contract: 0 for an unconfined profile.
carrier P7 aa_profile_ns_perm follows — contract: 0 for an unconfined profile.
carrier P7 profile_signal_perm follows — contract: 0 for an unconfined profile.
carrier P7 profile_tracer_perm follows — contract: 0 for an unconfined tracer profile.
carrier P7 profile_path_perm follows — contract: 0 for an unconfined profile, before the name is resolved.
carrier P7 aa_af_perm follows — contract: a label without a confined profile gives zero.
carrier P7 aa_sk_perm follows — contract: it is the result of aa_label_sk_perm for the current label.
carrier P7 aa_unix_label_sk_perm follows — contract: otherwise returns zero, for an unconfined label.
carrier P7 aa_unix_sock_perm follows — contract: it is the check above for the current label.
carrier P7 aa_unix_opt_perm follows — contract: zero when unconfined or allowed.
carrier P7 aa_unix_accept_perm follows — contract: zero when unconfined or allowed.
carrier P7 aa_unix_listen_perm follows — contract: zero when unconfined or allowed.
carrier P7 aa_unix_create_perm follows — contract: zero when unconfined or allowed.
carrier P7 unix_fs_perm follows — contract: zero for an unconfined label or one that does not mediate files.
carrier P7 apparmor_file_open follows — contract: an unconfined opening label is not checked, and nothing is stored for it.
carrier P7 inet_label_sock_perm follows — contract: nothing is mapped or asked for a label that does not mediate network, and an unconfined one never does.
carrier P7 aa_inet_sock_perm follows — contract: it is the check above, after the way out for kernel_t.
carrier P7 aa_inet_msg_perm follows — contract: the addresses are mapped only when the label mediates network.
carrier P7 aa_inet_opt_perm follows — contract: the address is mapped only when the label mediates network.
carrier P7 aa_inet_accept_perm follows — contract: the description maps the address before the test on the label, so its error can come back.
carrier P7 aa_inet_bind_perm follows — contract: the address is parsed only when the label mediates network.
carrier P7 aa_inet_connect_perm follows — contract: a short address gives -EINVAL first.
carrier P7 aa_inet_listen_perm follows — contract: the address is mapped only when the label mediates network.
carrier P7 aa_inet_file_perm follows — contract: both checks are under the test that the label mediates network.
carrier P7 aa_task_setrlimit follows — contract: the denial for another label is made for each profile of the subject label.
carrier P7 profile_tracee_perm follows — contract: 0 for an unconfined tracee profile.
carrier P7 profile_onexec follows — contract: 0 at once for an unconfined profile.
carrier P7 change_profile_perms follows — contract: an unconfined profile is allowed both permissions and gives 0.
carrier P7 change_profile_perms_wrapper follows — contract: a result of 0 is handed on as it is.
carrier P7 build_pivotroot follows — contract: an unconfined profile gives its newest label.
carrier P7 aa_capable follows — contract: profile_capable is called for confined profiles only.
carrier P7 aa_path_perm follows — contract: the buffer is taken before the walk, with -ENOMEM if there is none.
carrier P7 aa_path_link follows — contract: the two buffers are taken before the walk.
carrier P7 profile_transition follows — contract: an unconfined profile gets the attached label or its own, with a name or without.
carrier P7 aa_may_signal follows — contract: the target's profiles are asked about the sender too.
carrier P7 apparmor_task_kill follows — contract: it is aa_may_signal for the labels of the two tasks.
carrier P7 apparmor_unix_may_send follows — contract: the peer's label must allow to receive.
carrier P7 unix_connect_perm follows — contract: the peer's label is asked when the peer is not bound to a path.
carrier P7 apparmor_unix_stream_connect follows — contract: the error of unix_connect_perm is returned.
carrier P7 aa_unix_file_perm follows — contract: unix_peer_perm runs in both directions.
carrier P7 unix_peer_perm follows — contract: only the confined profiles of the label are asked.
carrier P7 apparmor_secmark_check follows — contract: only the confined profiles of the label are asked.
carrier P7 aa_may_ptrace follows — contract: the checks of both sides return 0 for an unconfined tracer.
carrier P7 apparmor_capget follows — contract: only confined profiles cut the two sets.
carrier P7 profile_query_cb follows — contract: it returns without change for an unconfined profile.
carrier P7 match_mnt follows — contract: the entry has no test for an unconfined profile.
carrier P7 match_mnt_path_str follows — contract: the entry has no test for an unconfined profile.
carrier P7 profile_umount follows — contract: the entry has no test for an unconfined profile.
carrier P7 profile_path_link follows — contract: the entry has no test for an unconfined profile.
carrier P7 aa_profile_af_perm follows — contract: the entry has no test for an unconfined profile.
carrier P7 aa_profile_af_sk_perm follows — contract: the entry has no test for an unconfined profile.
carrier P7 profile_remote_perm follows — contract: the entry has no test for an unconfined profile.
carrier P7 aa_do_perms follows — contract: no mode branch of the adjustment is for an unconfined profile, whose permissions are then checked.
carrier P7 aa_profile_capget follows — contract: only complain mode gives the full set, so an unconfined profile leaves its own.
carrier P7 profile_setrlimit follows — contract: the entry has no test for an unconfined profile.
carrier P7 aa_secmark_perm follows — contract: the entry has no test for an unconfined profile.
carrier P7 aa_new_mount follows — contract: the lookups and the buffers come before the profiles, and every profile is asked.
carrier P7 aa_bind_mount follows — contract: the name and the buffers come before the profiles, and every profile is asked.
carrier P7 aa_mount_change_type follows — contract: the buffer comes before the profiles.
carrier P7 aa_move_mount follows — contract: the two buffers come before the profiles.
carrier P7 aa_move_mount_old follows — contract: the empty name and the lookup error come first.
carrier P7 aa_remount follows — contract: the buffer comes before the profiles.
carrier P7 aa_umount follows — contract: the buffer comes before the profiles.
carrier P7 aa_pivotroot follows — contract: the two buffers come before the labels are built.
carrier P7 __file_path_perm follows — contract: the path buffer is taken before a profile is asked.
carrier P7 __file_sock_perm follows — contract: when bits were denied the label of the file is checked as well.
carrier P7 may_change_ptraced_domain follows — contract: an unconfined tracer gives 0.
carrier P7 aa_change_hat follows — contract: an unconfined label whose in-scope profiles have no children fails with EPERM; the note says that the row reads this as a refusal.
carrier P7 apparmor_bprm_creds_for_exec follows — contract: the name buffer comes first, with ENOMEM if there is none.
carrier P7 profile_ptrace_perm follows — contract: the entry has no test for an unconfined profile, and its callers make it.
carrier P7 match_label follows — contract: the entry has no test for an unconfined profile.
carrier P8 aa_may_ptrace follows — contract: success is exactly that both walks give 0, and a complain bit of the policy gives 0.
carrier P8 aa_may_signal follows — pre: it ties the policy of the state to the answers of profile_signal_perm and leaves out no call.
carrier P8 apparmor_task_kill follows — pre: the same tie, for the labels of the two tasks.
carrier P8 handle_onexec follows — contract: profile_onexec is called for the profiles in scope only.
carrier P8 aa_change_profile follows — contract: the wrapper runs over in-scope profiles only.
carrier P8 change_hat follows — contract: out-of-scope profiles are kept and not asked.
carrier P8 aa_capable follows — contract: every confined profile is asked, and a denial made of complain bits becomes 0.
carrier P8 aa_af_perm follows — contract: the results of all confined profiles are combined.
carrier P8 aa_label_sk_perm follows — contract: the results of all confined profiles are combined.
carrier P8 aa_new_mount follows — contract: every profile is asked, each check ending in aa_check_perms.
carrier P8 aa_bind_mount follows — contract: every profile is asked, each check ending in aa_check_perms.
carrier P8 aa_mount_change_type follows — contract: every profile is asked, each check ending in aa_check_perms.
carrier P8 aa_move_mount follows — contract: every profile is asked, each check ending in aa_check_perms.
carrier P8 aa_move_mount_old follows — contract: it is the result of aa_move_mount once the name is found.
carrier P8 aa_remount follows — contract: every profile is asked, each check ending in aa_check_perms.
carrier P8 aa_umount follows — contract: every profile is asked, each check ending in aa_check_perms.
carrier P8 aa_path_perm follows — contract: the per-profile check reads the allow mask, and its audit turns the refusal of a complain profile into 0.
carrier P8 aa_path_link follows — contract: profile_path_link reads the allow masks and ends in the same audit.
carrier P8 aa_task_setrlimit follows — contract: a resource that the rules do not name gives no error for that profile.
carrier P8 apparmor_secmark_check follows — contract: success needs the check of every confined profile, and the marks set no complain bit.
carrier P8 apparmor_userns_create follows — contract: the results of the profiles of the label are combined.
carrier P8 aa_unix_label_sk_perm follows — Q: it is asked for a socket not bound to a path, where the rules for sockets decide.
carrier P8 aa_unix_opt_perm follows — Q: it is asked for a socket not bound to a path.
carrier P8 aa_unix_accept_perm follows — Q: it is asked for a socket not bound to a path.
carrier P8 aa_unix_listen_perm follows — Q: it is asked for a socket not bound to a path.
carrier P8 aa_unix_bind_perm follows — contract: once the length is good every confined profile is asked.
carrier P8 aa_unix_create_perm follows — contract: every confined profile is asked.
carrier P8 inet_label_sock_perm follows — contract: once the address is mapped each profile of the label is asked.
carrier P8 aa_inet_msg_perm follows — contract: once the addresses are mapped each profile of the label is asked.
carrier P8 aa_inet_opt_perm follows — contract: once the address is mapped each profile of the label is asked.
carrier P8 aa_inet_accept_perm follows — contract: once the address is mapped each profile of a label that mediates network is asked.
carrier P8 aa_inet_bind_perm follows — contract: once the address is parsed each profile of the label is asked.
carrier P8 aa_inet_connect_perm follows — contract: profile_remote_perm is asked of each profile.
carrier P8 aa_inet_listen_perm follows — contract: once the address is mapped each profile of the label is asked.
carrier P8 aa_inet_create_perm follows — contract: success is exactly that every profile's check gives 0.
carrier P8 apparmor_uring_override_creds follows — contract: success is exactly that every profile's check gives 0.
carrier P8 apparmor_uring_sqpoll follows — contract: success is exactly that every profile's check gives 0.
carrier P8 __file_path_perm follows — contract: a profile of the task that is in the file's label is asked only when the two labels are the same and bits were denied.
carrier P8 aa_inet_file_perm follows — contract: the full request is checked only when a peer address exists.
carrier P8 aa_pivotroot follows — contract: build_pivotroot runs over every profile, and its check ends in a permission set.
carrier P8 aa_file_perm follows — contract: an unconfined file label returns 0 without checks.
carrier P8 __file_sock_perm follows — contract: the first way out asks no profile, one outside the file's label included.
carrier P8 unix_peer_perm follows — Q: it is asked of the permissions that decide when no path is given.
carrier P8 apparmor_capget follows — contract: each profile's set holds the complain bits with the allow bits.
carrier P8 query_label follows — contract: in view-only mode only the profiles in the namespace scope are run.
carrier P8 apparmor_bprm_creds_for_exec follows — pre: it says only that what is read for a profile is its own.
carrier P8 apparmor_file_open follows — contract: the exec marker stores exec, read and mmap and returns 0.
carrier P8 aa_sock_msg_perm follows — contract: 0 for PF_UNIX.
carrier P8 apparmor_socket_connect follows — contract: 0 for PF_UNIX without checking.
carrier P8 apparmor_socket_recvmsg follows — contract: it is aa_sock_msg_perm for a received message.
carrier P8 apparmor_socket_sendmsg follows — contract: aa_sock_msg_perm gives 0 for a unix socket, and the second check is for inet ones.
carrier P9 __aa_subj_label_is_cached follows — contract: the object label is the set and the subject label the candidate.
carrier P9 __file_path_perm follows — contract: the subset asked is that of the file's label in the task's, not the reverse.
carrier P9 __file_sock_perm follows — contract: the same direction of the subset as for a path.
carrier P9 aa_file_perm follows — contract: the state is that of a check ended by the short cut, and the context of the witness comes from two full checks.
carrier P9 apparmor_file_open follows — contract: the allow field is set to the derived permissions whatever the check returned.
carrier P9 update_file_ctx follows — contract: the label is merged and the request bits are added, each by itself.
carrier P9 __unix_needs_revalidation follows — contract: false only when the peer is the last one seen and the given label is cached.
carrier P10 aa_lookup_condperms follows — contract: the entry at the index for equal uids, the one after it otherwise, under the owner flag.
carrier P10 aa_str_perms follows — contract: the lookup above, for the state the name leads to.
carrier P11 profile_path_link follows — contract: success without complain mode needs the link bit for the link name and for the pair.
carrier P12 aa_profile_af_perm follows — contract: zero when not mediated, and null permissions are refused in a denying mode.
carrier P12 aa_profile_ns_perm follows — contract: 0 when not mediated, else the check of the state.
carrier P12 profile_uring follows — contract: 0 when not mediated, else the check of the permissions found.
carrier P12 profile_signal_perm follows — contract: 0 when not mediated, else the check of the state.
carrier P12 profile_umount follows — contract: 0 when not mediated, else an error or the check.
carrier P12 match_mnt follows — contract: 0 when not mediated, else an error or the check.
carrier P12 match_mnt_path_str follows — contract: 0 when not mediated, else an error or the check.
carrier P12 build_pivotroot follows — contract: the label back when not mediated, else an error or the check.
carrier P12 profile_capable follows — contract: a class that is not mediated falls to the older capability sets.
carrier P12 profile_tracer_perm follows — contract: a class that is not mediated falls to CAP_SYS_PTRACE.
carrier P12 profile_tracee_perm follows — contract: an unconfined tracer returns 0 before the class is looked at.
carrier P12 unix_fs_perm follows — contract: PATH_SOCK_COND is always set, and a path without a dentry returns zero.
carrier P12 aa_profile_af_sk_perm follows — contract: it is aa_profile_af_perm for the socket.
carrier P12 profile_remote_perm follows — contract: it is aa_profile_af_sk_perm for the request.
carrier P12 profile_create_perm follows — contract: the older network class is asked when unix is not mediated.
carrier P12 aa_profile_capget follows — contract: the allow set of the rules is returned when the class is not mediated.
carrier P12 profile_query_cb follows — contract: return without change when not mediated, and null permissions accumulated when nothing matches.
carrier P12 profile_bind_perm follows — contract: a file-system address returns zero under a mediated unix class.
carrier P12 profile_sk_perm follows — contract: the older network class is asked when unix is not mediated.
carrier P12 profile_accept_perm follows — contract: the older network class is asked when unix is not mediated.
carrier P12 profile_listen_perm follows — contract: the older network class is asked when unix is not mediated.
carrier P12 profile_opt_perm follows — contract: the older network class is asked when unix is not mediated.
carrier P12 profile_peer_perm follows — contract: the older network class is asked when unix is not mediated.
carrier P12 inet_label_sock_perm follows — Q: ignored by every profile gives zero, and one denying profile without rules gives an error.
carrier P12 aa_inet_sock_perm follows — Q: the same, for a socket that is not the kernel's.
carrier P12 aa_inet_msg_perm follows — Q: the same, for a socket that is not the kernel's.
carrier P12 aa_inet_opt_perm follows — Q: the same, for a socket that is not the kernel's.
carrier P12 aa_inet_accept_perm follows — contract: the mapping error can come back for a class that no profile mediates, by the description.
carrier P12 aa_inet_bind_perm follows — Q: the same as for the socket check, with the bind permission.
carrier P12 aa_inet_listen_perm follows — Q: the same as for the socket check, with the listen permission.
carrier P12 aa_inet_connect_perm follows — contract: -EINVAL for a short address comes before the test on the class.
carrier P12 aa_inet_file_perm follows — contract: peer bits are asked of nobody when there is no peer address.
carrier P13 apparmor_init follows — contract: success registers the hooks of the table, and a failure registers none.
carrier P14 verify_dfa follows — contract: the conditions are those listed, and none is about the row of the trap state.
carrier P14 aa_dfa_match follows — contract: a run of the machine over the bytes up to the null one, from an allowed start state.
carrier P14 aa_dfa_next follows — contract: one transition on one byte, with no test for the trap state.
carrier P14 compute_fperms follows — contract: both entries of every state are filled, state 0 included, and get getattr.
carrier P14 aa_dfa_match_len follows — contract: exactly len bytes are fed, null ones included.
carrier P14 compute_perms follows — contract: every entry except state 0 is filled.
carrier P14 compute_xmatch_perms follows — contract: every entry except state 0 is filled.
carrier P14 aa_dfa_match_until follows — contract: a trap start returns at once without a position, else the match stops at an accept entry.
carrier P14 aa_dfa_matchn_until follows — contract: the same over up to n bytes.
carrier P14 leftmatch_fb follows — contract: a trap start gives state and count 0, else the final state is that of the whole string.
carrier P14 aa_dfa_leftmatch follows — contract: it is the result of leftmatch_fb.
carrier P14 aa_dfa_match_be16 follows — input: the value is given by its two bytes, the higher one first.
carrier P14 aa_dfa_null_transition follows — contract: aa_dfa_next on the zero character.
carrier P14 aa_dfa_outofband_transition follows — contract: one transition on the code outside the bytes, fed by the matching code.
carrier P15 verify_dfa follows — pre: the table headers have passed, which is the assumption of the entry.
carrier P15 unpack_pdb follows — contract: start states not below the base table's length fail.
carrier P15 aa_dfa_unpack follows — contract: verify_dfa runs only when DFA_FLAG_VERIFY_STATES is set.
carrier P15 verify_table_headers follows — Q: with the states verified too, every state and byte has a next state.
carrier P15 verify_dfa_accept_index follows — contract: each index, and the next one under the owner flag, is below the table size.
carrier P18 build_pivotroot follows — contract: the new name, a null transition and the old name, each a string without a null byte.
carrier P18 profile_path_link follows — contract: the link name, a null transition and the target name.
carrier P18 profile_onexec follows — contract: the name of the executable, then the null transition before the label.
carrier P18 match_addr follows — contract: the bytes of an abstract address include its leading null, and a null transition follows.
carrier P18 do_match_mnt follows — contract: the parts are matched with null transitions between them, and flags are fed as position plus one.
carrier P18 match_component follows — contract: colon, name, colon and hname in sequence, and nothing excludes a colon from the name.
carrier P18 aa_xattrs_match follows — contract: a null transition and the value bytes, the machine moving out of band after each attribute.
carrier P18 label_compound_match follows — contract: the separator //& and the component for each later visible profile.
carrier P19 unpack_dfa follows — contract: the flag for the states is added only when paranoid load is set.
carrier P19 aa_unpack follows — contract: each profile that verify_profile accepts is on the list, with its machines as they are.
carrier P19 verify_profile follows — contract: accept indexes and permissions are checked, not transitions.
carrier P19 aa_replace_profiles follows — contract: the load installs what the unpacking gave, whose machine need not have been verified.
carrier P20 aa_replace_profiles follows — contract: on success every profile of the set is live, on failure the list is as it was.
carrier P21 aa_may_manage_policy follows — contract: 0 needs aa_policy_admin_capable, the lock clear and the opener's privilege.
carrier P21 aa_policy_admin_capable follows — contract: true needs the view, the capability and no lock.
carrier P21 aa_current_policy_admin_capable follows — contract: it is the test above for the current task.
carrier P21 policy_update follows — contract: the refusal of aa_may_manage_policy is returned and nothing changes.
carrier P21 profile_load follows — contract: it is policy_update with the mask for a load.
carrier P21 profile_replace follows — contract: it is policy_update with the mask for a replacement.
carrier P21 profile_remove follows — contract: the check for a removal comes before the data is read.
carrier P21 ns_mkdir_op follows — contract: the error of the management check is returned first.
carrier P21 ns_rmdir_op follows — contract: the error of the management check is returned first.
carrier P22 __lookup_parent follows — contract: NULL as soon as an ancestor is not found.
carrier P22 __list_lookup_parent follows — contract: the first other new profile whose name is the prefix, NULL for a top-level name.
carrier P22 __create_missing_ancestors follows — contract: a null profile is allocated for each missing component.
carrier P22 aa_replace_profiles follows — contract: missing ancestors are created, so a parent that is nowhere does not fail the load.
carrier P23 replacement_allowed follows — pre: the immutable flag is on unconfined profiles of namespaces only, as alloc_unconfined sets it.
carrier P23 __lookup_replace follows — contract: the profile found is given with the error of replacement_allowed.
carrier P23 aa_replace_profiles follows — contract: an immutable profile in the way fails the load.
carrier P24 __replace_profile follows — row: the entry lists children, parent, label, files and list position, and no granted access, so no relation is supported.
carrier P24 aa_file_perm follows — contract: nothing denied and a cached label give 0 whatever the rules are now.
carrier P25 aa_get_newest_label follows — contract: a stale label leads to the one its proxy holds, which for a removed profile is the unconfined one.
carrier P25 aa_get_newest_profile follows — contract: the profile of the newest version of its label.
carrier P25 aa_get_newest_label_condref follows — contract: the same label, with the flag set when it was stale.
carrier P25 aa_get_newest_cred_label follows — contract: aa_get_newest_label of the label of the credential.
carrier P25 aa_get_newest_cred_label_condref follows — contract: the same, with the flag set when the label was stale.
carrier P25 aa_get_current_label follows — contract: the newest version of the label of the current credential.
carrier P25 aa_get_task_label follows — contract: the newest version of the label of the given task.
carrier P25 __begin_cred_crit_section follows — contract: the newest version when stale, with the flag.
carrier P25 __begin_current_label_crit_section follows — contract: the same for the current credential.
carrier P25 begin_current_label_crit_section follows — contract: the same, and the replacement is queued when the flag is set.
carrier P25 aa_replace_stale_label_tw_func follows — contract: the task gets the newest version, or keeps its label when the replacement fails.
carrier P25 apparmor_cred_prepare follows — contract: the new credential holds the newest version of the old label.
carrier P25 apparmor_cred_transfer follows — contract: the new credential holds the newest version of the old label.
carrier P25 apparmor_current_getlsmprop_subj follows — contract: the property holds the current label of the critical section.
carrier P25 apparmor_task_getlsmprop_obj follows — contract: the property holds what aa_get_task_label gives.
carrier P25 __aa_proxy_redirect follows — contract: the proxy of the original label points to the new one.
carrier P25 aa_label_replace follows — contract: both ways the old label is redirected to the new one.
carrier P25 __proxy_share follows — contract: the shared proxy points to the new label, which is then its own newest version.
carrier P25 __label_remove follows — Q: it is asked only where a replacement label is given.
carrier P25 aa_label_remove follows — contract: the proxy is redirected to the unconfined label of the label's namespace.
carrier P26 aa_get_profile_not0 follows — contract: NULL when the count is zero.
carrier P26 aa_get_profile_rcu follows — pre: the loop ends, which is the assumption of the entry.
carrier P26 aa_find_child follows — contract: the lookup is repeated until a reference is taken or nothing is found.
carrier P26 aa_lookupn_profile follows — contract: the lookup is retried while a count is zero, then the unconfined profile for a prefix of its name.
carrier P26 __aa_get_label follows — contract: the count is raised only when it is not zero, else null.
carrier P26 aa_get_label_rcu follows — pre: a live label or null appears in the slot, which is the assumption of the entry.
carrier P26 __vec_find follows — contract: null when the count of the equal node is zero.
carrier P26 vec_find follows — contract: __vec_find under the read lock.
carrier P26 __label_find follows — contract: __vec_find for the members of the label.
carrier P26 __label_find_merge follows — contract: the node equal to the merge, null when its count is zero.
carrier P26 labelset_next_stale follows — contract: the first stale label for which a reference can be taken.
carrier P26 aa_label_find_merge follows — contract: the lookup above for the newest versions.
carrier P26 aa_label_kref follows — Q: relative to A5, a label with a namespace is freed only after a grace period.
carrier P26 aa_secid_to_label follows — contract: the entry of the table is given without a reference or a look at the count.
carrier P26 __lookupn_profile follows — contract: the matching profile without a reference.
carrier P26 __lookup_profile follows — contract: the matching profile without a reference.
carrier P26 __find_child follows — contract: the matching profile without a reference.
carrier P26 __strn_find_child follows — contract: the matching profile without a reference.
carrier P26 __policy_find follows — contract: the first matching object without a reference.
carrier P26 __policy_strn_find follows — contract: the first matching object without a reference.
carrier P27 __aa_create_ns follows — pre: the name is not on the parent's list, which is the assumption, and a namespace off the list can still hold it.
carrier P27 __aa_find_or_create_ns follows — contract: EEXIST when the name is on the list, else the creation.
carrier P27 aa_prepare_ns follows — contract: the namespace on the list is given, else one is created.
carrier P27 __label_insert follows — contract: an equal label is given or replaced, and a node is added only when there is none.
carrier P27 aa_label_insert follows — contract: a lookup for a label that is not stale, then the insertion without replacement.
carrier P27 vec_create_and_insert_label follows — contract: the label of a single profile as it is, else the insertion.
carrier P27 aa_vec_find_or_create_label follows — pre: the vector is not empty and has no duplicates, which are assumptions of the entry.
carrier P27 aa_replace_profiles follows — contract: the old profile that shares the name is replaced.
carrier P27 __aa_new_learning_profile follows — contract: an existing child of the name is returned, before the allocation and after it.
carrier P27 aa_new_learning_profile follows — contract: the function above under the lock.
carrier P27 profile_cmp follows — input: whether the two share the pointer to their name is a part of the input, as the entry tests it.
carrier P28 aa_ns_visible follows — contract: the same namespace, or a descendant when sub-namespaces are shown.
carrier P28 aa_policy_view_capable follows — contract: root, visibility from the label's view, and the user namespace test.
carrier P28 aa_current_policy_view_capable follows — contract: it is the test above for the current label.
carrier P28 profiles_open follows — contract: -EACCES when the view test fails.
carrier P28 p_start follows — contract: the walk begins at the current task's namespace and stays under it.
carrier P28 aa_label_acntsxprint follows — contract: it is aa_label_asxprint with a counted string.
carrier P28 rawdata_open follows — contract: the view test is made, and the entry relates no namespace to that of the data.
carrier P28 policy_get_link follows — contract: the walk continues at the current namespace's directory.
carrier P28 aa_label_asxprint follows — contract: it is the print of aa_label_snxprint in an allocated buffer.
carrier P28 aa_lookupn_ns follows — contract: the lookup relative to the view, with a reference only when one is left.
carrier P28 aa_getprocattr follows — contract: -EACCES when the label's namespace is not visible from the current one.
carrier P28 aa_label_snxprint follows — contract: with the absolute-root option and flag the view is that of the root namespace.
carrier P29 aa_remove_profiles follows — contract: a named namespace is looked up relative to the base one.
carrier P29 aa_replace_profiles follows — contract: the target is the base namespace or a child found or created under it.
carrier P29 __aa_lookupn_ns follows — contract: each component is looked up in the sub_ns list of the last one found.
carrier P29 aa_policy_admin_capable follows — contract: it needs the view test, which looks for the namespace at or below the label's.
carrier P29 aa_current_policy_admin_capable follows — contract: it is the test above for the current label.
carrier P29 aa_may_manage_policy follows — contract: 0 needs the admin test for the namespace given, or the label's own.
carrier P29 ns_mkdir_op follows — contract: the check takes the label and a mask, and the namespace changed is that of the inode.
carrier P29 ns_rmdir_op follows — contract: the check is as in ns_mkdir_op, and the namespace changed is that of the inode.
carrier P29 policy_update follows — contract: the check is made with the mask, and the entry does not name the namespace it is asked about.
carrier P29 profile_load follows — contract: the namespace comes from the inode of the file.
carrier P29 profile_replace follows — contract: the namespace comes from the inode of the file.
carrier P29 profile_remove follows — contract: the namespace comes from the inode of the file.
carrier P30 __aa_remove_ns follows — contract: the namespace and all below it are emptied.
carrier P30 destroy_ns follows — contract: all profiles and all sub-namespaces are removed.
carrier P30 aa_remove_profiles follows — contract: a name without a profile part removes a whole namespace.
carrier P30 aa_replace_profiles follows — contract: a set names one namespace, which is locked and changed.
carrier P30 __aa_labelset_update_subtree follows — contract: the stale labels of the namespace and of all below it are replaced.
carrier P31 __aa_create_ns follows — contract: the namespace is made by alloc_ns, with its unconfined profile.
carrier P31 __aa_find_or_create_ns follows — contract: nothing changes, or a namespace is made as above.
carrier P31 aa_prepare_ns follows — contract: nothing changes, or a namespace is made as above.
carrier P31 alloc_ns follows — contract: the unconfined profile is allocated with the namespace, or NULL is returned.
carrier P31 __aa_remove_ns follows — contract: a namespace that is still referenced keeps its unconfined profile, which is freed with it only.
carrier P32 aa_ns_name follows — contract: empty for the same, the suffix when visible, the hidden name otherwise.
carrier P32 aa_profile_snxprint follows — contract: the name of the namespace is that of aa_ns_name, or left out.
carrier P32 aa_label_snxprint follows — contract: the view of the root under the option and the flag shows names to any viewer.
carrier P32 aa_label_asxprint follows — contract: the same print in an allocated buffer.
carrier P32 aa_label_acntsxprint follows — contract: the same print in a counted string.
carrier P32 aa_label_seq_xprint follows — pre: the kept name can be used only under the conditions of use_label_hname.
carrier P32 aa_label_xaudit follows — Q: the reader of a log is any viewer, which is the leak that the intent notes.
carrier P32 aa_label_xprintk follows — Q: the reader of a log is any viewer.
carrier P32 aa_label_printk follows — contract: the view is the current namespace with sub-namespaces shown.
carrier P32 seq_show_profile follows — contract: the print is relative to the root namespace kept in the seq file.
carrier P32 aa_getprocattr follows — contract: the print is relative to the current namespace.
carrier P32 audit_pre follows — contract: the namespace of a single profile is written unless it is the root one.
carrier P32 audit_cb follows — input: which of the five callbacks it is, with the fields that each one appends.
carrier P32 audit_policy follows — contract: the callback appends the namespace name when present, and the error is given back.
carrier P32 audit_iface follows — contract: the record of the status type holds the namespace name when one is given.
carrier P32 seq_ns_name_show follows — contract: the base name of the label's own namespace is printed.
carrier P32 apparmor_label_to_secctx follows — contract: the label is printed relative to the root namespace.
carrier P32 apparmor_lsmprop_to_secctx follows — contract: it is the function above for the label of the property.
carrier P32 apparmor_secid_to_secctx follows — contract: it is the function above for the label of the identifier, and -EINVAL without one.
carrier P32 apparmor_socket_getpeersec_stream follows — contract: the text is relative to the current label's namespace.
carrier P32 audit_ptrace_cb follows — pre: the peer is set, which is the assumption of the entry.
carrier P32 audit_net_cb follows — contract: the peer label is written relative to the subject label's namespace, and the flags are left open.
carrier P32 file_audit_cb follows — contract: the target is the peer label from the subject's namespace, or the name.
carrier P32 audit_uring_cb follows — contract: the target label is printed relative to the subject label's namespace.
carrier P32 audit_signal_cb follows — row: the entry appends the peer label and names no view, so whose names are shown can not be told.
carrier P33 aa_vec_unique follows — contract: sorted, with duplicates removed and counted.
carrier P33 unique follows — pre: the vector is sorted, which is the assumption of the entry.
carrier P33 label_merge_insert follows — contract: the merge of the newest versions, without duplicates.
carrier P33 aa_label_next_in_merge follows — contract: the smaller of the two heads, both advancing on equality.
carrier P33 __label_update follows — contract: the newest version of each profile, deduplicated.
carrier P33 aa_label_strn_parse follows — contract: the vector is sorted and deduplicated.
carrier P34 aa_update_label_name follows — contract: the hname is written for a label in the tree that has none.
carrier P34 __label_remove follows — contract: stale and out of the tree, and nothing else but its proxy.
carrier P34 aa_label_remove follows — contract: the removal above, with the unconfined label.
carrier P34 __aa_proxy_redirect follows — contract: only the proxy, the stale flag and the counts change.
carrier P34 __label_replace follows — contract: the new label gathers the flags of its profiles, which a label of the store already has.
carrier P34 __proxy_share follows — contract: proxies and the stale flag of the old label change, and no member.
carrier P34 aa_label_replace follows — contract: the old label, and a third equal one whose place is taken, become stale, and no member changes.
carrier P35 accum_label_info follows — contract: the unconfined bit is cleared by any profile that is not unconfined.
carrier P36 profile_cmp follows — contract: strcmp of the hnames after the namespaces.
carrier P36 ns_cmp follows — contract: the levels, then strcmp of the hnames.
carrier P36 aa_vec_unique follows — contract: the order is that of profile_cmp.
carrier P36 label_merge_insert follows — contract: the merge is in the order of profile_cmp.
carrier P38 aa_current_raw_label follows — row: the entry reads the credential only, and says nothing of the other labels of the context.
carrier P39 aa_change_profile follows — contract: a stacking request merges label and target, and otherwise what an out-of-scope profile gives is not said.
carrier P39 handle_onexec follows — contract: out-of-scope profiles go through profile_transition, in a stacking request too.
carrier P40 aa_replace_current_label follows — contract: the credential committed is that of the current task.
carrier P40 destroy_ns follows — Q: it is read of the tasks after they go where their labels lead, over the reachable states of the system.
carrier P40 __aa_remove_ns follows — contract: the contents are destroyed with destroy_ns, the redirection to the parent included.
carrier P40 aa_labelset_destroy follows — contract: labels outside the root namespace are replaced by the parent's unconfined label.
carrier P41 aa_change_profile follows — contract: the audit of a complain profile lets its refusal through, and a learning profile skips the check.
carrier P41 change_profile_perms_wrapper follows — contract: the audit result is returned, which is 0 in complain mode.
carrier P41 profile_onexec follows — contract: the audit of files gives 0 in complain mode without the permission.
carrier P42 aa_change_profile follows — row: no entry keeps the namespaces that a task has left, so no relation is supported.
carrier P42 destroy_ns follows — Q: it is the invariant of the system after the task follows its label back to the parent.
carrier P42 __aa_remove_ns follows — contract: the redirection of the unconfined label is that of destroy_ns.
carrier P42 aa_labelset_destroy follows — contract: the replacement label is the unconfined one of the parent namespace.
carrier P43 aa_restore_previous_label follows — contract: -EACCES when the token differs, else the saved label.
carrier P43 aa_set_current_hat follows — contract: with a saved label the token must be the stored one.
carrier P43 aa_change_hat follows — contract: every change of a task in a hat goes through one of the two functions above.
carrier P43 aa_set_current_onexec follows — contract: the stack flag is stored as the token.
carrier P44 apparmor_bprm_creds_for_exec follows — contract: profile_transition is built across every profile, within the no-new-privs bound.
carrier P44 handle_onexec follows — contract: each profile gives its part, in scope or not.
carrier P44 change_hat follows — contract: build_change_hat for profiles in scope, the others kept.
carrier P44 aa_pivotroot follows — contract: the target is built from the newest label of each profile.
carrier P44 apparmor_sb_pivotroot follows — contract: it is aa_pivotroot for a label that is not unconfined.
carrier P44 aa_change_profile follows — row: the entry does not say what an out-of-scope profile gives to the label built, and the loss it allows is the row of P39.
carrier P45 aa_get_current_ns follows — row: the entry takes the namespace of the label and does not say which member gives it.
carrier P46 apparmor_bprm_committed_creds follows — contract: the transitional state of the task is cleared.
carrier P46 aa_clear_task_ctx_trans follows — contract: previous and onexec become NULL and the token 0.
carrier P46 aa_replace_current_label follows — contract: the state is cleared only for an unconfined label or another namespace.
carrier P46 aa_change_profile follows — contract: a change within a namespace goes through the function above.
carrier P47 aa_may_signal follows — Q: it is about the result of the call and the policy of the state, not the invariant on the state after.
carrier P47 apparmor_unix_may_send follows — contract: a path given for one of the sockets takes the place of the match of labels.
carrier P47 unix_connect_perm follows — contract: the reverse check is made only when the peer is not bound to a path.
carrier P47 apparmor_unix_stream_connect follows — contract: the result is that of unix_connect_perm, and the new socket gets the listener's label.
carrier P47 aa_unix_file_perm follows — contract: for a socket bound to a path nothing beyond the local request is checked.
carrier P48 apparmor_file_receive follows — row: the entry checks the receiver for the file and names no other subject of a channel.
carrier P51 __file_is_delegated follows — row: the entry says only that the label is unconfined, and nothing of who opened the file.
carrier P54 aa_inherit_files follows — contract: a handle that aa_file_perm lets through is kept, one opened by an unconfined task included.
carrier P54 revalidate_tty follows — contract: the first open file is checked with aa_file_perm, and a failure detaches the terminal.
carrier P54 apparmor_bprm_committing_creds follows — contract: nothing is done when the labels share a proxy or the new one is unconfined.
carrier P54 apparmor_file_receive follows — contract: an unconfined label of the file gives 0, and a refusal is an error without a null device.
carrier P55 apparmor_path_rename follows — row: the entry checks the two names and says nothing of open handles.
carrier P65 __label_remove follows — row: the entry names neither the identifier nor the table, so nothing can be told of the mapping.
carrier P65 aa_label_destroy follows — contract: the label's own identifier is freed and no other, from a state that the system reaches.
carrier P65 aa_free_secid follows — contract: the entry at the index is erased, and no label is touched.
carrier P65 aa_secid_to_label follows — contract: what is stored is given; the note says that the result rests on the states of the system, not on a test of the entry.
carrier P67 apparmor_secmark_init follows — contract: the identifier is stored in the mark and the label reference is dropped.
carrier - aa_put_profile follows — contract: one reference is dropped, or nothing for NULL, by a caller who holds it.
carrier - aa_get_label follows — contract: the count is raised by one, or nothing for null, and the pointer comes back.
carrier - aa_put_label follows — contract: one reference is dropped by a caller who holds it, or nothing for NULL.
carrier - aa_label_merge follows — contract: the newest version of one label, a label equal to the merge, or a new one inserted; null without memory.
carrier - aa_alloc_secid follows — contract: a free index from 2 to INT_MAX is given to the label and to the table, or an error changes nothing.
Observation: the `implies` rows of P4 (`aa_do_perms`, `aa_audit`, `aa_audit_file` and those built on them) are about the audit mode in effect; that a module audit mode can silence a profile in audit mode is told by the row of `aa_apply_modes_to_perms` alone. `README.md` says so in its notes for step 3.
Observation: `AUDIT_MODE` has no row; its entry only chooses the audit mode in effect, by the same function that the contract of `aa_apply_modes_to_perms` uses, and logs nothing itself.
Observation: `apparmor_nf_unregister` removes netfilter hooks and is `opaque`; P13 is about the hooks of the security module framework, so it is no carrier.
Observation: `aa_path_name` and `d_namespace_path`, on which every path check rests, are `opaque`.
Observation: these theorems graded `[thm]` hold by unfolding a definition, or nearly: `total_count`, `oddity_count`, `committed_implies_p46`, `clear_ctx_implies_p46`, `admin_capable_implies_p21`, `current_admin_implies_p21`, `condperms_implies_p10`, `str_perms_implies_p10`, `subj_cached_implies_p9`, `policy_link_implies_p28`, `alloc_ns_implies_p31`, `compute_perms_implies_p14`, `compute_xmatch_implies_p14`, `get_profile_not0_implies_p26`, `destroy_frees_identifier`, `path_perm_implies_p7`, `audit_resource_implies_p4`.
Observation: several rows are one theorem given again by `exact` for a key with the same contract (among them the mounts of P7 and P8, the lookups of P26, the credentials of P25): each types against the contract of its own key.
