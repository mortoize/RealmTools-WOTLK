# Feature coverage and evidence

Version0.4.0-alpha2 targets original3.3.5a/12340, Lua5.1. Evidence is obtained from the TOC-ordered candidate and extracted installer. Native game acceptance is separate; the historical229native scenarios are not marked passed by these models.

| Requirement | Evidence |
|---|---|
| All current GM paths have fixed typed routes | `NativeFormTests.test_all709_native_paths_have_unique_routes_and_bounded_lazy_groups`; `test_every_native_subform_can_encode_its_reviewed_types_into_a_bounded_fixed_prefix` |
| Actual forms/pooling without a request storm | `NativeFormTests.test_every_form_renders_actual_controls_without_network_or_unbounded_pool_growth` |
| Native field grammar, legacy account/Treasure/world-bot forms and destructive review | `NativeFormTests.test_native_build_uses_fixed_prefix_and_actual_parameter_types`; `test_legacy_treasure_waypoint_bg_and_random_bot_forms_are_structured`; `test_destructive_routes_require_exact_confirmation_and_passwords_must_match` |
| Profession ranks are separate from recipe grants and current/max | `ServerModuleTests.test_all88_rank_spells_are_available_without_recipe_or_riding450_side_effect`; `test_rank_review_keeps_selected_guid_and_does_not_set_skill_implicitly` |
| Editable composition includes existing humans and preserves intended Spec variety | `TeamTests.test_party_plan_counts_player_and_preserves_existing_humans`; `test_raid25_suggestion_keeps_spec_variety_as_intent_not_verified_roles`; `test_all_supported_player_class_roles_can_adapt_every_suggested_profile` |
| Serial Party/Raid creation waits for native membership | `TeamTests.test_serial_party_build_requires_a_group_join_and_fresh_bot_readback`; `test_serial_raid_build_observes_native_party_to_raid_conversion`; `test_full_raid25_recruits24_unique_members_with_no_extra_request_at_capacity` |
| Optional preparation touches only new recruits | `TeamPreparationTests.test_entire_party_prepares_only_four_new_bots_and_waits_for_each_completion`; `test_preview_guid_must_match_native_group_player_low_guid_before_apply`; `test_failed_or_uncertain_preparation_never_recruits_another_bot` |
| FF preview binds profile/identity/age and shows a meaningful review | `FastForwardTests.test_preview_age_profile_and_identity_are_rechecked_before_send`; `test_apply_review_contains_native_caps_profile_and_planned_equipment_without_claiming_ai_readiness`; `test_preview_rejects_duplicate_slots_talents_excess_points_and_invalid_enhancement_shape` |
| DM/NPC choices are current, explicit and once only | `ServerModuleTests.test_gossip_choice_is_once_and_uses_original_native_index`; `test_gossip_changed_guid_menu_actor_and_close_invalidate_review`; `test_npc_ui_keeps_native_text_prices_and_dispatches_original_option_on_click` |
| Global DM status is distinct from own active run | `ServerModuleTests.test_global_status_does_not_claim_own_run_and_gear_command_is_readonly`; `test_active_expedition_latch_survives_temporary_exit_and_blocks_team_guard` |
| InspectData owns capture and native queue; GS/GLS stay distinct | `InspectAdapterTests.test_actual_native_bundle_keeps_gs_gls_build_and_profession_provenance_separate`; `test_explicit_request_is_handed_to_native_owner_queue_without_parallel_inspect`; `test_missing_incompatible_and_replaced_owner_block_without_taking_over` |
| Partial/stale native metrics do not become readiness or zero | `InspectAdapterTests.test_partial_mismatched_dirty_and_incomplete_metrics_stay_unknown_not_zero`; `test_native_profession_fingerprint_change_invalidates_old_metric_values` |
| Native profile fonts, input hierarchy and bounded layout | `UILayoutTests.test_small_viewport_clamps_window_and_reflows_controls_without_idle_update`; `test_raw_input_uses_native_background_parent_and_recovers_after_pool_parent_level_change`; `test_profile_font_size_applies_to_dropdown_values_and_input_geometry_on_media_rebuild` |
| Visible UI clock does not send requests or survive pool reuse | `FastForwardTests.test_visible_preview_clock_expires_without_sending_or_rebuilding_and_releases_on_navigation` |

| Native empty buttons bind their own FontString before styling | `CompactUITests.test_empty_native_button_font_is_explicitly_bound_before_styling_and_reuse` |
| Native ElvUI options grammar and all own pages/locales | `NativeOptionsTests.test_native_registry_rejects_legacy_group_dialogcontrol_but_accepts_fixed_entire_tree`; `test_actual_dialog_feeds_every_own_page_after_locale_rebuild_with_native_groups` |
| Own gold sections restore native widget ownership | `NativeOptionsTests.test_native_group_style_lease_restores_callback_border_and_does_not_style_foreign_tree` |
| Launcher survives options failure and late Minimap | `LauncherTests.test_launcher_initializes_before_options_failure_without_server_requests`; `test_late_minimap_creation_recovers_on_native_world_event_without_polling` |
| Native GM checkbox, both ways, no server GM command | `CompactUITests.test_native_checkbox_toggles_both_ways_without_gm_command_or_authority` |
| Compact migration and bounded workspaces | `CompactUITests.test_layout_migrates_once_keeps_recovery_and_respects_small_screen`; `test_module_local_workspaces_reuse_frames_without_queries_and_restore_only_valid_pages` |
| Typed/selected/self context without selecting another unit | `CompactUITests.test_target_scope_self_selected_named_never_selects_or_keeps_vanished_target` |
| Native picker values/arrows/all options, stale lease and dismissal | `CompactUITests.test_picker_shows_native_value_arrow_scrolls_all_options_and_rejects_reused_lease`; `test_picker_escape_outside_click_navigation_and_profile_fonts_release_it` |
| Incoming data preserves editing, picker and review | `CompactUITests.test_incoming_data_preserves_focused_text_picker_and_open_review` |
| Bot selection/filter/control targets exact checked GUIDs | `CompactUITests.test_bot_selection_is_guid_bound_filter_is_local_and_controls_use_only_checked_bots` |
| Original32px launcher, direct click/settings and no menu | `LauncherTests.test_original_full32_icon_has_provenance_and_runtime_payload`; `test_native_launcher_direct_left_toggle_right_settings_has_no_menu_or_idle_update` |
| Native LDB and Carbonite handoff, absence and owner return | `LauncherTests.test_actual_ldb_absence_incompatible_and_return_preserves_one_native_icon`; `test_actual_carbonite_dock_register_place_release_preserves_direct_bindings` |
| Botbar has explicit recipients and no idle poll | `LauncherTests.test_botbar_requires_explicit_selection_survives_main_close_without_polling` |

The complete current test list and per-case outcomes are produced in the source/ZIP JUnit and JSON reports. Tests for native money guards, sensitive result privacy, bot observations/control, invitation ownership, reload recovery, malformed data, Stop and queue boundaries are part of the same mandatory suite; absence or skips fail CI.

`Development/native-input.json` records reviewed handler/field/permission/source facts. `catalog-input.json` records the public index; generators reject coverage drift. The fresh source inventory contains665Core +44module paths. The original R6 list had708; `dm gear` is the additional native route. Source registration is not proof of runtime permission or a compatible running server.

No native CPU/FPS or universally best comp claim is made. Closed-window code does not poll the command catalog, Item database or inspect service. Explicit requests, active serial jobs, private-result expiry and the visible1Hzpreview label are separate bounded work. Lists/pages and caches have fixed limits documented in the runtime architecture.

R8 evidence (native client acceptance remains separate):

| Requirement | Evidence |
|---|---|
| Direct actions and automatic cold login | `ActionFlowTests.test_login_discovers_once_without_mutations_and_releases_idle_driver`; `test_first_gm_click_waits_for_active_ping_then_sends_before_background_probes`; `test_money_uses_original_native_command_without_server_extension` |
| Native repeated-ID TalentSteps | `FFProtocolTests.test_real_native_paladin_and_priest_blueprints_accept_repeated_talent_ids`; `test_client_samples_all31_profiles_and_levels_preserve_point_steps` |
| Own DK, stale forms, bounded name/status reads | `R8FlowTests.test_own_death_knight_uses_native_class_token_and_direct_apply`; `test_discovery_retains_one_apply_and_aborts_if_form_changes`; `test_queued_watch_stops_after_five_reads_and_disabled_module_sends_nothing` |
| Account migration and character-switch completion | `FFStorageTests.test_legacy_migration_is_idempotent_and_preserves_newer_account_state`; `R8FlowTests.test_reload_resumes_only_four_read_watches_and_completed_job_does_not_replay` |

## R11/R12 automatic access and basic administration

See [the implemented behavior](../Planning/R11_R12_IMPLEMENTATION_HU.md). The existing714 reviewed-form catalog is retained; new dedicated PB inventory/four-action and PB/DM account-access workflows use the current native endpoints. Broader PB automation remains outside the addon. Visibility is automatic and shared across all entry points; the server remains authoritative. Source/installer models do not establish native game acceptance.
