import AppArmor.Contracts.All

/-!
# Oddities

Every oddity of the outline, labelled by the function it concerns, with
the text of the outline. Step 3 decides which are defects. Where the model
can state the oddity against a contract or a section property, a
`[thm]`-graded statement follows the list (section *Formal readings*).

The classification `kind` is Author B's reading, for triage only:
* `bounds`   — missing range / overflow / length check;
* `refcount` — reference or memory ownership irregularity;
* `logic`    — behaviour differing from the stated intent or a sibling;
* `locking`  — lock or RCU discipline irregularity;
* `unused`   — dead parameter or dead code;
* `style`    — cosmetic (format, naming, duplicated declaration).
-/

namespace AppArmor.Odd

inductive Kind where
  | bounds | refcount | logic | locking | unused | style
  deriving DecidableEq, Repr

structure Oddity where
  fn : String
  kind : Kind
  note : String

open Kind

def oddities : List Oddity := [
  ⟨"aa_map_resource", bounds, "resource.c:85: indexes the rlim_map table with the caller-supplied resource number without any range check"⟩,
  ⟨"profile_setrlimit", bounds, "resource.c:95: shifts 1 left by the resource number as an int without checking the resource is smaller than the width of the mask"⟩,
  ⟨"__aa_transition_rlimits", locking, "resource.c:174: writes the current task's rlimit array without taking the task lock that guards rlimit updates; resource.c:202: the return value of update_rlimit_cpu is discarded"⟩,
  ⟨"aa_replace_stale_label_tw_func", logic, "task.c:103: the return value of aa_replace_current_label (which can be -EBUSY or -ENOMEM) is ignored and the pending flag was already cleared at line 98"⟩,
  ⟨"aa_set_current_onexec", logic, "task.c:132: stores the boolean stack argument into the token field, which aa_set_current_hat and aa_restore_previous_label use to hold a 64-bit hat token"⟩,
  ⟨"aa_set_current_hat", logic, "task.c:153: the NULL-label check is placed after prepare_creds, so the new creds are allocated before it"⟩,
  ⟨"get_current_exe_path", logic, "task.c:331: the buffer size parameter is not used; task.c:344: any aa_path_name failure is reported as -ENOMEM"⟩,
  ⟨"aa_perm_mask_to_str", bounds, "lib.c:318: writes the terminator unconditionally, so a buffer size of 0 would still be written to"⟩,
  ⟨"__aafs_setup_d_inode", bounds, "apparmorfs.c:292: dereferences dir for its superblock before the NULL check at line 294"⟩,
  ⟨"aafs_create", refcount, "apparmorfs.c:365: the data pointer is stored in the inode private field before the reference on it is taken at line 371"⟩,
  ⟨"aafs_remove", refcount, "apparmorfs.c:430: a non-empty directory is only warned about and not removed, but the mount pin is still released at line 441"⟩,
  ⟨"decompress_zstd", bounds, "apparmorfs.c:508: the decompressed length is checked only for an error code, not compared with the expected destination length"⟩,
  ⟨"aa_get_data_from_compressed", bounds, "apparmorfs.c:566: the frame content size taken from user-supplied header is passed directly as allocation size without upper bound"⟩,
  ⟨"policy_update", logic, "apparmorfs.c:674: passes the size after header skipping, which is the compressed size when compressed"⟩,
  ⟨"profile_load", bounds, "apparmorfs.c:691: stores the ssize_t result of policy_update in an int"⟩,
  ⟨"profile_replace", bounds, "apparmorfs.c:709: stores the ssize_t result of policy_update in an int"⟩,
  ⟨"profile_remove", bounds, "apparmorfs.c:745: adds 1 to the user-supplied size for the allocation without checking for wraparound"⟩,
  ⟨"ns_revision_read", bounds, "apparmorfs.c:804: the sum of position and size is computed without overflow check"⟩,
  ⟨"profile_query_cb", bounds, "apparmorfs.c:869: reads the first match byte and at line 872 subtracts 1 from the match length without checking it is non-zero"⟩,
  ⟨"query_label", bounds, "apparmorfs.c:1048: the match length can be zero when the label name fills all but one byte, and profile_query_cb then reads the first match byte"⟩,
  ⟨"seq_profile_attach_show", bounds, "apparmorfs.c:1366: dereferences the xmatch pointer without a NULL check"⟩,
  ⟨"seq_ns_stacked_show", logic, "apparmorfs.c:1422: uses the current task's label and ignores the namespace associated with the file"⟩,
  ⟨"__aa_fs_create_rawdata", refcount, "apparmorfs.c:1695: returns without freeing the allocated name"⟩,
  ⟨"ns_mkdir_op", refcount, "apparmorfs.c:2102: the parent obtained at line 2101 is used without a NULL check; apparmorfs.c:2121: when namespace creation fails after __aafs_setup_d_inode succeeded, the instantiated dentry and its extra dget from line 316 are left in place"⟩,
  ⟨"ns_rmdir_op", locking, "apparmorfs.c:2157: both the directory and the victim inode locks are released while the namespace is looked up and removed and are reacquired at lines 2174-2175"⟩,
  ⟨"__aafs_profile_mkdir", refcount, "apparmorfs.c:2080: on failure the profiles directory created at line 2012 for the parent profile is left in place while only the profile's own dentries are removed"⟩,
  ⟨"gen_symlink_name", bounds, "apparmorfs.c:1826: the size is computed in an int from the depth and two string lengths without overflow check"⟩,
  ⟨"aa_mk_null_file", refcount, "apparmorfs.c:2858: simple_done_creating is called with the dentry value even on the path where simple_start_creating returned an ERR_PTR at line 2838; apparmorfs.c:2843: on inode allocation failure the dentry created is finished without being instantiated"⟩,
  ⟨"aa_create_aafs", logic, "apparmorfs.c:2936: the .load, .replace and .remove files are created with mode 0666; apparmorfs.c:2987: the error path calls aa_destroy_aafs which only removes the entry tree, not the files created at lines 2936-2958, the policy symlink or the apparmorfs mount"⟩,
  ⟨"aa_lookup_perms", bounds, "include/policy.h:159: reads the DFA accept table before testing at line 161 whether the permission table exists; include/policy.h:164: the index read from the accept table is not compared with the size field of the policy database before indexing the permission table; include/policy.h:162: returns a pointer to the shared writable default_perms object."⟩,
  ⟨"profile_mediates", bounds, "include/policy.h:370: passes the class to label_mediates, which shifts a 64-bit one by the class number with no range check (the class is an unsigned char that may exceed 63)."⟩,
  ⟨"RULE_MEDIATES", logic, "include/policy.h:334: only classes up to the last known class read the start table; larger class numbers fall through to a DFA match from the class-0 start state, unlike profile_mediates_safe which returns false for them."⟩,
  ⟨"aa_perms_accum_raw", logic, "include/perms.h:119: subtree is combined with or here while aa_perms_accum at line 146 combines it with and; include/perms.h:111: allow, quiet and hide are combined with and despite the comment describing accumulation; include/perms.h:211-212: the same names are also declared as non-static external functions after the static inline definitions."⟩,
  ⟨"compute_fperms", bounds, "policy_compat.c:164: the size output is twice the state count computed in 32-bit unsigned arithmetic with no overflow check (the allocation at line 161 uses the same product)."⟩,
  ⟨"compute_xmatch_perms", bounds, "policy_compat.c:183: the unsigned 32-bit table length is stored into a signed int state count."⟩,
  ⟨"remap_dfa_accept", bounds, "policy_compat.c:291: the DFA is dereferenced to read the state count before the NULL check at line 293; policy_compat.c:296: state times factor is computed without overflow check."⟩,
  ⟨"dfa_map_xindex", logic, "policy_compat.c:33-34: bit 0x80 and an old index of 1 both set the same unconfined flag."⟩,
  ⟨"aa_setprocattr_changehat", bounds, "procattr.c:128: names beyond the sixteenth are silently ignored; procattr.c:129: strlen is applied to each name relying on a terminator at or before the end of the buffer."⟩,
  ⟨"aa_getprocattr", bounds, "procattr.c:45: a negative length from the first print is only checked with AA_BUG before being used in the allocation size at line 47."⟩,
  ⟨"map_signal_num", bounds, "ipc.c:27-28: a negative signal number passes the comparison with the mapped-signal limit and is used as an index into sig_map."⟩,
  ⟨"audit_signal_cb", style, "ipc.c:66: the 'signal=unknown' field is formatted without the leading space used for the other fields."⟩,
  ⟨"common_perm_cond", bounds, "lsm.c:248-253: the backing inode is dereferenced to build the condition with no NULL check and before the path_mediated_fs test at line 255, whereas common_perm_rm at line 296 checks for a NULL inode."⟩,
  ⟨"apparmor_file_open", logic, "lsm.c:502: the file context's allow field is set to the requested permissions regardless of the error returned by aa_path_perm at line 498."⟩,
  ⟨"profile_uring", unused, "lsm.c:628: the capability parameter is never used in the body."⟩,
  ⟨"apparmor_getprocattr", logic, "lsm.c:837-840: a recognised 'prev' or 'exec' name with no label stored falls through to the -EINVAL branch rather than keeping -ENOENT."⟩,
  ⟨"do_setattr", bounds, "lsm.c:881: the argument size is computed from the original size, so when the input already ends in NUL the terminator is counted; lsm.c:873: strim may have advanced the start, which is included in the subtraction only through the pointer difference."⟩,
  ⟨"apparmor_task_getlsmprop_obj", refcount, "lsm.c:1002-1003: the label pointer is stored in the property and then the only reference taken at line 1000 is dropped."⟩,
  ⟨"apparmor_current_getlsmprop_subj", refcount, "lsm.c:993-994: the label pointer is stored in the property and the critical section is ended, dropping any reference taken for a stale label."⟩,
  ⟨"unix_connect_peers", locking, "lsm.c:1159-1161: the peer-last-update pointer of the second context is neither put nor updated, while that of the first context is at lines 1170-1174; lsm.c:1165-1175: locking calls are commented out."⟩,
  ⟨"apparmor_unix_stream_connect", refcount, "lsm.c:1209-1211: the new sock context's label is overwritten without putting the label stored there by apparmor_sk_alloc_security."⟩,
  ⟨"apparmor_inet_conn_request", bounds, "lsm.c:1717: the context label is passed to apparmor_secmark_check without the NULL test done at lsm.c:1696 in apparmor_socket_sock_rcv_skb."⟩,
  ⟨"apparmor_ip_postroute", bounds, "lsm.c:1743: the context label is passed to apparmor_secmark_check without a NULL test."⟩,
  ⟨"param_set_aauint", logic, "lsm.c:2079: the global path maximum is adjusted and logged even when param_set_uint at line 2078 returned an error; it adjusts aa_g_path_max directly rather than the parameter's argument."⟩,
  ⟨"param_set_aaintbool", logic, "lsm.c:2095-2102: unlike the other setters, does not test apparmor_enabled."⟩,
  ⟨"param_get_aaintbool", logic, "lsm.c:2121-2132: performs no enabled or policy-view capability check, unlike the other getters."⟩,
  ⟨"param_set_aacompressionlevel", logic, "lsm.c:2146: the level is clamped and logged even if param_set_int at line 2144 failed."⟩,
  ⟨"aa_get_buffer", bounds, "lsm.c:2300-2302: when the buffer count exceeds the reserve count the first list entry is taken without checking that the list is non-empty; lsm.c:2314: the reserve count is incremented with no upper bound."⟩,
  ⟨"destroy_buffers", refcount, "lsm.c:2383-2397: the global buffer count is not reset and the per-CPU lists are not emptied."⟩,
  ⟨"apparmor_dointvec", logic, "lsm.c:2443: the admin capability is required for reads as well as writes."⟩,
  ⟨"apparmor_init", refcount, "lsm.c:2602-2613: failures of sysctl registration or buffer allocation jump to the cleanup at line 2640 without freeing the root namespace allocated at line 2596 or unregistering the sysctls; lsm.c:2641: aa_destroy_aafs is called on init failure although aafs is created by a later initcall."⟩,
  ⟨"__label_insert", logic, "label.c:706: the call to __label_replace that performs the replacement sits inside AA_BUG, which per include/lib.h:67-71 expands to BUILD_BUG_ON_INVALID (expression not evaluated) when CONFIG_SECURITY_APPARMOR_DEBUG_ASSERTS is off, so in that configuration the existing node is not replaced and the label is returned with an extra reference without being placed in the tree"⟩,
  ⟨"aa_label_replace", unused, "label.c:867: the result of __label_remove is assigned and then overwritten at line 869 without being read"⟩,
  ⟨"__aa_proxy_redirect", locking, "label.c:81-84: lockdep asserts the label set rwlock while the rcu_dereference_protected condition names the namespace mutex"⟩,
  ⟨"aa_label_destroy", style, "label.c:348: the poison value is computed by adding one to a struct pointer cast of 97, so it is 97 plus the size of the proxy structure rather than 98"⟩,
  ⟨"label_merge_insert", locking, "label.c:1100-1134: the staleness of the input profiles is read and new is filled before the label set write lock is taken at line 1136, while the header comment says the function is used within that lock"⟩,
  ⟨"__labelset_update", logic, "label.c:2142-2150: if __label_update returns NULL (allocation failure) the stale label stays in the set and labelset_next_stale returns it again, so the loop repeats without a bound"⟩,
  ⟨"labelset_next_stale", style, "label.c:2035: each call rescans the tree from the first node"⟩,
  ⟨"aa_strneq", bounds, "include/lib.h:127: str at position len is read even when strncmp stopped early at a common NUL before len, which reads past the terminator of str"⟩,
  ⟨"basename", logic, "include/lib.h:217: strim is applied to a const char argument cast to writable, modifying the caller's string"⟩,
  ⟨"audit_pre", bounds, "audit.c:99: the audit type is used as an index into aa_audit_type without a bound check, unlike the class index at line 107"⟩,
  ⟨"aa_audit_perm_error", logic, "audit.c:180: if the label has no confined profile no message is emitted although ad fields are written"⟩,
  ⟨"update_sk_ctx", refcount, "af_unix.c:683-688: peer_lastupdate is overwritten with a new reference to plabel without putting the reference it previously held; af_unix.c:671: aa_label_merge is called with the context label read without a NULL check"⟩,
  ⟨"aa_unix_file_perm", locking, "af_unix.c:750: the socket path is copied under the state lock without path_get and used after unlock at line 758; af_unix.c:785: the peer context label is read directly rather than through rcu_dereference; af_unix.c:796: the reverse check for the peer uses the file credentials as the peer subject credentials"⟩,
  ⟨"profile_peer_perm", logic, "af_unix.c:410-415: when both a peer path and a local path are present only the peer path is checked"⟩,
  ⟨"match_addr", bounds, "af_unix.c:76: the length passed is the address length minus the family size computed in an unsigned type, which wraps for an address length smaller than that size"⟩,
  ⟨"aa_unix_accept_perm", unused, "af_unix.c:552: newsock is not used"⟩,
  ⟨"aa_unix_opt_perm", unused, "af_unix.c:586: level is not used"⟩,
  ⟨"build_aa_ext_struct", bounds, "policy_unpack_test.c:63-66: allocation results are only EXPECTed non-NULL and then dereferenced; policy_unpack_test.c:92: a 64-bit value is stored through a cast pointer at an unaligned offset; policy_unpack_test.c:99: only one byte of the blob size field is written"⟩,
  ⟨"policy_unpack_test_init", bounds, "policy_unpack_test.c:119: the fixture allocation is only EXPECTed non-NULL before being dereferenced at line 121"⟩,
  ⟨"policy_unpack_test_unpack_u16_chunk_basic", bounds, "policy_unpack_test.c:396: the extent end is moved past the allocated buffer"⟩,
  ⟨"ns_ls_double_unlock", locking, "label.c:829-835: unlike ns_ls_double_lock (label.c:818-820) the namespaces are not reordered, so when the lock side swapped them the interrupt state saved with one namespace's lock is restored when releasing the other namespace's lock"⟩,
  ⟨"aa_ploaddata_kref", unused, "policy_unpack.c:153: tests the result of container_of for NULL, which is computed from a non-NULL kref pointer"⟩,
  ⟨"aa_unpack_u16_chunk", logic, "policy_unpack.c:193-210: a zero-length chunk returns 0, the same value as failure, but with the read head advanced by two bytes and the chunk pointer set"⟩,
  ⟨"unpack_dfa", bounds, "policy_unpack.c:455-460: the padding is computed with the read head offset taken after the blob was consumed, and the blob size minus the padding (up to 7) is passed to aa_dfa_unpack without checking that the blob size is at least the padding"⟩,
  ⟨"unpack_xattrs", refcount, "policy_unpack.c:601-608: the xattr count is stored before the array is allocated and is not reset when the allocation or a string duplication fails, so the profile is left with a count larger than the number of filled entries"⟩,
  ⟨"unpack_tag_headers", logic, "policy_unpack.c:844: the success path returns true (1) from a function whose callers treat any non-zero value as an error (unpack_tags at line 875 goes to its failure path on success)"⟩,
  ⟨"unpack_tags", logic, "policy_unpack.c:874-877: because unpack_tag_headers returns 1 on success, a present tags struct always takes the failure path, destroying the tags and returning 1; unpack_pdb at line 983 only treats negative values as failure, so the load continues with the tags discarded and the read head reset to before the tags struct"⟩,
  ⟨"unpack_perms_table", refcount, "policy_unpack.c:961-962: on a parse failure after allocation the table is freed but the output pointer still holds the freed address (the caller unpack_pdb resets it at line 990); when the version or array read fails the output pointer is not written at all"⟩,
  ⟨"unpack_pdb", bounds, "policy_unpack.c:1043-1046: class start states are computed with aa_dfa_next on a DFA whose next/check tables were only bounds-checked by verify_dfa when the paranoid-load option is set; policy_unpack.c:1075-1079: when the transition table is not required, an unpack error is ignored and the read head is restored to before the table"⟩,
  ⟨"unpack_profile", bounds, "policy_unpack.c:1373-1384: a data key with no following blob is accepted, the blob size is 0 and kvmemdup is called on a NULL pointer with size 0; policy_unpack.c:1203-1204: the signal range check also applies when the optional 'kill' field is absent, relying on the default set at profile allocation"⟩,
  ⟨"verify_header", logic, "policy_unpack.c:1448-1460: when the header is optional and no version is present, the version left from the previous profile in the stream is reused"⟩,
  ⟨"verify_perms", logic, "policy_unpack.c:1552-1561: label indexes are checked against the transition table size, but the table is then destroyed or shrunk based only on exec (xindex) table indexes, so entries referenced only by a label index can be removed"⟩,
  ⟨"verify_profile", bounds, "policy_unpack.c:1581-1594: accept indexes are verified for the file and policy DFAs but not for the attachment (xmatch) DFA, whose permission table is only checked by verify_perms"⟩,
  ⟨"compress_loaddata", refcount, "policy_unpack.c:1717-1721: the data pointer of the object is passed as the destination, and compress_zstd sets it to NULL on failure (line 1696) while the original buffer address is held only in a local variable that is not restored or freed; policy_unpack.c:1665: data that does not compress to a smaller size makes compress_zstd return -EINVAL, which this function returns and aa_unpack treats as a load failure"⟩,
  ⟨"aa_unpack", refcount, "policy_unpack.c:1823-1837: on failure the namespace name allocated by verify_header into the output is not freed here and remains set for the caller"⟩,
  ⟨"verify_dfa", bounds, "match.c:154-236: accept and accept2 table values and the equivalence-class table are not checked here"⟩,
  ⟨"aa_dfa_unpack", bounds, "match.c:340-363: the header size read from the blob is only checked against the blob size, not against the size of the table-set header, so a header size smaller than the header lets table parsing start inside the header; match.c:429: the state contents (default, next, check bounds) are verified only when DFA_FLAG_VERIFY_STATES is passed"⟩,
  ⟨"aa_dfa_match_until", logic, "match.c:622-623: when the start state is DFA_NOMATCH the function returns without writing the return-position pointer, whereas aa_dfa_matchn_until sets it to NULL in that case"⟩,
  ⟨"aa_lookup_condperms", bounds, "file.c:197-199: the accept table is read before checking whether the permission table exists; file.c:182: the returned default permissions are a non-const global that callers receive by pointer"⟩,
  ⟨"aa_str_perms", bounds, "file.c:359: a caller comment states that aa_str_perms handles a NULL DFA, but the function passes the DFA to aa_dfa_match, which reads its tables without a NULL check"⟩,
  ⟨"revalidate_tty", locking, "file.c:689-699: aa_file_perm is called with the tty files spinlock held; the atomic flag is used only for the path buffer, and the socket-file branch does not receive it"⟩,
  ⟨"map_addr", logic, "af_inet.c:100-104: AA_BUG asserts the address is non-NULL, while the next statement handles a NULL address and map_sock_addr passes NULL at line 154"⟩,
  ⟨"profile_remote_perm", unused, "af_inet.c:257-271: the remote and local addresses computed by the callers are passed in but not used in the permission check (they only reach the audit data)"⟩,
  ⟨"profile_listen_perm", bounds, "af_unix.c:300: the int backlog is converted to a 16-bit value for matching, dropping its upper bits"⟩,
  ⟨"aa_inet_file_perm", logic, "af_inet.c:544-548: the audit data records the full request while the permission check uses the request with peer bits removed"⟩,
  ⟨"aa_alloc_root_ns", refcount, "policy_ns.c:377-380: on the failure path the global root_ns still points to the freed namespace; policy_ns.c:383: the root namespace takes a reference on itself through its unconfined profile"⟩,
  ⟨"aa_free_root_ns", refcount, "policy_ns.c:397: kernel_t is freed directly and the global is not reset; policy_ns.c:399: only one reference is dropped although aa_alloc_root_ns took an extra self reference at line 383"⟩,
  ⟨"audit_caps", logic, "capability.c:97-105: the cache holds a single cred and a per-capability expiry; replacing the cred resets only the expiry of the current capability, so expiries set for another cred still suppress records for the new cred"⟩,
  ⟨"aa_profile_capget", logic, "capability.c:205: the loop bound is CAP_LAST_CAP shifted right by five, which with 41 capabilities visits only chunk 0; capability.c:212-213: chunks are shifted by i times 5 rather than i times 32, and complain bits are added to the returned set"⟩,
  ⟨"next_name", logic, "domain.c:509: always returns NULL, so the loop in x_table_lookup (domain.c:538) only ever tries the first name of a table entry"⟩,
  ⟨"profile_transition", logic, "domain.c:677: nonewprivs is never set, so the test at domain.c:790 only depends on new; domain.c:764: in complain mode the learning label is returned at domain.c:795 although error was set to -EACCES and audited with it"⟩,
  ⟨"profile_onexec", logic, "domain.c:828: profile_unconfined is tested again although the function returned for unconfined at domain.c:815; domain.c:831: with the ix-on-name-error flag a path name failure clears error and goes to audit without any onexec permission check; domain.c:848: change_profile_perms overwrites perms (label_match resets them at domain.c:262), so the xindex tested at domain.c:855 is not the one from the exec lookup"⟩,
  ⟨"is_profile_priv_restricted_to_stack", unused, "domain.c:890: the subj_cred parameter is not used; the capability test uses current_cred()"⟩,
  ⟨"priv_restricted_transition", logic, "domain.c:911: tests for NULL although label_merge_wrap returns an error pointer instead of NULL"⟩,
  ⟨"apparmor_bprm_creds_for_exec", style, "domain.c:994: the local boolean passed as the secure-exec flag carries the name of the opposite exec kind; callees set it when the transition lacks the non-scrubbing exec bit and then sets bprm secureexec at domain.c:1077; domain.c:1101: the original error is replaced by the combined audit result"⟩,
  ⟨"change_hat", unused, "domain.c:1171: the flags parameter is not used"⟩,
  ⟨"change_profile_perms_wrapper", unused, "domain.c:1458: error is 0 at this point so the test is always true; info stays NULL"⟩,
  ⟨"aa_change_profile", logic, "domain.c:1583: when the ptrace check fails but some in-scope profile is in complain mode, execution continues with error still set, which for the onexec path reaches the audit at domain.c:1650; domain.c:1558: the complain-mode learning profile path jumps to check and skips change_profile_perms_wrapper; domain.c:1616: the debug text says change_hat in change_profile"⟩,
  ⟨"label_compound_match", unused, "label.c:1331: in the label.c definition the request parameter is not used"⟩,
  ⟨"aa_compute_profile_mediates", logic, "policy.c:447: for each mediated unconfined class (including io_uring) the bit set is always the namespace class bit"⟩,
  ⟨"__create_missing_ancestors", refcount, "policy.c:579: null profiles created here are not linked into any list, so a following component lookup at policy.c:572 under them searches an empty children list; on a later allocation failure at policy.c:578 or policy.c:582 the earlier created profiles are not freed"⟩,
  ⟨"aa_lookupn_profile", logic, "policy.c:656: strncmp over n characters accepts any prefix of 'unconfined', including n equal to 0"⟩,
  ⟨"aa_fqlookupn_profile", unused, "policy.c:681: ns is non-NULL on this path, so the final NULL branch is unreachable"⟩,
  ⟨"__lookup_replace", refcount, "policy.c:1130: the specific message set by replacement_allowed is overwritten; the reference stored in the output at policy.c:1126 remains on the error return"⟩,
  ⟨"aa_policy_view_capable", logic, "policy.c:912: root-in-userns is computed from current_euid() and the current task's groups rather than from subj_cred"⟩,
  ⟨"aa_remove_profiles", bounds, "policy.c:1521: ns->parent is dereferenced without a NULL test; the function performs no policy-management permission check itself"⟩,
  ⟨"match_mnt_flags", bounds, "mount.c:138: shifts the int 1 by up to 31; bits of flags above bit 31 are never examined"⟩,
  ⟨"do_match_mnt", logic, "mount.c:199: a failed null transition before data matching returns 4, the same code as a flags match failure"⟩,
  ⟨"aa_umount", unused, "mount.c:579: the flags parameter is not used"⟩,
  ⟨"aa_new_mount", logic, "mount.c:482: binary defaults to true when no type is given, so data is then never matched"⟩,
  ⟨"audit_net_cb", bounds, "net.c:123: address_family_names and sock_type_names (net.c:129) are indexed without a bounds check"⟩,
  ⟨"audit_unix_addr", bounds, "net.c:89: a pathname address is logged as a NUL-terminated string without using the computed length"⟩,
  ⟨"aa_secmark_perm", locking, "net.c:383: secid is lazily written into the shared ruleset entry without a lock; net.c:390: deny and allow bits from different matching rules may both end up set"⟩,
  ⟨"apparmor_secctx_to_secid", refcount, "secid.c:100: the label reference returned by aa_label_strn_parse is not dropped"⟩,
  ⟨"end_current_label_crit_section", logic, "cred.h:189: the needput argument is ignored; the decision compares against the current raw cred label instead"⟩,
  ⟨"begin_current_label_crit_section", unused, "cred.h:224: the value assigned here is overwritten at cred.h:226"⟩
]

set_option maxRecDepth 100000 in
theorem oddities_count : oddities.length = 136 := by decide

/-! ## Formal readings

Oddities the model can state precisely. Each theorem is about the model
function the contract of that function uses, so it shows what the
contract admits; whether the code does it is step 3's business. -/

open AppArmor AppArmor.C

/-- `dfa_map_xindex`: bit 0x80 alone and old index 1 alone produce the
same transition index (both map to the unconfined flag). -/
theorem odd_dfa_map_xindex_collision (f : XFlags) :
    dfaMapXindex f 0x80 = dfaMapXindex f 0x400 := by
  simp [dfaMapXindex]

/-- `aa_lookupn_profile`: a prefix comparison over `n` characters accepts
the empty name as `unconfined`. -/
def prefixMatchesUnconfined (name : String) (n : Nat) : Bool :=
  ("unconfined".toList.take n) == (name.toList.take n)

theorem odd_lookupn_empty_is_unconfined : prefixMatchesUnconfined "" 0 = true := by decide

/-- `match_mnt_flags`: only bits 0..31 are examined, so a flag above bit
31 does not move the automaton. -/
theorem foldl_skip (next : Nat → Nat → Nat) (fl : Nat) :
    ∀ (l : List Nat) (st : Nat), (∀ i ∈ l, fl.testBit i = false) →
      l.foldl (fun s i => if fl.testBit i then next s (i + 1) else s) st = st := by
  intro l
  induction l with
  | nil => intro st _; rfl
  | cons a t ih =>
    intro st h
    simp only [List.foldl]
    rw [h a (List.mem_cons_self ..)]
    simp only [Bool.false_eq_true, ite_false]
    exact ih st (fun i hi => h i (List.mem_cons_of_mem _ hi))

theorem odd_match_mnt_flags_high_bits (next : Nat → Nat → Nat) (st : Nat) :
    matchMntFlags next st (2 ^ 40) = st := by
  unfold matchMntFlags
  apply foldl_skip
  intro i hi
  rw [List.mem_range] at hi
  rw [Nat.testBit_two_pow]
  simp only [decide_eq_false_iff_not]
  omega

end AppArmor.Odd
