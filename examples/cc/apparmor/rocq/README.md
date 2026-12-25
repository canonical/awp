# A formal model of AppArmor

A model in Rocq 9.2, with its standard library only, of what the system should
do. It was written from two texts: the architectural intent, and an outline of
the functions in English. It says nothing that was read from the code.

## Modules

The prelude and the system layer were written from the intent alone.

| Module | Component | Content |
|---|---|---|
| `theories/Cleanroom.v` | | the prelude: systems, and the forms of a contract |
| `theories/DataModel.v` | | names, namespaces, modes, permissions |
| `theories/PermissionCheck.v` | C1 | the permission check |
| `theories/MatchEngine.v` | C2 | the policy matching engine |
| `theories/PolicyLoader.v` | C3 | the policy loader |
| `theories/Namespaces.v` | C4 | the policy namespaces |
| `theories/LabelStore.v` | C5 | the label store |
| `theories/Release.v` | C3, C5 | lockless lookups |
| `theories/Confinement.v` | C6 | the task confinement |
| `theories/CrossCheck.v` | C7 | the communication cross check |
| `theories/Delegation.v` | C8 | object labelling and delegation |
| `theories/TrustedHelper.v` | C9 | the trusted helper |
| `theories/PolicyCompiler.v` | C10 | the policy compiler |
| `theories/SecidTable.v` | C11 | the security identifier table |

The contract layer was written from the outline, on top of these systems.

| Module | Content |
|---|---|
| `theories/Contracts/Base.v` | error codes, counted references, witnesses, the view of a namespace, the order of names |
| `theories/Contracts/Perms.v` | permission sets, modes, the audit of a decision |
| `theories/Contracts/Hooks.v` | the hooks and the checks of a whole label |
| `theories/Contracts/Match.v` | matches, state machines, older formats |
| `theories/Contracts/Unpack.v` | the unpacking and the verification of policy |
| `theories/Contracts/Loader.v` | the tree of profiles, loads, removals, privilege |
| `theories/Contracts/Spaces.v` | namespaces, policy files, parameters, queries |
| `theories/Contracts/Labels.v` | labels and security identifiers |
| `theories/Contracts/Tasks.v` | the label of a task and its changes |
| `theories/Contracts/Files.v` | open files, handles, signals, tracing, sockets, the fields of their audit records |
| `theories/Contracts/All.v` | the list of the 745 contracts, and their count |
| `theories/Oddities.v` | the 56 oddities of the outline |

`PROPERTIES.tsv` holds the properties and `ABSTRACTIONS.tsv` the assumptions
and declared inputs of the systems. `RELIES.tsv` ties outline keys to
properties. `IDEALIZATIONS.md` holds the one assumption that the intent does not
state. The model admits no axiom.

## Properties of the systems

| Property | Theorem | Grade |
|---|---|---|
| P1 | `AppArmor.PermissionCheck.default_denial` | [thm] |
| P2 | `AppArmor.PermissionCheck.denials_logged` | [thm] |
| P3 | `AppArmor.PermissionCheck.complain_logs` | [thm] |
| P4 | `AppArmor.PermissionCheck.audit_logs_all_holds` | [thm] |
| P5 | liveness, stated by the intent only | [def] |
| P6 | `AppArmor.PermissionCheck.noexec_mode` | [thm] |
| P7 | `AppArmor.PermissionCheck.unconfined_unrestricted_holds` | [thm] |
| P8 | `AppArmor.PermissionCheck.stack_intersection_holds` | [thm] |
| P9 | `AppArmor.PermissionCheck.short_cut_sound_holds` | [thm] |
| P10 | `AppArmor.PermissionCheck.owner_permissions` | [thm] |
| P11 | `AppArmor.PermissionCheck.link_two_matches` | [thm] |
| P12 | `AppArmor.PermissionCheck.mediated_class_without_rules` | [thm] |
| P13 | `AppArmor.PermissionCheck.hooks_stay_registered` | [thm] |
| P14 | `AppArmor.MatchEngine.trap_is_final` | [thm] |
| P15 | `AppArmor.MatchEngine.no_bad_reference_holds` | [thm] |
| P16 | `AppArmor.MatchEngine.bounded_match_holds` | [thm] |
| P17 | `AppArmor.MatchEngine.oob_only_from_matcher_holds` | [thm] |
| P18 | `AppArmor.MatchEngine.separator_not_input` | [thm] |
| P19 | `AppArmor.PolicyLoader.verified_before_use_holds` | [thm] |
| P20 | `AppArmor.PolicyLoader.atomic_load` | [thm] |
| P21 | `AppArmor.PolicyLoader.loading_is_privileged` | [thm] |
| P22 | `AppArmor.PolicyLoader.parent_must_exist` | [thm] |
| P23 | `AppArmor.PolicyLoader.unconfined_immutable` | [thm] |
| P24 | `AppArmor.PolicyLoader.replacement_keeps_access` | [thm] |
| P25 | `AppArmor.PolicyLoader.current_version_used` | [thm] |
| P26 | `AppArmor.Release.released_never_returned` | [thm] |
| P27 | `AppArmor.Namespaces.unique_names_holds` | [thm] |
| P28 | `AppArmor.Namespaces.child_cannot_reach_parent` | [thm] |
| P29 | `AppArmor.Namespaces.manipulation_is_relative` | [thm] |
| P30 | `AppArmor.Namespaces.changes_are_isolated` | [thm] |
| P31 | `AppArmor.Namespaces.unconfined_present_holds` | [thm] |
| P32 | `AppArmor.Namespaces.names_hidden_holds` | [thm] |
| P33 | `AppArmor.LabelStore.labels_are_sets_holds` | [thm] |
| P34 | `AppArmor.LabelStore.labels_are_stable` | [thm] |
| P35 | `AppArmor.LabelStore.unconfined_flag_sound_holds` | [thm] |
| P36 | `AppArmor.LabelStore.labels_in_order_holds` | [thm] |
| P37 | liveness, stated by the intent only | [def] |
| P38 | `AppArmor.Confinement.only_current_label_mediates` | [thm] |
| P39 | `AppArmor.Confinement.no_unstacking` | [thm] |
| P40 | `AppArmor.Confinement.switch_is_voluntary` | [thm] |
| P41 | `AppArmor.Confinement.switch_conditions` | [thm] |
| P42 | `AppArmor.Confinement.never_returns_holds` | [thm] |
| P43 | `AppArmor.Confinement.hat_return_needs_token` | [thm] |
| P44 | `AppArmor.Confinement.independent_transitions` | [thm] |
| P45 | `AppArmor.Confinement.current_namespace_of_stack` | [thm] |
| P46 | `AppArmor.Confinement.transition_clears_context` | [thm] |
| P47 | `AppArmor.CrossCheck.both_ends_allowed_holds` | [thm] |
| P48 | `AppArmor.CrossCheck.sharing_needs_cross_check` | [thm] |
| P49 | `AppArmor.Delegation.explicit_label_first` | [thm] |
| P50 | `AppArmor.Delegation.explicit_label_agreed` | [thm] |
| P51 | `AppArmor.Delegation.delegation_needs_open_holds` | [thm] |
| P52 | `AppArmor.Delegation.delegated_access_is_the_handle` | [thm] |
| P53 | `AppArmor.Delegation.redelegation_bounded_holds` | [thm] |
| P54 | `AppArmor.Delegation.disallowed_handles_neutralised` | [thm] |
| P55 | `AppArmor.Delegation.rename_does_not_revoke` | [thm] |
| P56 | `AppArmor.TrustedHelper.helper_is_separate` | [thm] |
| P57 | `AppArmor.TrustedHelper.requests_are_authenticated` | [thm] |
| P58 | `AppArmor.TrustedHelper.answers_by_unit` | [thm] |
| P59 | `AppArmor.TrustedHelper.helper_is_not_exempted` | [thm] |
| P60 | `AppArmor.TrustedHelper.relay_needs_cross_check` | [thm] |
| P61 | `AppArmor.PolicyCompiler.permissions_accumulate_holds` | [thm] |
| P62 | `AppArmor.PolicyCompiler.minimization_adds_no_conflict` | [thm] |
| P63 | `AppArmor.PolicyCompiler.mediated_class_kept_holds` | [thm] |
| P64 | `AppArmor.SecidTable.not_exposed_holds` | [thm] |
| P65 | `AppArmor.SecidTable.mapping_valid_holds` | [thm] |
| P66 | `AppArmor.SecidTable.identifiers_unique_holds` | [thm] |
| P67 | `AppArmor.SecidTable.placed_pins_label_holds` | [thm] |

Each invariant also has a theorem that some state violates its predicate, so
that the invariant excludes something.

| Property | Theorem | Grade |
|---|---|---|
| P4 | `AppArmor.PermissionCheck.audit_logs_all_excludes` | [thm] |
| P7 | `AppArmor.PermissionCheck.unconfined_unrestricted_excludes` | [thm] |
| P8 | `AppArmor.PermissionCheck.stack_intersection_excludes` | [thm] |
| P9 | `AppArmor.PermissionCheck.short_cut_sound_excludes` | [thm] |
| P15 | `AppArmor.MatchEngine.no_bad_reference_excludes` | [thm] |
| P16 | `AppArmor.MatchEngine.bounded_match_excludes` | [thm] |
| P17 | `AppArmor.MatchEngine.oob_only_from_matcher_excludes` | [thm] |
| P19 | `AppArmor.PolicyLoader.verified_before_use_excludes` | [thm] |
| P27 | `AppArmor.Namespaces.unique_names_excludes` | [thm] |
| P31 | `AppArmor.Namespaces.unconfined_present_excludes` | [thm] |
| P32 | `AppArmor.Namespaces.names_hidden_excludes` | [thm] |
| P33 | `AppArmor.LabelStore.labels_are_sets_excludes` | [thm] |
| P35 | `AppArmor.LabelStore.unconfined_flag_sound_excludes` | [thm] |
| P36 | `AppArmor.LabelStore.labels_in_order_excludes` | [thm] |
| P42 | `AppArmor.Confinement.never_returns_excludes` | [thm] |
| P47 | `AppArmor.CrossCheck.both_ends_allowed_excludes` | [thm] |
| P51 | `AppArmor.Delegation.delegation_needs_open_excludes` | [thm] |
| P53 | `AppArmor.Delegation.redelegation_bounded_excludes` | [thm] |
| P61 | `AppArmor.PolicyCompiler.permissions_accumulate_excludes` | [thm] |
| P63 | `AppArmor.PolicyCompiler.mediated_class_kept_excludes` | [thm] |
| P64 | `AppArmor.SecidTable.not_exposed_excludes` | [thm] |
| P65 | `AppArmor.SecidTable.mapping_valid_excludes` | [thm] |
| P66 | `AppArmor.SecidTable.identifiers_unique_excludes` | [thm] |
| P67 | `AppArmor.SecidTable.placed_pins_label_excludes` | [thm] |

## Contracts

Every contract is a statement that the code may conform to, never a proof about
the code.

| Name | Grade |
|---|---|
| `AppArmor.Contracts.All.allContracts` | [def] |
| `AppArmor.Contracts.All.total_count` | [thm] |
| `AppArmor.Oddities.allOddities` | [def] |
| `AppArmor.Oddities.oddity_count` | [thm] |

## Contracts and properties

The theorems of `RELIES.tsv`. An `implies` theorem says that every outcome its
contract admits satisfies the property's predicate. A `differs` theorem says
that the contract admits an outcome that the predicate refuses. Neither rules on
which of the two texts is right.

| Property | Theorem | Grade |
|---|---|---|
| P1 | `AppArmor.Contracts.Perms.path_perm_differs_p1` | [thm] |
| P1 | `AppArmor.Contracts.Perms.apply_modes_differs_p1` | [thm] |
| P1 | `AppArmor.Contracts.Perms.do_perms_differs_p1` | [thm] |
| P1 | `AppArmor.Contracts.Perms.check_perms_differs_p1` | [thm] |
| P1 | `AppArmor.Contracts.Perms.capable_differs_p1` | [thm] |
| P1 | `AppArmor.Contracts.Tasks.transition_differs_p1` | [thm] |
| P1 | `AppArmor.Contracts.Tasks.profile_onexec_differs_p1` | [thm] |
| P1 | `AppArmor.Contracts.Hooks.setrlimit_differs_p1` | [thm] |
| P2 | `AppArmor.Contracts.Perms.do_perms_differs_p2` | [thm] |
| P2 | `AppArmor.Contracts.Perms.check_perms_differs_p2` | [thm] |
| P2 | `AppArmor.Contracts.Perms.path_perm_differs_p2` | [thm] |
| P2 | `AppArmor.Contracts.Perms.audit_file_differs_p2` | [thm] |
| P2 | `AppArmor.Contracts.Perms.audit_differs_p2` | [thm] |
| P2 | `AppArmor.Contracts.Perms.audit_caps_differs_p2` | [thm] |
| P2 | `AppArmor.Contracts.Perms.apply_modes_differs_p2` | [thm] |
| P2 | `AppArmor.Contracts.Perms.capable_differs_p2` | [thm] |
| P2 | `AppArmor.Contracts.Tasks.hat_label_differs_p2` | [thm] |
| P3 | `AppArmor.Contracts.Tasks.hat_label_differs_p3` | [thm] |
| P3 | `AppArmor.Contracts.Tasks.build_hat_differs_p3` | [thm] |
| P3 | `AppArmor.Contracts.Perms.capable_differs_p3` | [thm] |
| P3 | `AppArmor.Contracts.Perms.path_perm_differs_p3` | [thm] |
| P3 | `AppArmor.Contracts.Perms.apply_modes_differs_p3` | [thm] |
| P3 | `AppArmor.Contracts.Perms.do_perms_differs_p3` | [thm] |
| P3 | `AppArmor.Contracts.Perms.audit_file_differs_p3` | [thm] |
| P3 | `AppArmor.Contracts.Perms.audit_differs_p3` | [thm] |
| P3 | `AppArmor.Contracts.Perms.check_perms_differs_p3` | [thm] |
| P3 | `AppArmor.Contracts.Perms.audit_caps_differs_p3` | [thm] |
| P3 | `AppArmor.Contracts.Tasks.transition_differs_p3` | [thm] |
| P4 | `AppArmor.Contracts.Perms.path_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.apply_modes_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.do_perms_implies_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.audit_implies_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.audit_file_implies_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.audit_caps_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Files.file_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.check_perms_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Files.file_path_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Files.file_sock_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.capable_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.ns_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.signal_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.af_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.af_sk_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.remote_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.uring_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.match_mnt_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.mnt_path_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.umount_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Tasks.build_pivotroot_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.sk_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.accept_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.listen_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.opt_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.create_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.bind_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Files.peer_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Files.tracee_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Files.tracer_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Hooks.secmark_perm_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Hooks.match_label_implies_p4` | [thm] |
| P4 | `AppArmor.Contracts.Files.ptrace_perm_implies_p4` | [thm] |
| P4 | `AppArmor.Contracts.Hooks.setrlimit_implies_p4` | [thm] |
| P4 | `AppArmor.Contracts.Hooks.audit_resource_implies_p4` | [thm] |
| P4 | `AppArmor.Contracts.Perms.path_link_implies_p4` | [thm] |
| P4 | `AppArmor.Contracts.Tasks.profile_onexec_implies_p4` | [thm] |
| P4 | `AppArmor.Contracts.Tasks.transition_implies_p4` | [thm] |
| P4 | `AppArmor.Contracts.Tasks.wrapper_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Tasks.hat_label_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Tasks.build_hat_implies_p4` | [thm] |
| P4 | `AppArmor.Contracts.Files.file_open_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Tasks.change_profile_differs_p4` | [thm] |
| P4 | `AppArmor.Contracts.Tasks.change_hat_differs_p4` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.common_perm_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.label_sk_perm_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.capable_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.sb_mount_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.path_link_hook_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.userns_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.socket_create_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.sb_umount_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.move_mount_hook_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.task_setrlimit_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Tasks.sb_pivotroot_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.path_rename_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Perms.uring_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.uring_override_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.uring_sqpoll_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.inet_create_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.unix_bind_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.file_perm_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Perms.path_perm_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Perms.ns_perm_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Perms.signal_perm_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.tracer_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.profile_path_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.af_perm_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.sk_perm_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.unix_label_sk_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.unix_sock_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.unix_opt_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.unix_accept_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.unix_listen_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.unix_create_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.unix_fs_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.file_open_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.inet_label_sock_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.inet_sock_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.inet_msg_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.inet_opt_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.inet_accept_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.inet_bind_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.inet_connect_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.inet_listen_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.inet_file_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.task_limits_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.tracee_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Tasks.profile_onexec_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Tasks.change_perms_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Tasks.wrapper_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Tasks.build_pivotroot_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.aa_capable_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.aa_path_perm_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.aa_path_link_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Tasks.transition_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.may_signal_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.task_kill_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.may_send_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.connect_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.stream_connect_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.unix_file_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.peer_perm_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.secmark_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.may_ptrace_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.capget_hook_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Spaces.query_cb_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Perms.match_mnt_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Perms.mnt_path_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Perms.umount_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Perms.path_link_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Perms.af_perm_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Perms.af_sk_perm_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Perms.remote_perm_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Perms.do_perms_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Perms.capget_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.setrlimit_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.secmark_perm_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.new_mount_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.bind_mount_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.change_type_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.move_mount_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.move_mount_old_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.remount_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.aa_umount_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Tasks.pivotroot_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.file_path_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.file_sock_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Tasks.ptraced_implies_p7` | [thm] |
| P7 | `AppArmor.Contracts.Tasks.change_hat_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Tasks.creds_for_exec_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Files.ptrace_perm_differs_p7` | [thm] |
| P7 | `AppArmor.Contracts.Hooks.match_label_differs_p7` | [thm] |
| P8 | `AppArmor.Contracts.Files.may_ptrace_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Files.may_signal_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Files.task_kill_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Tasks.handle_onexec_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Tasks.change_profile_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Tasks.hat_label_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.capable_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.af_perm_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.label_sk_perm_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.new_mount_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.bind_mount_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.change_type_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.move_mount_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.move_mount_old_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.remount_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.umount_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.path_perm_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.path_link_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.task_limits_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.secmark_implies_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.userns_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.unix_label_sk_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.unix_opt_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.unix_accept_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.unix_listen_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.unix_bind_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.unix_create_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.inet_label_sock_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.inet_msg_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.inet_opt_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.inet_accept_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.inet_bind_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.inet_connect_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.inet_listen_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.inet_create_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.uring_override_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.uring_sqpoll_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Files.file_path_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.inet_file_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Tasks.pivotroot_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Files.file_perm_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Files.file_sock_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Files.peer_perm_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.capget_hook_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Spaces.query_label_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Tasks.creds_for_exec_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Files.file_open_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.sock_msg_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.socket_connect_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.socket_recvmsg_differs_p8` | [thm] |
| P8 | `AppArmor.Contracts.Hooks.socket_sendmsg_differs_p8` | [thm] |
| P9 | `AppArmor.Contracts.Files.subj_cached_implies_p9` | [thm] |
| P9 | `AppArmor.Contracts.Files.file_path_differs_p9` | [thm] |
| P9 | `AppArmor.Contracts.Files.file_sock_differs_p9` | [thm] |
| P9 | `AppArmor.Contracts.Files.file_perm_differs_p9` | [thm] |
| P9 | `AppArmor.Contracts.Files.file_open_differs_p9` | [thm] |
| P9 | `AppArmor.Contracts.Files.update_file_differs_p9` | [thm] |
| P9 | `AppArmor.Contracts.Files.revalidation_implies_p9` | [thm] |
| P10 | `AppArmor.Contracts.Perms.condperms_implies_p10` | [thm] |
| P10 | `AppArmor.Contracts.Perms.str_perms_implies_p10` | [thm] |
| P11 | `AppArmor.Contracts.Perms.path_link_implies_p11` | [thm] |
| P12 | `AppArmor.Contracts.Perms.af_perm_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.ns_perm_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.uring_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.signal_perm_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.umount_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.match_mnt_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.mnt_path_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.capable_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Files.tracer_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Files.tracee_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Hooks.unix_fs_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Tasks.pivotroot_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.af_sk_perm_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.remote_perm_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.create_perm_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.capget_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Spaces.query_cb_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.bind_perm_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.sk_perm_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.accept_perm_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.listen_perm_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Perms.opt_perm_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Files.peer_perm_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Hooks.inet_label_sock_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Hooks.inet_sock_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Hooks.inet_msg_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Hooks.inet_opt_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Hooks.inet_accept_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Hooks.inet_bind_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Hooks.inet_listen_implies_p12` | [thm] |
| P12 | `AppArmor.Contracts.Hooks.inet_connect_differs_p12` | [thm] |
| P12 | `AppArmor.Contracts.Hooks.inet_file_differs_p12` | [thm] |
| P13 | `AppArmor.Contracts.Hooks.init_implies_p13` | [thm] |
| P14 | `AppArmor.Contracts.Match.verify_dfa_differs_p14` | [thm] |
| P14 | `AppArmor.Contracts.Match.dfa_match_implies_p14` | [thm] |
| P14 | `AppArmor.Contracts.Match.dfa_next_implies_p14` | [thm] |
| P14 | `AppArmor.Contracts.Match.compute_fperms_differs_p14` | [thm] |
| P14 | `AppArmor.Contracts.Match.dfa_match_len_implies_p14` | [thm] |
| P14 | `AppArmor.Contracts.Match.compute_perms_implies_p14` | [thm] |
| P14 | `AppArmor.Contracts.Match.compute_xmatch_implies_p14` | [thm] |
| P14 | `AppArmor.Contracts.Match.match_until_implies_p14` | [thm] |
| P14 | `AppArmor.Contracts.Match.matchn_until_implies_p14` | [thm] |
| P14 | `AppArmor.Contracts.Match.leftmatch_fb_implies_p14` | [thm] |
| P14 | `AppArmor.Contracts.Match.dfa_leftmatch_implies_p14` | [thm] |
| P14 | `AppArmor.Contracts.Match.dfa_be16_implies_p14` | [thm] |
| P14 | `AppArmor.Contracts.Match.dfa_null_implies_p14` | [thm] |
| P14 | `AppArmor.Contracts.Match.dfa_outofband_implies_p14` | [thm] |
| P15 | `AppArmor.Contracts.Match.table_headers_implies_p15` | [thm] |
| P15 | `AppArmor.Contracts.Unpack.accept_index_implies_p15` | [thm] |
| P15 | `AppArmor.Contracts.Match.verify_dfa_implies_p15` | [thm] |
| P15 | `AppArmor.Contracts.Match.dfa_unpack_differs_p15` | [thm] |
| P15 | `AppArmor.Contracts.Unpack.unpack_pdb_implies_p15` | [thm] |
| P18 | `AppArmor.Contracts.Tasks.build_pivotroot_implies_p18` | [thm] |
| P18 | `AppArmor.Contracts.Perms.path_link_implies_p18` | [thm] |
| P18 | `AppArmor.Contracts.Tasks.profile_onexec_implies_p18` | [thm] |
| P18 | `AppArmor.Contracts.Match.match_addr_differs_p18` | [thm] |
| P18 | `AppArmor.Contracts.Match.match_mount_implies_p18` | [thm] |
| P18 | `AppArmor.Contracts.Match.match_component_differs_p18` | [thm] |
| P18 | `AppArmor.Contracts.Match.xattrs_implies_p18` | [thm] |
| P18 | `AppArmor.Contracts.Match.compound_match_differs_p18` | [thm] |
| P19 | `AppArmor.Contracts.Loader.replace_differs_p19` | [thm] |
| P19 | `AppArmor.Contracts.Unpack.unpack_dfa_differs_p19` | [thm] |
| P19 | `AppArmor.Contracts.Unpack.unpack_differs_p19` | [thm] |
| P19 | `AppArmor.Contracts.Unpack.verify_profile_differs_p19` | [thm] |
| P20 | `AppArmor.Contracts.Loader.replace_implies_p20` | [thm] |
| P21 | `AppArmor.Contracts.Loader.may_manage_implies_p21` | [thm] |
| P21 | `AppArmor.Contracts.Spaces.admin_capable_implies_p21` | [thm] |
| P21 | `AppArmor.Contracts.Spaces.current_admin_implies_p21` | [thm] |
| P21 | `AppArmor.Contracts.Loader.policy_update_implies_p21` | [thm] |
| P21 | `AppArmor.Contracts.Loader.profile_load_implies_p21` | [thm] |
| P21 | `AppArmor.Contracts.Loader.profile_replace_implies_p21` | [thm] |
| P21 | `AppArmor.Contracts.Loader.profile_remove_implies_p21` | [thm] |
| P21 | `AppArmor.Contracts.Spaces.ns_mkdir_implies_p21` | [thm] |
| P21 | `AppArmor.Contracts.Spaces.ns_rmdir_implies_p21` | [thm] |
| P22 | `AppArmor.Contracts.Loader.lookup_parent_implies_p22` | [thm] |
| P22 | `AppArmor.Contracts.Loader.list_parent_implies_p22` | [thm] |
| P22 | `AppArmor.Contracts.Loader.missing_ancestors_differs_p22` | [thm] |
| P22 | `AppArmor.Contracts.Loader.replace_differs_p22` | [thm] |
| P23 | `AppArmor.Contracts.Loader.replacement_allowed_implies_p23` | [thm] |
| P23 | `AppArmor.Contracts.Loader.lookup_replace_implies_p23` | [thm] |
| P23 | `AppArmor.Contracts.Loader.replace_implies_p23` | [thm] |
| P24 | `AppArmor.Contracts.Files.file_perm_implies_p24` | [thm] |
| P25 | `AppArmor.Contracts.Labels.newest_label_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Labels.newest_profile_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Labels.newest_condref_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Tasks.cred_label_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Tasks.cred_condref_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Tasks.current_label_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Tasks.task_label_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Tasks.begin_section_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Tasks.begin_raw_section_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Tasks.begin_current_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Tasks.replace_stale_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Tasks.cred_prepare_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Tasks.cred_transfer_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Tasks.current_prop_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Tasks.task_prop_differs_p25` | [thm] |
| P25 | `AppArmor.Contracts.Labels.proxy_redirect_implies_p25` | [thm] |
| P25 | `AppArmor.Contracts.Labels.aa_label_replace_implies_p25` | [thm] |
| P25 | `AppArmor.Contracts.Labels.proxy_share_implies_p25` | [thm] |
| P25 | `AppArmor.Contracts.Labels.label_remove_implies_p25` | [thm] |
| P25 | `AppArmor.Contracts.Labels.aa_label_remove_differs_p25` | [thm] |
| P26 | `AppArmor.Contracts.Loader.lookupn_name_differs_p26` | [thm] |
| P26 | `AppArmor.Contracts.Loader.lookup_name_differs_p26` | [thm] |
| P26 | `AppArmor.Contracts.Loader.find_unreferenced_differs_p26` | [thm] |
| P26 | `AppArmor.Contracts.Loader.strn_find_child_differs_p26` | [thm] |
| P26 | `AppArmor.Contracts.Loader.policy_find_differs_p26` | [thm] |
| P26 | `AppArmor.Contracts.Loader.policy_strn_find_differs_p26` | [thm] |
| P26 | `AppArmor.Contracts.Labels.locked_merge_implies_p26` | [thm] |
| P26 | `AppArmor.Contracts.Labels.label_kref_implies_p26` | [thm] |
| P26 | `AppArmor.Contracts.Loader.get_profile_not0_implies_p26` | [thm] |
| P26 | `AppArmor.Contracts.Loader.get_profile_rcu_implies_p26` | [thm] |
| P26 | `AppArmor.Contracts.Loader.find_child_implies_p26` | [thm] |
| P26 | `AppArmor.Contracts.Loader.lookupn_profile_implies_p26` | [thm] |
| P26 | `AppArmor.Contracts.Labels.try_label_implies_p26` | [thm] |
| P26 | `AppArmor.Contracts.Labels.get_label_rcu_implies_p26` | [thm] |
| P26 | `AppArmor.Contracts.Labels.vec_find_implies_p26` | [thm] |
| P26 | `AppArmor.Contracts.Labels.locked_find_implies_p26` | [thm] |
| P26 | `AppArmor.Contracts.Labels.label_find_implies_p26` | [thm] |
| P26 | `AppArmor.Contracts.Labels.find_merge_implies_p26` | [thm] |
| P26 | `AppArmor.Contracts.Labels.next_stale_implies_p26` | [thm] |
| P26 | `AppArmor.Contracts.Labels.secid_to_label_differs_p26` | [thm] |
| P27 | `AppArmor.Contracts.Spaces.create_ns_differs_p27` | [thm] |
| P27 | `AppArmor.Contracts.Spaces.find_or_create_differs_p27` | [thm] |
| P27 | `AppArmor.Contracts.Spaces.prepare_ns_differs_p27` | [thm] |
| P27 | `AppArmor.Contracts.Labels.label_insert_implies_p27` | [thm] |
| P27 | `AppArmor.Contracts.Labels.insert_label_implies_p27` | [thm] |
| P27 | `AppArmor.Contracts.Labels.create_label_implies_p27` | [thm] |
| P27 | `AppArmor.Contracts.Labels.find_or_create_label_implies_p27` | [thm] |
| P27 | `AppArmor.Contracts.Loader.replace_implies_p27` | [thm] |
| P27 | `AppArmor.Contracts.Loader.learning_implies_p27` | [thm] |
| P27 | `AppArmor.Contracts.Loader.locked_learning_implies_p27` | [thm] |
| P27 | `AppArmor.Contracts.Labels.profile_cmp_differs_p27` | [thm] |
| P28 | `AppArmor.Contracts.Spaces.current_view_implies_p28` | [thm] |
| P28 | `AppArmor.Contracts.Spaces.ns_visible_implies_p28` | [thm] |
| P28 | `AppArmor.Contracts.Spaces.view_capable_implies_p28` | [thm] |
| P28 | `AppArmor.Contracts.Spaces.profiles_open_implies_p28` | [thm] |
| P28 | `AppArmor.Contracts.Spaces.p_start_implies_p28` | [thm] |
| P28 | `AppArmor.Contracts.Labels.counted_print_differs_p28` | [thm] |
| P28 | `AppArmor.Contracts.Spaces.rawdata_open_differs_p28` | [thm] |
| P28 | `AppArmor.Contracts.Spaces.policy_link_implies_p28` | [thm] |
| P28 | `AppArmor.Contracts.Labels.alloc_print_differs_p28` | [thm] |
| P28 | `AppArmor.Contracts.Spaces.lookup_ns_implies_p28` | [thm] |
| P28 | `AppArmor.Contracts.Tasks.getprocattr_implies_p28` | [thm] |
| P28 | `AppArmor.Contracts.Labels.label_print_differs_p28` | [thm] |
| P29 | `AppArmor.Contracts.Loader.remove_implies_p29` | [thm] |
| P29 | `AppArmor.Contracts.Loader.replace_implies_p29` | [thm] |
| P29 | `AppArmor.Contracts.Spaces.lookupn_ns_implies_p29` | [thm] |
| P29 | `AppArmor.Contracts.Spaces.admin_capable_implies_p29` | [thm] |
| P29 | `AppArmor.Contracts.Spaces.current_admin_implies_p29` | [thm] |
| P29 | `AppArmor.Contracts.Loader.may_manage_implies_p29` | [thm] |
| P29 | `AppArmor.Contracts.Spaces.ns_mkdir_differs_p29` | [thm] |
| P29 | `AppArmor.Contracts.Spaces.ns_rmdir_differs_p29` | [thm] |
| P29 | `AppArmor.Contracts.Loader.policy_update_differs_p29` | [thm] |
| P29 | `AppArmor.Contracts.Loader.profile_load_differs_p29` | [thm] |
| P29 | `AppArmor.Contracts.Loader.profile_replace_differs_p29` | [thm] |
| P29 | `AppArmor.Contracts.Loader.profile_remove_differs_p29` | [thm] |
| P30 | `AppArmor.Contracts.Labels.update_subtree_differs_p30` | [thm] |
| P30 | `AppArmor.Contracts.Spaces.remove_ns_differs_p30` | [thm] |
| P30 | `AppArmor.Contracts.Spaces.destroy_ns_differs_p30` | [thm] |
| P30 | `AppArmor.Contracts.Loader.remove_differs_p30` | [thm] |
| P30 | `AppArmor.Contracts.Loader.replace_implies_p30` | [thm] |
| P31 | `AppArmor.Contracts.Spaces.create_ns_implies_p31` | [thm] |
| P31 | `AppArmor.Contracts.Spaces.find_or_create_implies_p31` | [thm] |
| P31 | `AppArmor.Contracts.Spaces.prepare_ns_implies_p31` | [thm] |
| P31 | `AppArmor.Contracts.Spaces.alloc_ns_implies_p31` | [thm] |
| P31 | `AppArmor.Contracts.Spaces.remove_ns_implies_p31` | [thm] |
| P32 | `AppArmor.Contracts.Spaces.ns_name_implies_p32` | [thm] |
| P32 | `AppArmor.Contracts.Labels.profile_print_implies_p32` | [thm] |
| P32 | `AppArmor.Contracts.Labels.label_print_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Labels.alloc_print_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Labels.counted_print_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Labels.seq_xprint_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Labels.xaudit_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Labels.xprintk_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Labels.printk_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Labels.show_profile_implies_p32` | [thm] |
| P32 | `AppArmor.Contracts.Tasks.getprocattr_implies_p32` | [thm] |
| P32 | `AppArmor.Contracts.Hooks.audit_pre_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Hooks.audit_cb_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Loader.audit_policy_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Loader.audit_iface_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Spaces.ns_name_show_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Labels.label_to_secctx_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Labels.lsmprop_to_secctx_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Labels.secid_to_secctx_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Files.getpeersec_implies_p32` | [thm] |
| P32 | `AppArmor.Contracts.Files.ptrace_cb_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Files.net_cb_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Files.file_cb_differs_p32` | [thm] |
| P32 | `AppArmor.Contracts.Files.uring_cb_differs_p32` | [thm] |
| P33 | `AppArmor.Contracts.Labels.vec_unique_implies_p33` | [thm] |
| P33 | `AppArmor.Contracts.Labels.unique_implies_p33` | [thm] |
| P33 | `AppArmor.Contracts.Labels.merge_insert_implies_p33` | [thm] |
| P33 | `AppArmor.Contracts.Labels.next_in_merge_implies_p33` | [thm] |
| P33 | `AppArmor.Contracts.Labels.label_update_implies_p33` | [thm] |
| P33 | `AppArmor.Contracts.Labels.strn_parse_implies_p33` | [thm] |
| P34 | `AppArmor.Contracts.Labels.update_name_differs_p34` | [thm] |
| P34 | `AppArmor.Contracts.Labels.label_remove_implies_p34` | [thm] |
| P34 | `AppArmor.Contracts.Labels.aa_label_remove_implies_p34` | [thm] |
| P34 | `AppArmor.Contracts.Labels.proxy_redirect_implies_p34` | [thm] |
| P34 | `AppArmor.Contracts.Labels.label_replace_implies_p34` | [thm] |
| P34 | `AppArmor.Contracts.Labels.proxy_share_implies_p34` | [thm] |
| P34 | `AppArmor.Contracts.Labels.aa_label_replace_implies_p34` | [thm] |
| P35 | `AppArmor.Contracts.Labels.accum_info_implies_p35` | [thm] |
| P36 | `AppArmor.Contracts.Labels.profile_cmp_differs_p36` | [thm] |
| P36 | `AppArmor.Contracts.Labels.ns_cmp_differs_p36` | [thm] |
| P36 | `AppArmor.Contracts.Labels.vec_unique_differs_p36` | [thm] |
| P36 | `AppArmor.Contracts.Labels.merge_insert_differs_p36` | [thm] |
| P39 | `AppArmor.Contracts.Tasks.change_profile_differs_p39` | [thm] |
| P39 | `AppArmor.Contracts.Tasks.handle_onexec_differs_p39` | [thm] |
| P40 | `AppArmor.Contracts.Tasks.replace_label_implies_p40` | [thm] |
| P40 | `AppArmor.Contracts.Tasks.destroy_ns_differs_p40` | [thm] |
| P40 | `AppArmor.Contracts.Tasks.remove_ns_differs_p40` | [thm] |
| P40 | `AppArmor.Contracts.Tasks.labelset_destroy_differs_p40` | [thm] |
| P41 | `AppArmor.Contracts.Tasks.change_profile_differs_p41` | [thm] |
| P41 | `AppArmor.Contracts.Tasks.wrapper_differs_p41` | [thm] |
| P41 | `AppArmor.Contracts.Tasks.profile_onexec_differs_p41` | [thm] |
| P42 | `AppArmor.Contracts.Tasks.destroy_ns_differs_p42` | [thm] |
| P42 | `AppArmor.Contracts.Tasks.remove_ns_differs_p42` | [thm] |
| P42 | `AppArmor.Contracts.Tasks.labelset_destroy_differs_p42` | [thm] |
| P43 | `AppArmor.Contracts.Tasks.restore_implies_p43` | [thm] |
| P43 | `AppArmor.Contracts.Tasks.set_hat_implies_p43` | [thm] |
| P43 | `AppArmor.Contracts.Tasks.change_hat_implies_p43` | [thm] |
| P43 | `AppArmor.Contracts.Tasks.set_onexec_differs_p43` | [thm] |
| P44 | `AppArmor.Contracts.Tasks.creds_for_exec_implies_p44` | [thm] |
| P44 | `AppArmor.Contracts.Tasks.handle_onexec_implies_p44` | [thm] |
| P44 | `AppArmor.Contracts.Tasks.hat_label_implies_p44` | [thm] |
| P44 | `AppArmor.Contracts.Tasks.pivotroot_implies_p44` | [thm] |
| P44 | `AppArmor.Contracts.Tasks.sb_pivotroot_implies_p44` | [thm] |
| P46 | `AppArmor.Contracts.Tasks.committed_implies_p46` | [thm] |
| P46 | `AppArmor.Contracts.Tasks.clear_ctx_implies_p46` | [thm] |
| P46 | `AppArmor.Contracts.Tasks.replace_label_differs_p46` | [thm] |
| P46 | `AppArmor.Contracts.Tasks.change_profile_differs_p46` | [thm] |
| P47 | `AppArmor.Contracts.Files.may_signal_implies_p47` | [thm] |
| P47 | `AppArmor.Contracts.Files.may_send_differs_p47` | [thm] |
| P47 | `AppArmor.Contracts.Files.connect_differs_p47` | [thm] |
| P47 | `AppArmor.Contracts.Files.stream_connect_differs_p47` | [thm] |
| P47 | `AppArmor.Contracts.Files.unix_file_differs_p47` | [thm] |
| P54 | `AppArmor.Contracts.Files.inherit_differs_p54` | [thm] |
| P54 | `AppArmor.Contracts.Files.revalidate_tty_differs_p54` | [thm] |
| P54 | `AppArmor.Contracts.Files.committing_differs_p54` | [thm] |
| P54 | `AppArmor.Contracts.Files.file_receive_differs_p54` | [thm] |
| P65 | `AppArmor.Contracts.Labels.destroy_differs_p65` | [thm] |
| P65 | `AppArmor.Contracts.Labels.secid_to_label_implies_p65` | [thm] |
| P65 | `AppArmor.Contracts.Labels.free_secid_implies_p65` | [thm] |
| P67 | `AppArmor.Contracts.Labels.secmark_init_differs_p67` | [thm] |

Two more theorems say what the contract of `aa_label_destroy` does agree with.

| Property | Theorem | Grade |
|---|---|---|
| P65 | `AppArmor.Contracts.Labels.destroy_frees_identifier` | [thm] |
| P65 | `AppArmor.Contracts.Labels.destroy_maps_valid` | [thm] |

## Notes for step 3

How the contracts are written:

- A permission mask is the set of its bits, and the permissions that are not
  letters are numbered by the model. The bytes that name the types of the
  serialized data are numbered by the model too, and so are the mediation classes that
  the hooks look at (the last class, the two network classes, the namespace class, the
  class of the rings) and the lengths of the addresses of a socket. No entry states
  these numbers, and none is a claim on the constants of the code.
- `aa_apply_modes_to_perms` takes the mode and the audit mode of the profile and those of
  the whole module apart, and its rows are read with the modes of the profile, the only ones
  that the intent has: a setting of the module can open, close or silence a profile whose
  own mode says otherwise. With the normal audit mode for the module the entry agrees with
  P4 (`own_audit_kept` in `Perms.v`). Every other contract that names one mode or one audit
  mode of a profile takes the one in effect (`mode_in_effect` and `audit_in_effect`), and
  its rows are about that one: what a setting of the module changes is not told there. Each
  setting is one value in a call; the entry reads it at each test, without a lock, so that
  a change in between can mix two values, which the contract does not tell.
- The contracts of the hooks and of the checks of a label take the profiles of
  the system, whose entries hold no complain or kill bits; these bits, and the quiet
  mask that the audit mode leaves, are given beside each profile. A denial becomes a
  success where all that is left of it to log is a complain bit and nothing of it a
  kill bit, in enforce mode too. The rows of P8 on the walks over a label say so. Of
  the prompt bits nothing is said there.
- The checks of packet marks and of limits have no complain bits of the policy.
- A resource that no rule names is read as one that the rules leave unspecified, in every row
  on the limits: `profile_setrlimit` lets it through, and so does each profile that
  `aa_task_setrlimit` asks. For a resource that the rules name, success needs every profile
  (`named_limits_asked` in `Hooks.v`).
- `aa_label_xaudit`, `aa_label_xprintk` and `aa_label_seq_xprint` take the answers of
  `use_label_hname` and `display_mode`, whose own contracts say how they are made. The name
  that is kept in a label is taken for its print for its own namespace without flags, as the
  entry of `aa_update_label_name` makes it. That the mode can follow the text is not told.
- For a hook, success is related to the decision of every profile; an access
  that the rules plainly allow succeeds, or fails with one of the errors listed
  for the hook. Where the entry hands on the error of a lookup of a name or of a
  socket (the mounts, the inet sockets), any error is admitted. An access that
  is let through by a mode, or silenced, is left open.
- The checks that run for every profile, unconfined or not, are apart from these
  hooks: `apparmor_uring_override_creds`, `apparmor_uring_sqpoll` and
  `aa_inet_create_perm` take the class and the permissions of each profile, and
  succeed exactly when each of these checks does. `aa_inet_create_perm` assumes
  of its caller that the label mediates the network class; the contract asks
  nothing of it, a class that is not mediated being let through.
- `apparmor_socket_create` lets an unconfined label through; for a stack of a
  confined and an unconfined profile and an inet socket the rules of both are
  asked, as `aa_inet_create_perm` does.
- The checks of the inet sockets do not look whether a label is unconfined, but whether
  it mediates the network class. By the entry of `aa_compute_profile_mediates` the mask
  of an unconfined profile never has that class, so that no rule is asked for an
  unconfined label. A profile in noexec mode, which no entry names, is counted as one
  that mediates it.
- For a connection between unix sockets the path of the one that is bound, the local
  one or the peer, is checked in the place of the labels: the contracts relate success
  to the labels when neither is bound. The leave to connect and to accept is asked too
  and is not in the cross check of the system, so that nothing is said of when a
  connection succeeds.
- The states of the identifier table have the text of a label and not its members: the
  contract of `apparmor_secid_to_secctx` takes the members beside the state.
- A check of a file after its opening, `__file_path_perm`, asks every profile of the task
  for new bits only when the label of the file is that of the task itself. When the two
  differ and every profile of the task is in the label of the file, none is asked, and new
  bits are let through without a record.
- The contracts of `__file_path_perm` and `__file_sock_perm` tell beside the result whether a
  profile was asked. For a file with a socket this is told only of a success where a profile
  of the task must have been asked; for the other cases it is left open, as the families of
  sockets differ in what they look at first.
- `process_strs_entry` tests the start of every sub-string, that of one that follows a
  colon-prefixed part too, so that an empty or a blank-led name after a namespace is an
  error. An entry that holds its terminators only leaves nothing to scan and gives the count
  1, by the bounds of the scan; the entry does not speak of that case by itself.
- For a unix socket bound to a path the file rules decide; the contracts of the
  checks of sockets say nothing of their answer. The checks of one profile
  (`profile_sk_perm` and its like) take that answer as an input, and look at the
  unix class and at the network class apart. So does `profile_create_perm`, whose socket
  is bound to nothing yet, so that it does not read the answer for a path.
- `profile_query_cb` tells a class that the rules do not mediate, which leaves the answer
  as it was, from a query that matches nothing, which adds the null permissions.
- What a profile answers to a request for the next exec or to a change of profile is one
  permission of its rules in the rows of P8 on `handle_onexec` and `aa_change_profile`,
  taken in enforce mode.
- `apparmor_bprm_creds_for_exec` takes for each profile of the label what
  `profile_transition` reads, and makes the new label of the results. For a task that has a
  label for its next exec, it takes the part that each profile gives to the label made for
  it, which the contract of `handle_onexec` tells; its row of P8 is about the other case.
- `aa_may_signal` and `apparmor_task_kill` take what `profile_signal_perm` reads for each
  profile of one end and each profile of the other. Their precondition says that the policy
  in the state of the cross check system is what these checks answer: it ties the two
  descriptions of one policy, and leaves out no call. The rows of P47 speak of that policy,
  the rows of P8 of the rules behind it. A match of the peer's label as a whole is not told
  from that of its members.
- `change_hat` tells the label that is made, or the error. A stale label, for which it goes
  on with the newest version, is given by that version. `aa_change_hat` takes that result as
  a part of its input, and which profiles were asked for the hat is told by the contract of
  `change_hat` only. In the row of P8 on `change_hat`, that a profile has a hat of the name
  is read as one permission of its rules, and so it is in the rows of P2, P3 and P4 there and
  on `build_change_hat`.
- `change_hat` and `build_change_hat` take the audit modes of the profiles and tell whether a
  record is written. A label that is made is audited, by `build_change_hat`, for each profile
  in scope. The failure to find a hat leaves no record where one name is given and no profile
  in scope is in complain mode, in every audit mode; otherwise a record is told only where
  every access is audited. Of the record of an error in the making of the label nothing is
  said.
- `aa_change_hat` tells whether a record is written for a call without a name only: the
  return from a hat leaves none, as the entry audits failures only, and a token that does
  not match leaves one where every access is audited. With names, the record of a hat that
  is chosen is that of `change_hat`. That the refusal for the restriction on privileges is
  not audited is said by the entry and not told by the contract, which has no input for it.
- `apparmor_file_open` tells, beside its result and the permissions stored, whether the check
  of the path was made, in which the access is logged. The rows of P4 and P8 are about an
  opening with the exec marker, which comes before that check. What was opened so is asked of
  the rules, if at all, by the functions of the exec.
- `audit_cb` is one contract for five callbacks: the input tells which one it is.
  `audit_policy` and `audit_iface` give what the callback appends to the record, and leave
  out the common fields and the info string.
- The callbacks that write the label of a peer or of a target (`audit_ptrace_cb`,
  `audit_net_cb`, `file_audit_cb`, `audit_uring_cb`) write it relative to the namespace of
  the subject, not to that of the reader of the log. Their entries do not name the flags of
  the print: the contracts leave open whether the namespaces below are shown, and the rows
  of P32 are about a print that shows them. The masks are given by their bits, and which
  bits a callback looks at is a part of the input. `audit_signal_cb` writes the label of
  the peer too, but its entry names no view: it is without a specification, and its row of
  P32 has no statement.
- The rows of P4 are on the checks of one profile, whose contracts tell whether a record is
  written, and on the checks of an open file, its opening and the choice of a hat. With every access audited too, a class that the rules do not mediate leaves
  none; where it is mediated each request is logged (`mediated_logged` in `Perms.v`). The
  contracts of the other hooks and checks of a whole label give the result only: what is
  logged there is what these checks log, and a label for which nothing is asked leaves no
  record. `profile_path_perm` and `unix_fs_perm` end in the check of `__aa_path_perm`,
  which has the row.
- `profile_path_link`, `profile_onexec` and `profile_transition` end in the audit of files.
  Their contracts take the audit mode of the profile and tell whether a record is written
  only where every access is audited, or where the check ends before the audit; of the
  other audit modes the contract of `aa_audit_file` speaks.
- `change_profile_perms_wrapper` audits an error only: a change of profile that the rules
  allow leaves no record there. `aa_change_profile`, its caller, audits once more at its
  end, but for a test, which stops before. Its contract tells the record of a change that is
  done and of a refusal by the rules, where every access of the profiles in scope is
  audited, and that there is none for a request without a name nor for a test that the rules
  allow; its row of P4 is about such a test. Whether a test is an access that the property
  speaks of is not settled here. Of the records of the other errors nothing is said.
- The rows of P1, P2 and P3 on `aa_do_perms` and `aa_check_perms` hold for the checks of
  one profile that end in one of the two, and are not repeated for each of them.
- For `profile_peer_perm` a record is told only where neither the unix class nor the older
  network class is mediated: there is none then.
- `aa_pivotroot` and `apparmor_sb_pivotroot` give, beside the result, the label that the
  task is given, if any.
- The entry of `aa_change_profile` does not say what a profile out of scope gives to the new
  label when the change is not a stacking one, nor for which profiles the target is stacked
  because of the restriction on privileges. The contract says only that the new label holds
  the target, and nothing but the target and the profiles of the label before; its row of
  P44 is therefore without a statement. Its row of P39 is about such a profile, which can
  be gone though its rules do not let the task change; a stacking request keeps every
  profile (`stacking_keeps` in `Tasks.v`).
- `may_change_ptraced_domain` takes the modes of the profiles of the tracer's label, and the
  answer of `aa_may_ptrace`, whose own contract says how it is made.
- `aa_replace_profiles` says of the profiles that are live after a load that each is the
  one on the list under its name, or was live before and its place on the list did not
  change: the old profile of a name is replaced, not kept beside the new one. All that
  changes is in the one namespace that the load finds or makes, as the entry lists no
  change elsewhere.
- Of a check of a socket file, success is related to the bits that are not asked
  of a peer. Which bits are, and which permissions `NET_FS_PERMS` holds, is not
  listed by the entries, and is a part of the input.
- Names are ordered as the entries do, as strings with their separator. The
  labels in the states of the label store stay in the canonical order of the
  system, component by component: there, the contracts and the entries agree on
  the members of a label, not on their order.
- `profile_cmp` and `sort_cmp` say that two profiles which share the pointer to
  their name are equal, whatever their namespaces. The comparisons, sorts and merges
  of vectors take a profile as its namespace and its name, and leave this case out.
- A label can be stale when it is inserted, or get the stale flag of its profiles, as a new
  node or in the place of an equal label. The entry of `__label_insert` says of the second case
  only that the label is replaced in the tree; that the flags are then gathered too is what the
  entry of `__label_replace` says of such a replacement. The label store makes every label it
  inserts valid, so that `aa_label_insert`, `vec_create_and_insert_label` and
  `aa_vec_find_or_create_label` are no steps of it, and are relations on its states. Of an
  equal label whose place is taken they say what the store does. `aa_label_merge` stays a run of the store: it
  merges the newest versions.
- A proxy that is led to another label takes a reference to it and drops one: the
  contract of `__aa_proxy_redirect` says which counts change, those of
  `__label_remove` and `aa_label_remove` say nothing of the counts then.
- `__aa_remove_ns` takes a namespace off its list and empties it. One that a task, a
  stack or a namespace below still refers to is there afterwards; the contract does
  not say when the others are freed.
- `destroy_ns` and `__aa_remove_ns` tell where the unconfined labels of the namespaces that go
  lead: each to that of its parent. `aa_labelset_destroy` tells the same of every label of a
  set, but for the root's. The labels of the profiles that go with a namespace are led to its
  unconfined label by `aa_label_remove`, and this is not repeated there. The rows of P42 are
  about a task that came into the namespace from its parent, has the label that is redirected,
  and goes on with the one that this label leads to. The rows of P40 on the same keys are
  about the same task: another task removed the namespace, and it did not ask for the
  change. The callers of `__aa_remove_ns` (`aa_remove_profiles`, `ns_rmdir_op`,
  `__ns_list_release`) have no such row for either property: their contracts tell which
  namespaces and profiles are left, and not where labels lead.
- The lookups under a read lock that take no reference (`__policy_find`,
  `__policy_strn_find`, `__find_child`, `__strn_find_child`, `__lookup_profile`,
  `__lookupn_profile`) give an object with its count, whatever that is. The rows of P26 say
  that the count can be zero; the memory stays while the reader is in its read section, and
  the callers that keep what they find (`aa_find_child`, `aa_lookupn_profile`) look at the
  count.
- `aa_label_remove` takes, beside the label, the unconfined label of its namespace, which the
  entry reads from the namespace. For its row of P25 a label of the store is seen as the
  loader sees a profile: it was replaced when it leads to a label of the same namespace and
  the same members, and removed when it leads to another.
- A loop that reads a location until it finds a live object is given by what it
  reads there each time; that it ends is the assumption of its entry.
- `aa_label_replace` and `__proxy_share` say of the old label that it is stale and leads
  to the new one, and nothing of the counts of the labels. The first says of every other
  label, as far as it is still there, that it stays as it is, or, when it is equal to the
  new one and the insertion takes its place, that it is stale and leads to the new one.
- `profile_path_link` and `build_pivotroot` give, beside their result, the names that were
  matched one after the other; the second look-up of the target from the first state, for
  the link-subset bit, is not among them.
- `profile_onexec` gives, beside its result, what was matched before the null transition,
  and not the texts of the label that are matched after it.
- `aa_path_perm`, `profile_path_perm` and `unix_fs_perm` take the socket condition: the
  flag, which the last one always sets, and which profiles mediate the unix sockets. The
  other flags are left out. The rows of P1 and P4 on `__aa_path_perm` are about that
  condition: with it, a profile that does not mediate the unix sockets lets through,
  without a record, what its file rules leave unspecified. Without it the check agrees
  with both properties (`path_perm_refuses` and `path_perm_logs` in `Perms.v`).
- `aa_label_strn_parse` and `aa_label_parse` take the set-up of the vector for an
  allocation, whose error is -ENOMEM: the entry names a set-up error and does not give its
  code.
- `change_profile_perms` hands on the result of `label_match`: when the label does not
  match as a whole, the request is asked of the accumulated permissions of its members,
  and it can be refused though each member gives it.
- The contracts of `policy_update`, `profile_load`, `profile_replace` and
  `profile_remove` take what the data of the user stands for, the set of profiles or the
  name; the permission mask, which the first is given, is not among their inputs.
- `seq_show_profile` says which name of a namespace is printed, and not the mode.
- The denial of `profile_transition` holds where the name of the executable could be
  made; its row of P1 is about a name that could not.
- A name whose component holds the separator is no name; the model does not
  exclude it, and breaks the tie between two such lists that have one text.
- The machines of a profile and the verification of their states are apart: the
  result of `aa_unpack` and `verify_profile` holds the machines as they are.
- Several contracts give a part of what the entry says, with a comment: the
  masks of `aa_perms_accum` and `aa_perms_accum_raw`, the audit and quiet bits of
  `compute_fperms_user` and `compute_fperms_other`, `update_sk_ctx`,
  `__replace_profile`, `find_attach`, the info string and the error of
  `audit_pre`, the mode in the text of a label.
- Of the link-subset permission, the entry of `profile_path_link` says both that
  the permissions of the link are cut down to those of the target and that a link
  that exceeds them is denied. The contract holds only the test of the exec
  indexes, which both readings have.
- The functions that write text into an audit buffer, those that plug into the
  virtual file system, and the unit tests are mostly without a specification.

Results that look unusual, besides the oddities:

- `aa_audit_file` answers a refusal without a record when the denied bits are
  quieted, in complain mode too; `aa_check_perms` does the same.
- `aa_change_profile` can return an error after the label for the next exec was
  set: when a tracer refuses the change and a profile in scope is in complain
  mode.
- `vec_create_and_insert_label` gives the label of a single profile without a look
  at whether it is outdated.
- `aa_policy_admin_capable` follows the view of the label's namespace, and
  `aa_policy_view_capable`, on which it rests, looks at the current task and not
  at the credentials given.
- `aa_audit` turns the error of a complain profile into a success for an explicit
  denial too, on the path of files; on the path of `aa_check_perms` an explicit
  denial stays one.
- `profile_capable` leaves no record when the caller asks for no audit, but where what is
  asked is a complain bit; with every access audited too.
- A file that an unconfined task opened passes `aa_file_perm` for every task.
- `param_set_aacompressionlevel` and `param_set_aauint` adjust the value even
  when the text was refused.
- `ns_mkdir_op` and `ns_rmdir_op` ask for the leave to manage policy and act on the
  namespace of the directory. `aa_may_manage_policy` gives leave only for the namespace of
  the label or one below it, but the entries of its callers do not say which namespace
  they hand to it: the contracts admit any, that of the task itself too.
- `aa_inet_file_perm` leaves the bits asked of a peer unasked when the socket has no peer
  address.
- `aa_inet_accept_perm` maps the address before it looks whether the label mediates the
  class, by its description, and gives zero for a class that is not mediated, by its
  output. The contract admits both results for such a label, an unconfined one too: zero,
  or the error of the mapping. Its rows of P7 and P12 are about that error.
- `rawdata_open` asks whether the task may view policy, and does not say of which
  namespace; the data can be that of another one.
- `aa_update_label_name` writes the name into a label that is in use, once.
- The checks of files read the allow mask only: `__aa_path_perm` and `profile_path_link`,
  and so all that is built on them (`profile_path_perm`, `aa_path_perm`, `aa_path_link`,
  `common_perm` and its callers, `unix_fs_perm`, `apparmor_file_open`,
  `__file_path_perm`). What the rules both allow and deny is let through, in enforce mode
  too, where the system denies it (`overlap_let_through` in `Hooks.v`); `verify_perm`
  refuses such a record when policy is loaded.
- `param_set_audit`, `param_set_debug` and `param_set_mode` refuse a missing value before
  they look at the capability; their contracts have no input for it.
- `param_get_aaintbool` makes no check of who reads it, and
  `param_set_aaintbool` does not look whether the module is enabled.
- `aa_sock_msg_perm`, `apparmor_socket_connect`, `apparmor_socket_recvmsg` and
  `apparmor_socket_sendmsg` ask nothing for a unix socket; their rows of P8 say so. Other
  hooks (`apparmor_unix_stream_connect`, `apparmor_unix_may_send`) check the peers of one.
- `is_profile_priv_restricted_to_stack`: under a setting, a change asked by the unconfined
  profile of a namespace, for a task without the capability, becomes a stacking one. Such a
  change is not refused, so that no row of P7 is written, but the task keeps its profile.
- A cross check can refuse an unconfined sender, through the profile of the other
  end; P7 and P47 meet there. The `differs` rows of P7 on signals and unix sockets say
  so. For tracing it can not: `profile_tracee_perm` lets an unconfined tracer through.
- Many checks of one profile have no way out for an unconfined one (`profile_uring`,
  `match_mnt`, `profile_umount`, `profile_path_link`, `aa_profile_af_perm`,
  `profile_setrlimit`, `aa_secmark_perm`, `aa_profile_capget`, `aa_do_perms`,
  `profile_ptrace_perm`, `match_label`): whether one gets there is a matter of the callers.
  `profile_tracer_perm` and `profile_tracee_perm` let an unconfined profile through before
  they call `profile_ptrace_perm`. For `profile_path_link`, `profile_setrlimit`,
  `aa_secmark_perm` and `aa_profile_capget` the callers in the outline ask the confined
  profiles only; those of the mounts ask every profile.
- `aa_change_hat` fails for an unconfined label none of whose profiles in scope has
  children. There is then no hat to change to; the row of P7 reads the failure as a
  request that is refused.
- `handle_onexec`, `aa_change_profile` and `change_hat` ask only the profiles in scope. The others are
  not asked for the request, whatever their rules say. `query_label` does the same in
  view-only mode; otherwise it asks every profile, and its answer agrees with P8
  (`query_all_asked` in `Spaces.v`).
- `apparmor_capget` cuts the sets by what `aa_profile_capget` gives, which holds the
  complain bits with the allow bits: a capability that a complain bit of the policy leaves
  is reported for an enforce profile too.

Where a contract follows the outline and the intent says something else:

- No entry makes a default profile with a namespace; the intent says that one is
  made. The creation of a namespace is therefore no step of the namespace
  system, and is a relation on its states.
- The modes that the entries name are enforce, complain, kill, unconfined and
  user, with a separate audit mode. The intent has audit and noexec modes, and
  no user mode.
- An entry outdates a label without inserting the one that takes its place, or
  takes a stale label out of the tree. The label store does both in one step.
- A change of hat clears the label for the next exec, and so does the return from
  a hat. The confinement system keeps it.
- A message of a unix socket can be let through by the file rules, without the
  cross check: `apparmor_unix_may_send` is therefore no step of the cross check
  system.
- What `audit_pre`, `audit_cb`, `audit_policy`, `audit_iface` and the callbacks that write
  the label of a peer or of a target write of a namespace is the leak through audit logs
  that section 4 of the intent notes.
- The unconfined profile of a namespace is on the profile list in the states of the
  loader, and `aa_replace_profiles` refuses an image of its name for that reason. The
  entries say that an immutable profile that is found is not replaced, and not whether
  the lookup finds this one.
- In the `differs` rows of P25, a profile that was replaced and not removed leads to
  the end of its replacements, as in the system; these rows are about a removed one.
  The agreement for a replaced one is the row of `__aa_proxy_redirect`, on labels.
- `__label_remove`, `__label_replace` and `__aa_proxy_redirect` mark a label stale, and
  their entries do not name the table of identifiers; `aa_label_destroy` frees the
  identifier. Read together, they let an identifier lead to a stale label in between. In
  the system a label leaves the table in the step that makes it stale, so that no state it
  reaches shows this. The contract of `aa_secid_to_label`, like those of `aa_alloc_secid`,
  `apparmor_secid_to_secctx` and `apparmor_secmark_init`, takes the states of the system, and
  its row of P65 is an `implies` for that reason only: the entry itself makes no test. An
  earlier version of this model had a `differs` row there, on a state that the system does not
  reach. Whether a stale label can be given for an identifier is a question on the code that
  this row does not settle.
- `aa_label_destroy` erases the entry at the identifier of the label, and the system every
  entry that leads to the label. The `differs` row of P65 there is about an identifier of an
  outdated label, which the system leads to the label that took its place: when that one is
  destroyed, the entry leaves the former identifier as it is. That identifiers are led on so
  is said by the system and by no entry of the outline: `aa_alloc_secid` and `aa_free_secid`
  alone write the table there. Where only its own identifier leads to the label, the contract
  agrees with P65 (`destroy_maps_valid` in `Labels.v`), and that identifier maps to nothing in
  every case (`destroy_frees_identifier`).
- `aa_free_secid` erases one entry of the table and touches no label; the system erases entries
  only in the step that destroys their label. It is therefore no step of the table, and is a
  relation on its states, on which P65 holds.
- The contract of `aa_label_destroy` takes a label that no object holds through an identifier,
  for its assumption that no other code uses the label, and does not ask that its count is
  zero. The label is no label of the table's state afterwards; that its memory is freed by
  `aa_label_free`, and not there, is not told by these states.
- `policy_update` and the functions of the three files (`profile_load`,
  `profile_replace`, `profile_remove`) act on the namespace they are given; as for the
  directories of namespaces, their entries do not say that the leave to manage policy is
  asked for that one.
- The mark that `apparmor_secmark_init` fills is taken for a kernel object on which
  an identifier is placed.

Conditions of the caller that several keys share:

- the lock of a namespace: `__aa_create_ns`, `__aa_find_or_create_ns`,
  `__aa_remove_ns`, `__add_profile`, `__remove_profile`, `__replace_profile`,
  `__lookup_replace`, `__labelset_update`, `__label_update`, the functions that
  make and remove the files of profiles and namespaces;
- the write lock of a label set: `__label_insert`, `__label_remove`,
  `__label_replace`, `__aa_proxy_redirect`, `__proxy_share` (`aa_label_replace` and
  `aa_update_label_name` take it themselves);
- a read section, or the lock that stands for it: `__policy_find`,
  `__find_child`, `__lookup_profile`, `__aa_find_ns`, `__aa_lookupn_ns`, and the
  functions that take a reference only when one is left;
- a reference owned: every function that takes one more reference without a test,
  and every function that drops one;
- tables that were verified: the matches of `aa_dfa_match` and its like, which
  start in the first state, in a start state of the policy, or where an earlier
  match ended;
- the context of the current task: `aa_change_hat`, `aa_change_profile`,
  `aa_replace_current_label`, `aa_set_current_hat`, `aa_set_current_onexec`,
  `aa_restore_previous_label`;
- no interrupt context: the hooks of sockets;
- policy that the caller may manage: `aa_replace_profiles`, `aa_remove_profiles`.

Kinds of oddities, when it helps triage:

- memory or reference: `aa_alloc_root_ns`, `apparmor_secctx_to_secid`,
  `apparmor_current_getlsmprop_subj`, `apparmor_task_getlsmprop_obj`,
  `apparmor_init`, `label_merge_insert`, `unpack_perms_table`, `update_sk_ctx`,
  `aa_create_aafs`, `destroy_buffers`;
- decision: `aa_unix_file_perm`, `apparmor_file_open`, `profile_onexec`,
  `aa_set_current_onexec`, `aa_profile_capget`, `aa_lookupn_profile`,
  `aa_compute_profile_mediates`, `aa_policy_view_capable`, `aa_apply_modes_to_perms`;
- result code: `unpack_tag_headers`, `unpack_tags`, `aa_audit_rule_match`,
  `param_set_aauint`;
- unused input: `aa_umount`, `__unix_needs_revalidation`, `label_compound_match`,
  `end_current_label_crit_section`, `is_profile_priv_restricted_to_stack`;
- order or lookup: `__create_missing_ancestors`, `next_name`, `verify_perms`,
  `ns_revision_read`, `match_mnt_flags`.
