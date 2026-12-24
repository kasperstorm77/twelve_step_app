import 'package:material_ui/material_ui.dart';

final Map<String, Map<String, String>> localizedValues = {
  'en': {
    'app_title': '4th Step Inventory',
    'form_title': 'Form',
    'entries_title': 'Entries',
    'settings_title': 'Settings',
    'general_settings': 'General settings',
    'data_management': 'Data management',
    'export_json': 'Export to JSON',
    'export_csv': 'Export to CSV',
    'csv_saved': 'CSV saved to',
    'import_json': 'Import from JSON',
    'clear_all': 'Clear All Data',
    'privacy_policy': 'Privacy policy',
    'open_page_failed': 'Could not open the page',
    'cancel': 'Cancel',
    'confirm_clear': 'Clear all data?',
    'delete_entry': 'Delete Entry',
    'delete_confirm': 'Are you sure you want to delete this entry?',
    'delete': 'Delete',
    'edit_entry': 'Edit Entry',
    'entry_deleted': 'Entry deleted successfully',
    'filter_entries': 'Filter entries...',
    'no_matching_entries': 'No matching entries',
    'order': 'Order',
    'my_take': 'My take',
    'shortcomings': 'Shortcomings',
    'affect_my': 'Affects my',
    'i_am': 'I Am',
    'i_am_definitions': 'I Am - Definitions',
    'add_i_am': 'Add I Am',
    'edit_i_am': 'Edit I Am',
    'delete_i_am': 'Delete I Am',
    'i_am_name': 'I Am - Name',
    'reason': 'The Cause',
    'reason_to_exist_optional': 'Reason to exist',
    'select_i_am': 'Select I Am',
    'remove_i_am': 'Remove this I Am',
    'already_added': 'Already added',
    'confirm_delete_i_am': 'Delete this I Am definition?',
    'i_am_name_required': 'I Am name is required',
    'search': 'Search',
    'select_app': 'Select App',
    'save_changes': 'Save Changes',
    'add_entry': 'Add Entry',
    'cancel_edit': 'Cancel Edit',
    'discard_unsaved_entry':
        'If you open this entry, the text you have not saved is lost.',
    'discard': 'Discard',
    // App names and descriptions
    'app_fourth_step_name': '4th Step Inventory',
    'app_fourth_step_desc': 'Resentment inventory',
    'app_eighth_step_name': '8th Step Amends',
    'app_eighth_step_desc': 'List of persons to make amends to',
    'app_evening_ritual_name': 'Evening Ritual',
    'app_evening_ritual_desc': 'Daily evening reflection and inventory',
    'app_morning_ritual_name': 'Morning Ritual',
    'app_morning_ritual_desc': 'Daily morning meditation and prayer routine',
    'app_gratitude_name': 'Gratitude',
    'app_gratitude_desc': 'Daily gratitude journal',
    'app_agnosticism_name': 'Agnosticism',
    'app_agnosticism_desc':
        'What I haven\'t given to God & corrective attitudes',
    'app_notifications_name': 'Notifications',
    'app_notifications_desc': 'Reminders, alerts, and nudges',
    'sync_google_drive': 'Sync with Google Drive',
    'sign_in_google': 'Sign In with Google',
    'signing_in': 'Signing in...',
    'checking_backups': 'Checking for backups...',
    'sign_out_google': 'Sign Out Google',
    'keep_local': 'Keep Local',
    'sync_failed': 'Sync failed',
    'drive_sign_in_again': 'Please sign in with Google again',
    'drive_no_access':
        'The app has no access to Google Drive. Sign out, sign in again and tick the box for Google Drive on Google\'s page.',
    'drive_no_connection': 'No connection to Google Drive',
    'sync_off': 'Sync is off',
    'newer_data_available': 'Newer Data Available',
    'newer_data_prompt':
        'Google Drive has newer data than this device. Fetch it to replace the data on this device. Keep Local keeps what is here, and it becomes the newest backup.',
    'warning': 'Warning',
    'continue': 'Continue',
    'drive_upload_success': 'Backed up to Google Drive',
    'no_entries': 'No entries',
    'fetch': 'Fetch',
    'fetching_data': 'Fetching data from Google Drive...',
    'select_restore_point_drive': 'Select Restore Point (Cloud)',
    'select_restore_point_local': 'Select Restore Point (Local)',
    'restore_point_latest': 'latest',
    'restore_from_backup': 'Restore from Backup',
    'no_backups_available': 'No backups available',
    'no_backup_found': 'This backup is no longer there',
    'local_backup_note':
        'Local backups are stored on this device. Sign in to Google Drive for cloud backup.',
    'create_local_backup': 'Create Local Backup',
    'backup_created': 'Backup created successfully',
    'backup_failed': 'Backup failed',
    'part_tooltip':
        'Have I been Selfish, dishonest, self-seeking or frightened?',
    'close': 'Close',
    'edit': 'Edit',
    'switch_app': 'Switch App',
    'refresh_backups': 'Refresh backups',
    'delete_all_backups': 'Delete All Backups',
    'confirm_delete_all_backups':
        'This will delete ALL backup files from Google Drive. This action cannot be undone. Continue?',
    'sign_in_to_enable_sync': 'Sign in with Google to enable sync',
    'cannot_delete_i_am_in_use':
        'Cannot delete "%name%" because it is still used. Entries: %count%.\n\nPlease remove or change the I Am where it is used first.',
    'resentment': 'I\'m resentful at',
    // 4th Step Category labels
    'category': 'Category',
    'category_resentment': 'Resentments',
    'category_fear': 'Fear',
    'category_harms': 'Harms (not sexual)',
    'category_sexual_harms': 'Harms (sexual)',
    // Resentment category (default)
    'resentment_field1': 'I\'m resentful at',
    'resentment_field2': 'The cause',
    // Fear category
    'fear_field1': 'I\'m fearful of',
    'fear_field2': 'Why do I have the fear?',
    // Harms category
    'harms_field1': 'Who did I hurt?',
    'harms_field2': 'What did I do?',
    // Sexual harms category
    'sexual_harms_field1': 'Who did I hurt?',
    'sexual_harms_field2': 'What did I do?',
    // Common fields (same for all categories)
    'affects_my': 'Affects my',
    'my_part': 'My part',
    'shortcoming_field': 'Shortcoming(s)',
    // Tooltip for column 3 (Affects my) - varies by category
    'affects_my_tooltip_resentment':
        'Which part of self caused my resentment?\n\nWas it my self-esteem, my security, my ambitions, my personal or sex relations that had been interfered with?',
    'affects_my_tooltip_fear':
        'Which part of self caused my fear?\n\nWas it my self-esteem, my security, my ambitions, my personal or sex relations that had been interfered with?',
    'affects_my_tooltip_harms':
        '1. Did I arouse jealousy?\n2. Did I arouse suspicion?\n3. Did I arouse bitterness?',
    'affects_my_tooltip_sexual_harms':
        '1. Did I arouse jealousy?\n2. Did I arouse suspicion?\n3. Did I arouse bitterness?',
    // Table view generic headers
    'field1_header': 'Who/What',
    'field2_header': 'Cause/Action',
    // 4th Step settings
    'fourth_step_compact_view': 'Compact view',
    'fourth_step_compact_view_desc': 'Show a condensed overview in the list',
    // 4th Step compact view prefixes (include ':' in the localized text)
    'compact_prefix_resentment': 'Resentment:',
    'compact_prefix_fear': 'Fear:',
    'compact_prefix_harms': 'Harm:',
    'compact_prefix_sexual_harms': 'Harm:',
    'compact_prefix_cause': 'Cause:',
    'compact_prefix_why': 'Why:',
    'compact_prefix_what': 'What:',
    // Error and status messages
    'failed_load_backups': 'Failed to load backups',
    'fetch_failed': 'Fetch failed',
    'fetch_incomplete':
        'The data could not be restored, and your own data could not be put back in full. Open Data Management and restore a backup.',
    'json_saved': 'JSON saved to',
    'export_failed': 'Export failed',
    'import_failed': 'Import failed',
    // Importing a backup written by the Emotional Sobriety app
    'import_foreign_title': 'Import from Emotional Sobriety',
    'import_foreign_message':
        'This file was written by the Emotional Sobriety app. Only the data '
        'both apps share can be imported.',
    'import_foreign_replaced': 'These datasets will be replaced:',
    'import_foreign_ignored': 'Ignored (this app has no place for them):',
    'import_foreign_kept':
        'Everything else on this device is kept. A safety backup is taken '
        'first.',
    'import_foreign_unsupported':
        'This backup was written by an app this version cannot import.',
    'import_skipped_records':
        'Records that could not be read and were skipped: %count%',
    'dataset_i_am_definitions': 'I Am definitions',
    'dataset_entries': '4th Step entries',
    'dataset_agnosticism': 'Barrier/Power pairs',
    'dataset_morning_ritual_items': 'Morning Ritual items',
    'dataset_morning_ritual_entries': 'Morning Ritual history',
    'dataset_workshop_progress': 'Workshop progress',
    'dataset_morning_ritual_draft': 'Morning Ritual in progress',
    'dataset_emotional_sobriety_settings': 'Emotional Sobriety settings',
    'sign_in_failed': 'Sign-in failed',
    'sign_in_cancelled': 'Sign-in failed or cancelled',
    'fetch_success_count':
        'Restored: %entries% inventory, %iams% I Am, %people% people, %reflections% reflections, %gratitude% gratitude, %agnosticism% barriers, %ritualItems% ritual items, %ritualEntries% ritual entries, %notifications% notifications',
    'save_json_export': 'Save JSON Export',
    'help': 'Help',
    'information': 'Information',
    'help_not_available': 'Help content not available for this app.',
    'clear_warning':
        'This deletes everything you have written, in every tool, from this device. A local backup is made first, and backups in Google Drive are kept.',
    'all_cleared': 'All data cleared',
    'clear_failed': 'The data could not be cleared',
    // Language names (keep as-is, these are proper nouns)
    'lang_english': 'English',
    'lang_danish': 'Dansk',
    'yes': 'Yes',
    'allow': 'Allow',
    'not_now': 'Not now',
    'no': 'No',
    'morning_ritual_timer_early_complete_title': 'Are you sure?',
    'morning_ritual_timer_early_complete_message':
        'Meditation is good for you?',
    'morning_ritual_alarm_settings': 'Alarm settings',
    'morning_ritual_alarm_vibrate': 'Vibrate',
    'morning_ritual_alarm_sound': 'Sound',
    'morning_ritual_alarm_sound_choice': 'Sound type',
    'morning_ritual_alarm_sound_default': 'Default',
    'morning_ritual_alarm_sound_notification': 'Notification',
    'morning_ritual_alarm_sound_alarm': 'Alarm',
    'morning_ritual_alarm_sound_ringtone': 'Ringtone',
    'morning_ritual_alarm_sound_desktop_note':
        'On desktop the timer ends with a short system alert instead — this choice applies on phones and tablets.',
    // 8th Step Amends
    'eighth_step_title': '8th Step list',
    'eighth_step_yes': 'Yes',
    'eighth_step_no': 'No',
    'eighth_step_maybe': 'Maybe',
    'add_person': 'Add Person',
    'edit_person': 'Edit Person',
    'delete_person': 'Delete Person',
    'person_name': 'Name',
    'amends': 'Amends',
    'amends_needed': 'Amends Needed',
    'amends_done_question': 'Amends Done?',
    'column': 'Column',
    'confirm_delete_person': 'Delete this person?',
    'person_name_required': 'Name is required',
    'optional': 'Optional',
    'import': 'Import',
    'upload_to_drive_manual': 'Upload to Google Drive (Manual)',
    'import_warning':
        'The data in the file or backup will REPLACE your current data in every tool it covers, not only the one you are in.\n\nMake sure you have exported your current data first!\n\nContinue?',
    // Evening Ritual
    'evening_ritual_title': 'Evening Ritual',
    'evening_ritual_form_tab': 'Today',
    'evening_ritual_list_tab': 'History',
    'reflection_type_resentful': 'I was resentful towards',
    'reflection_type_selfish': 'I was selfish when',
    'reflection_type_dishonest': 'I was dishonest when',
    'reflection_type_afraid': 'I was afraid when',
    'reflection_type_apology_owed': 'I owe an apology to',
    'reflection_type_kept_to_myself': 'I kept to myself (should have shared)',
    'reflection_type_kind_loving': 'I was kind and loving toward',
    'reflection_type_could_do_better': 'I could have done better by',
    'reflection_type_gods_forgiveness': 'God\'s forgiveness (what I ask for)',
    'reflection_type_corrective_measures':
        'Corrective measures (what will I do tomorrow)',
    'add_reflection': 'Add Reflection',
    'reflection_detail': 'Detail',
    'thinking_focus_question': 'Where was my attention focused today?',
    'thinking_self': 'Thinking of myself',
    'thinking_others': 'Thinking of others',
    'slider_completely_self': 'Completely Self-Focused',
    'slider_mostly_self': 'Mostly Self-Focused',
    'slider_leaning_self': 'Leaning Self-Focused',
    'slider_balanced': 'Balanced',
    'slider_leaning_others': 'Leaning Others-Focused',
    'slider_mostly_others': 'Mostly Others-Focused',
    'slider_completely_others': 'Completely Others-Focused',
    'reflection_saved': 'Reflection saved',
    'no_reflections': 'No reflections yet',
    'no_reflections_hint':
        'Tap the calendar to add your first evening reflection',
    'delete_reflection': 'Delete Reflection',
    'delete_reflection_confirm': 'Delete this reflection?',
    'select_reflection_type': 'Select reflection type',
    'past_date_read_only':
        'This date is in the past and cannot be edited. Only today\'s entry can be modified.',
    'delete_day': 'Delete All Reflections',
    'confirm_delete_day':
        'Delete everything from {date}? Reflections: {count}.',
    'confirm_delete_day_slider_only':
        'Delete everything from {date}? There is only the answer to where your attention was.',
    'day_deleted': 'All reflections deleted',
    // Gratitude
    'gratitude_title': 'Gratitude',
    'gratitude_today_tab': 'Today',
    'gratitude_view_tab': 'View',
    'gratitude_today_subtitle': 'What are you grateful for today?',
    'gratitude_edit_entry': 'Edit Gratitude',
    'gratitude_towards_label': 'Gratitude towards',
    'gratitude_towards_hint': 'Person, place, or thing',
    'gratitude_for_label': 'Grateful for',
    'gratitude_for_hint': 'What about them are you grateful for?',
    'gratitude_no_entries': 'No gratitude entries yet',
    'gratitude_no_entries_today': 'No gratitude entries for today',
    'gratitude_no_entries_hint':
        'Start your gratitude journal in the Today tab',
    'gratitude_entries_count': 'Entries: %d',
    'gratitude_delete_title': 'Delete Gratitude',
    'gratitude_delete_confirm': 'Delete this gratitude entry?',
    'update': 'Update',
    'add': 'Add',
    // Agnosticism
    'agnosticism_title': 'Agnosticism',
    'agnosticism_paper_tab': 'Paper',
    'agnosticism_archive_tab': 'Archive',
    'agnosticism_barriers_title': 'Not given to God',
    'agnosticism_powers_title': 'God-given corrective attitude',
    'agnosticism_flip': 'Flip Paper',
    'agnosticism_add_pair': 'Add Pair',
    'agnosticism_edit_pair': 'Edit Pair',
    'agnosticism_empty_paper': 'No pairs yet.\nTap "Add Pair" to start.',
    'agnosticism_empty_archive': 'No archived pairs yet',
    'agnosticism_barrier': 'Not given to God',
    'agnosticism_power': 'Corrective attitude',
    'agnosticism_barrier_hint': 'What have I not surrendered to God?',
    'agnosticism_power_hint': 'What God-given attitude corrects this?',
    'agnosticism_barrier_required': 'This field is required',
    'agnosticism_fear': 'Connected fear',
    'agnosticism_fear_hint': 'What fear or reason is connected?',
    'agnosticism_fear_required': 'This field is required',
    'agnosticism_power_required': 'This field is required',
    'agnosticism_update': 'Update',
    'agnosticism_add': 'Add',
    'agnosticism_archive': 'Archive',
    'agnosticism_archive_title': 'Archive Pair',
    'agnosticism_archive_confirm':
        'Archive this pair? It will be moved to the archive.',
    'agnosticism_pair_archived': 'Pair archived',
    'agnosticism_restore': 'Restore',
    'agnosticism_pair_restored': 'Pair restored',
    'agnosticism_delete_title': 'Delete Pair',
    'agnosticism_delete_confirm':
        'Permanently delete this pair? This cannot be undone.',
    'agnosticism_pair_deleted': 'Pair deleted',
    'agnosticism_archived_on': 'Archived on',
    // Help Content - 4th Step
    'help_4th_step_title': '4th Step Inventory - Purpose & Guidance',
    'help_4th_step_purpose_title': 'Why This Inventory?',
    'help_4th_step_purpose':
        'A written inventory of what you resent, what you fear, and the harm you have done. Writing it out is what makes the pattern visible: what happened, what it threatened in you, and what your own part in it was.',
    'help_4th_step_fields_title': 'Categories and Fields',
    'help_4th_step_fields':
        'Pick a category and the field labels change to match it: Resentments, Fear, Harms (not sexual), Harms (sexual).\n\nEvery entry has the same five fields:\n• Who/What - the person, institution or principle\n• The Cause - what happened\n• Affects my - what it threatened (self-esteem, security, ambitions, relationships)\n• My part - where I was selfish, dishonest, self-seeking or afraid\n• Shortcomings - the character defects it revealed',
    'help_4th_step_i_am_title': 'The "I Am" Concept',
    'help_4th_step_i_am':
        'An "I Am" is a role you can tag an entry with - "I am the son", "I am the employee". The list shows the roles on each entry, so you can see when the same one keeps coming back. Create and manage them in the Settings tab.',
    // Help Content - 8th Step
    'help_8th_step_title': '8th Step Amends - Purpose & Guidance',
    'help_8th_step_purpose_title': 'Why Make This List?',
    'help_8th_step_purpose':
        'Step 8 asks us to make "a list of all persons we had harmed, and became willing to make amends to them all." This prepares us for Step 9. Willingness, not action yet - we\'re building readiness to clean up our side of the street.',
    'help_8th_step_fields_title': 'Understanding the Columns',
    'help_8th_step_fields':
        'The three columns are your willingness, not the type of harm:\n• Yes - I am willing to make this amend\n• Maybe - I am not there yet, but I am not saying no\n• No - I am unwilling today\n\nEach card also holds:\n• Name - The person harmed\n• Amends Needed - What harm did I cause? What do I need to make right?\n• Amends Done? - Choose Yes once you have made the 9th Step amend',
    'help_8th_step_using_title': 'Working the List',
    'help_8th_step_using':
        'Add a person with the + button, then drag their card between columns as your willingness changes - that movement is the work of Step 8. Drag within a column to order it. Nothing is ever deleted by moving it, so a "No" today can become a "Yes" later.',
    // Help Content - Evening Ritual
    'help_evening_ritual_title': 'Evening Ritual - Purpose & Guidance',
    'help_evening_ritual_purpose_title': 'Why Review Each Day?',
    'help_evening_ritual_purpose':
        'A short review at the end of the day, while it is still fresh. Recording it daily is what turns single days into something you can look back over.',
    'help_evening_ritual_reflection_types_title': 'The Categories',
    'help_evening_ritual_reflection_types':
        'Add an entry for anything that applies to your day - being resentful, selfish, dishonest or afraid, an apology you owe, something you kept to yourself, where you were kind, where you could have done better, forgiveness, and what you will put right tomorrow.\n\nEach entry can carry a note, and you can add as many as you need. Today is editable; past days are read-only.',
    'help_evening_ritual_focus_title': 'Self vs. Others Focus',
    'help_evening_ritual_focus':
        'One slider per day, from self to others: where your attention actually went. It is saved with the day, so the trend shows up in the list over time.',
    // Help Content - Gratitude
    'help_gratitude_title': 'Gratitude - Purpose & Guidance',
    'help_gratitude_purpose_title': 'Why Practice Gratitude?',
    'help_gratitude_purpose':
        'A short daily note of what you are grateful for. Two fields instead of one keep it specific rather than general.',
    'help_gratitude_practice_title': 'The Daily Practice',
    'help_gratitude_practice':
        'Each day, fill in "Gratitude towards" (a person, place or thing) and "Grateful for" (what about it). For example: towards "My sponsor", grateful for "Picking up the phone".\n\nEntries can be edited or deleted on the day you write them; after that they stay as a record.',
    // Help Content - Agnosticism
    'help_agnosticism_title': 'Agnosticism - Purpose & Guidance',
    'help_agnosticism_purpose_title': 'Why This Exercise?',
    'help_agnosticism_purpose':
        'A pair of short statements: something that blocks you, and the truth that corrects it. Writing both down side by side is the whole exercise.',
    'help_agnosticism_barriers_title': 'The barrier, and the fear under it',
    'help_agnosticism_barriers':
        'The barrier is what is in the way - a resentment, a need to control, an outcome you are holding on to. Underneath it, name the fear that keeps it there. Both sit on the front of the paper.',
    'help_agnosticism_powers_title': 'The power that corrects it',
    'help_agnosticism_powers':
        'On the back, write what corrects it: acceptance instead of control, trust instead of fear, humility instead of pride, gratitude instead of resentment. Where that comes from is yours to name - the tool does not assume.',
    'help_agnosticism_process_title': 'The Process',
    'help_agnosticism_process':
        'Keep up to 5 pairs active at once. Flip the paper with the button or by swiping to move between the barriers and the powers. When a pair is worked through, archive it - archived pairs are kept, never deleted, and can be restored later.',
    // Morning Ritual
    'morning_ritual_title': 'Morning Ritual',
    'morning_ritual_today_tab': 'Today',
    'morning_ritual_history_tab': 'History',
    'morning_ritual_settings_desc':
        'Define your morning ritual by adding timers and prayers. Drag to reorder.',
    'morning_ritual_no_items':
        'No ritual items defined yet.\nTap + to add your first item.',
    'morning_ritual_add_item': 'Add Ritual Item',
    'morning_ritual_edit_item': 'Edit Ritual Item',
    'morning_ritual_delete_item': 'Delete Ritual Item',
    'morning_ritual_delete_confirm': 'Delete "%name%"? This cannot be undone.',
    'morning_ritual_item_name': 'Item Name',
    'morning_ritual_item_name_hint':
        'e.g., 5 minute meditation, 3rd Step Prayer',
    'morning_ritual_item_type': 'Type',
    'morning_ritual_type_timer': 'Timer',
    'morning_ritual_type_prayer': 'Prayer',
    'morning_ritual_duration': 'Duration',
    'morning_ritual_minutes': 'Minutes',
    'morning_ritual_seconds': 'Seconds',
    'morning_ritual_prayer_text': 'Prayer Text',
    'morning_ritual_prayer_text_hint': 'Enter the prayer text to display',
    'morning_ritual_just_for_today': 'Just for Today',
    'morning_ritual_just_for_today_help':
        'Draws one of the ten Just for Today readings when the day\'s ritual '
        'starts, instead of a fixed text.',
    'morning_ritual_just_for_today_single':
        'Only one Just for Today item is supported.',
    'morning_ritual_name_required': 'Name is required',
    'morning_ritual_ready': 'Ready to Begin',
    'morning_ritual_items_count': '%count% items in your ritual',
    'morning_ritual_start': 'Start Ritual',
    'morning_ritual_add_items_hint': 'Add items in the Settings tab first',
    'morning_ritual_timer_start': 'Start',
    'morning_ritual_timer_pause': 'Pause',
    'morning_ritual_timer_resume': 'Resume',
    'morning_ritual_timer_stop': 'Stop',
    'morning_ritual_timer_done': 'The timer is done',
    'morning_ritual_exact_alarm_title': 'Ring on time when locked?',
    'morning_ritual_exact_alarm_message':
        'When the phone is locked, Android may let a timer ring some minutes late. To hear it on time, turn on "Alarms & reminders" for 12 Steps App on the next screen.',
    'morning_ritual_skip': 'Skip',
    'morning_ritual_complete': 'Complete',
    'morning_ritual_completed': 'Morning ritual completed!',
    'morning_ritual_fully_completed': 'Fully Completed',
    'morning_ritual_partially_completed': 'Partially Completed',
    'morning_ritual_completed_label': 'completed',
    'morning_ritual_skipped_label': 'skipped',
    'morning_ritual_status_completed': 'Completed',
    'morning_ritual_status_skipped': 'Skipped',
    'morning_ritual_status_missed': 'Missed',
    'morning_ritual_no_entry': 'No ritual entry for this date',
    'morning_ritual_no_history': 'No morning rituals yet',
    'morning_ritual_no_history_hint':
        'Complete your first morning ritual to see your history here.',
    'morning_ritual_delete_entry': 'Delete Entry',
    'morning_ritual_delete_entry_confirm':
        'Are you sure you want to delete the morning ritual entry for {date}?',
    'morning_ritual_entry_deleted': 'Entry deleted',
    'morning_ritual_previous': 'Previous',
    'morning_ritual_start_over': 'Start Over',
    'morning_ritual_start_over_confirm':
        'Start over from the beginning? Your current progress will be lost.',
    'more': 'more',
    'show_less': 'Show less',
    'show_more': 'Show more',
    // Help Content - Morning Ritual
    'help_morning_ritual_title': 'Morning Ritual - Purpose & Guidance',
    'help_morning_ritual_purpose_title': 'Why a Morning Ritual?',
    'help_morning_ritual_purpose':
        'A morning practice you build yourself and then run step by step, so it happens the same way each day without having to remember the order.',
    'help_morning_ritual_items_title': 'Timers and Readings',
    'help_morning_ritual_items':
        'Build your ritual from two kinds of item:\n• Timer - counts down for meditation or silent prayer and rings at the end. You choose the sound and whether it vibrates. It rings for up to half a minute, on a locked phone too. An iPhone does so only if the app may send notifications with sound: it uses its own notification sound and vibration, and stays quiet in silent mode or a Focus; a timer without sound waits there until you open the app. On Android 12 and later it is on time when "Alarms & reminders" is on for the app in the phone\'s settings, and may otherwise be some minutes late.\n• Prayer - text you read. Paste in whatever you use.\n\nA prayer item can instead draw a "Just for Today" reading, which picks one of ten each morning. Drag items into the order you want them.',
    'help_morning_ritual_practice_title': 'Daily Practice',
    'help_morning_ritual_practice':
        'Start from the Today tab and work through the items, completing or skipping each one; you can also step back. The calendar marks the days you finished, and History shows what you did and any reading you were given.',

    // General Settings - Morning Ritual Auto-Load
    'morning_ritual_settings': 'Morning Ritual Auto-Load',
    'load_morning_ritual_toggle': 'Load Morning Ritual in the morning',
    'morning_start_time': 'Morning start time',
    'morning_end_time': 'Morning end time',
    'morning_time_error': 'Start time must be before end time',
    'save_settings': 'Save Settings',
    'settings_saved': 'Settings saved',
    'unsaved_changes': 'You have unsaved changes',

    // Calendar format toggle (table_calendar)
    'calendar_week': 'Week',
    'calendar_month': 'Month',
    // Notifications
    'notifications_title': 'Notifications',
    'notifications_add': 'Add notification',
    'notifications_edit_title': 'Edit notification',
    'notifications_empty_body':
        'Create reminders for daily or weekly routines.',
    'notifications_field_title': 'Title',
    'notifications_field_body': 'Body (optional)',
    'notifications_field_schedule': 'Schedule',
    'notifications_field_time': 'Time',
    'notifications_field_weekdays': 'Weekdays',
    'notifications_field_enabled': 'Enabled',
    'notifications_alert_settings': 'Alert settings',
    'notifications_field_vibrate': 'Vibrate',
    'notifications_field_sound': 'Sound',
    'notifications_channel_sound': 'Reminders with sound',
    'notifications_channel_silent': 'Reminders without sound',
    'notifications_channel_no_vibration': 'without vibration',
    'notifications_schedule_daily': 'Daily',
    'notifications_schedule_weekly': 'Weekly',
    'notifications_validation_title': 'Title is required',
    'notifications_validation_weekdays': 'Select at least one weekday',
    'notifications_delete_title': 'Delete notification?',
    'notifications_delete_message':
        'This will remove the reminder permanently. Continue?',

    // Help Content - Notifications
    'help_notifications_title': 'Reminders - Purpose & Guidance',
    'help_notifications_purpose_title': 'Why Set Reminders?',
    'help_notifications_purpose':
        'A daily practice keeps working because it happens at a set time, not because you remember it. Use reminders for the things this app helps you do - the morning ritual, the evening review, a gratitude entry, a call to your sponsor - so the practice does not depend on willpower alone.',
    'help_notifications_setup_title': 'Creating a Reminder',
    'help_notifications_setup':
        'Tap + and give the reminder a title, and a body if you want more than a nudge. Choose Daily, or Weekly and pick the weekdays. Set the time, then turn Sound on or off for that reminder, and on Android Vibrate too. On iPhone and iPad the device\'s own settings decide whether it vibrates. The switch on each card turns a reminder off without deleting it.',
    'help_notifications_timing_title': 'About the Timing',
    'help_notifications_timing':
        'Reminders are approximate on purpose. This is not an alarm clock, so the system is allowed to shift a reminder by a few minutes to save battery - it may arrive a little after the time you set. Your phone must also allow notifications from the app; if nothing arrives, check that permission first. Reminders live on this device and re-register themselves after a restore.',
    'weekday_mon': 'Mon',
    'weekday_tue': 'Tue',
    'weekday_wed': 'Wed',
    'weekday_thu': 'Thu',
    'weekday_fri': 'Fri',
    'weekday_sat': 'Sat',
    'weekday_sun': 'Sun',
    'save': 'Save',
  },
  'da': {
    'app_notifications_name': 'Notifikationer',
    'app_notifications_desc': 'Påmindelser, advarsler og små skub',
    // Notifications
    'notifications_title': 'Notifikationer',
    'notifications_add': 'Tilføj notifikation',
    'notifications_edit_title': 'Rediger notifikation',
    'notifications_empty_body':
        'Opret påmindelser til daglige eller ugentlige rutiner.',
    'notifications_field_title': 'Titel',
    'notifications_field_body': 'Besked (valgfri)',
    'notifications_field_schedule': 'Plan',
    'notifications_field_time': 'Tid',
    'notifications_field_weekdays': 'Ugedage',
    'notifications_field_enabled': 'Aktiveret',
    'notifications_alert_settings': 'Alarmindstillinger',
    'notifications_field_vibrate': 'Vibration',
    'notifications_field_sound': 'Lyd',
    'notifications_channel_sound': 'Påmindelser med lyd',
    'notifications_channel_silent': 'Påmindelser uden lyd',
    'notifications_channel_no_vibration': 'uden vibration',
    'notifications_schedule_daily': 'Dagligt',
    'notifications_schedule_weekly': 'Ugentligt',
    'notifications_validation_title': 'Titel er påkrævet',
    'notifications_validation_weekdays': 'Vælg mindst én ugedag',
    'notifications_delete_title': 'Slet notifikation?',
    'notifications_delete_message':
        'Dette fjerner påmindelsen permanent. Fortsæt?',

    // Help Content - Notifikationer (Danish)
    'help_notifications_title': 'Påmindelser - Formål & Vejledning',
    'help_notifications_purpose_title': 'Hvorfor sætte påmindelser?',
    'help_notifications_purpose':
        'En daglig praksis holder, fordi den sker på et fast tidspunkt - ikke fordi du husker den. Brug påmindelser til det, denne app hjælper dig med: morgenritualet, aftenens gennemgang, en taknemmelighed, et opkald til din sponsor - så praksissen ikke kun afhænger af viljestyrke.',
    'help_notifications_setup_title': 'Opret en påmindelse',
    'help_notifications_setup':
        'Tryk på + og giv påmindelsen en titel, og en besked hvis du vil have mere end et lille skub. Vælg Dagligt, eller Ugentligt og vælg ugedagene. Sæt tidspunktet, og slå Lyd til eller fra for netop den påmindelse, på Android også Vibration. På iPhone og iPad bestemmer enhedens egne indstillinger, om den vibrerer. Kontakten på hvert kort slår en påmindelse fra uden at slette den.',
    'help_notifications_timing_title': 'Om tidspunktet',
    'help_notifications_timing':
        'Påmindelser er bevidst omtrentlige. Dette er ikke et vækkeur, så systemet må flytte en påmindelse et par minutter for at spare batteri - den kan komme lidt efter det tidspunkt, du satte. Din telefon skal også tillade notifikationer fra appen; kommer der intet, så tjek den tilladelse først. Påmindelser bor på denne enhed og registrerer sig selv igen efter en gendannelse.',
    'weekday_mon': 'Man',
    'weekday_tue': 'Tir',
    'weekday_wed': 'Ons',
    'weekday_thu': 'Tor',
    'weekday_fri': 'Fre',
    'weekday_sat': 'Lør',
    'weekday_sun': 'Søn',
    'save': 'Gem',
    'app_title': '4. Trins liste',
    'form_title': 'Form',
    'entries_title': 'Liste',
    'settings_title': 'Indstillinger',
    'general_settings': 'Generelle indstillinger',
    'data_management': 'Datahåndtering',
    'export_json': 'Eksporter til JSON',
    'export_csv': 'Eksporter til CSV',
    'csv_saved': 'CSV gemt til',
    'import_json': 'Importer fra JSON',
    'clear_all': 'Slet Alle Data',
    'privacy_policy': 'Privatlivspolitik',
    'open_page_failed': 'Kunne ikke åbne siden',
    'cancel': 'Annuller',
    'confirm_clear': 'Slet alle data?',
    'delete_entry': 'Slet Indtastning',
    'delete_confirm': 'Er du sikker på, at du vil slette denne indtastning?',
    'delete': 'Slet',
    'edit_entry': 'Rediger Indtastning',
    'entry_deleted': 'Indtastning slettet',
    'filter_entries': 'Filtrer poster...',
    'no_matching_entries': 'Ingen matchende poster',
    'order': 'Rækkefølge',
    'my_take': 'Min(e) handling(er)',
    'shortcomings': 'Karakterdefekt(er)',
    'affect_my': 'Påvirker min',
    'i_am': 'Jeg er',
    'i_am_definitions': 'Jeg er - definitioner',
    'add_i_am': 'Tilføj Jeg er',
    'edit_i_am': 'Rediger Jeg er',
    'delete_i_am': 'Slet Jeg er',
    'i_am_name': 'Jeg er - navn',
    'reason': 'Årsag',
    'reason_to_exist_optional': 'Eksistensgrundlag',
    'select_i_am': 'Vælg Jeg er',
    'remove_i_am': 'Fjern denne Jeg er',
    'already_added': 'Allerede tilføjet',
    'confirm_delete_i_am': 'Slet denne Jeg er definition?',
    'i_am_name_required': 'Jeg er navn er påkrævet',
    'search': 'Søg',
    'select_app': 'Vælg App',
    'save_changes': 'Gem Ændringer',
    'add_entry': 'Tilføj Indtastning',
    'cancel_edit': 'Annuller Redigering',
    'discard_unsaved_entry':
        'Hvis du åbner denne indtastning, går den tekst, du ikke har gemt, tabt.',
    'discard': 'Kassér',
    // App names and descriptions (Danish)
    'app_fourth_step_name': '4. trins liste',
    'app_fourth_step_desc': 'Opgørelse over vrede',
    'app_eighth_step_name': '8. trins liste',
    'app_eighth_step_desc': 'Liste over personer vi har gjort fortræd',
    'app_evening_ritual_name': 'Aftenritual',
    'app_evening_ritual_desc': 'Daglig aftenrefleksion',
    'app_morning_ritual_name': 'Morgenritual',
    'app_morning_ritual_desc': 'Daglig morgenmeditation og bønnerutine',
    'app_gratitude_name': 'Taknemmelighed',
    'app_gratitude_desc': 'Daglig taknemmelighedsdagbog',
    'app_agnosticism_name': 'Agnosticisme',
    'app_agnosticism_desc':
        'Hvad jeg ikke har overgivet & korrigerende holdninger',
    'sync_google_drive': 'Synkroniser med Google Drive',
    'sign_in_google': 'Log ind med Google',
    'signing_in': 'Logger ind...',
    'checking_backups': 'Tjekker for sikkerhedskopier...',
    'sign_out_google': 'Log ud af Google',
    'keep_local': 'Behold Lokal',
    'sync_failed': 'Synkronisering fejlede',
    'drive_sign_in_again': 'Log ind med Google igen',
    'drive_no_access':
        'Appen har ikke adgang til Google Drive. Log ud, log ind igen, og sæt kryds i feltet for Google Drive på Googles side.',
    'drive_no_connection': 'Ingen forbindelse til Google Drive',
    'sync_off': 'Synkronisering er slået fra',
    'newer_data_available': 'Nyere Data Tilgængelig',
    'newer_data_prompt':
        'Google Drive har nyere data end denne enhed. Hent for at erstatte data på enheden. Behold Lokal beholder det, der er her, og det bliver den nyeste backup.',
    'warning': 'Advarsel',
    'continue': 'Fortsæt',
    'drive_upload_success': 'Sikkerhedskopieret til Google Drive',
    'no_entries': 'Ingen indtastninger',
    'fetch': 'Hent',
    'fetching_data': 'Henter data fra Google Drive...',
    'select_restore_point_drive': 'Vælg Gendannelsespunkt (Sky)',
    'select_restore_point_local': 'Vælg Gendannelsespunkt (Lokal)',
    'restore_point_latest': 'seneste',
    'restore_from_backup': 'Gendan fra Backup',
    'no_backups_available': 'Ingen backups tilgængelige',
    'no_backup_found': 'Denne backup findes ikke længere',
    'local_backup_note':
        'Lokale backups gemmes på denne enhed. Log ind på Google Drive for sky-backup.',
    'create_local_backup': 'Opret Lokal Backup',
    'backup_created': 'Backup oprettet',
    'backup_failed': 'Backup mislykkedes',
    'part_tooltip': 'Hvor var jeg selvisk, uærlig, selvoptaget eller bange?',
    'close': 'Luk',
    'edit': 'Rediger',
    'switch_app': 'Skift App',
    'refresh_backups': 'Opdater backups',
    'delete_all_backups': 'Slet alle backups',
    'confirm_delete_all_backups':
        'Dette vil slette ALLE backup-filer fra Google Drive. Denne handling kan ikke fortrydes. Fortsæt?',
    'sign_in_to_enable_sync':
        'Log ind med Google for at aktivere synkronisering',
    'cannot_delete_i_am_in_use':
        'Kan ikke slette "%name%", fordi den stadig bruges. Indtastninger: %count%.\n\nFjern eller ændr først "Jeg er" dér, hvor den bruges.',
    'resentment': 'Jeg er vred på',
    // 4th Step Category labels
    'category': 'Kategori',
    'category_resentment': 'Vrede',
    'category_fear': 'Frygt',
    'category_harms': 'Skader (ikke seksuelle)',
    'category_sexual_harms': 'Skader (seksuelle)',
    // Resentment category (default)
    'resentment_field1': 'Jeg er vred på',
    'resentment_field2': 'Årsagen',
    // Fear category
    'fear_field1': 'Jeg er bange for',
    'fear_field2': 'Hvorfor har jeg frygten?',
    // Harms category
    'harms_field1': 'Hvem skadede jeg?',
    'harms_field2': 'Hvad gjorde jeg?',
    // Sexual harms category
    'sexual_harms_field1': 'Hvem skadede jeg?',
    'sexual_harms_field2': 'Hvad gjorde jeg?',
    // Common fields (same for all categories)
    'affects_my': 'Påvirker mit/min',
    'my_part': 'Min del',
    'shortcoming_field': 'Karakterdefekt(er)',
    // Tooltip for column 3 (Affects my) - varies by category
    'affects_my_tooltip_resentment':
        'Hvilken del af mig forårsagede min vrede?\n\nVar det min selvfølelse, min tryghed, mine ambitioner, mine personlige relationer eller seksuelle relationer, der var blevet forstyrret?',
    'affects_my_tooltip_fear':
        'Hvilken del af mig forårsagede min frygt?\n\nVar det min selvfølelse, min tryghed, mine ambitioner, mine personlige relationer eller seksuelle relationer, der var blevet forstyrret?',
    'affects_my_tooltip_harms':
        '1. Vakte jeg jalousi?\n2. Vakte jeg mistænksomhed?\n3. Vakte jeg bitterhed?',
    'affects_my_tooltip_sexual_harms':
        '1. Vakte jeg jalousi?\n2. Vakte jeg mistænksomhed?\n3. Vakte jeg bitterhed?',
    // Table view generic headers
    'field1_header': 'Hvem/Hvad',
    'field2_header': 'Årsag/Handling',
    // 4th Step settings
    'fourth_step_compact_view': 'Kompakt visning',
    'fourth_step_compact_view_desc': 'Vis en kort oversigt i listen',
    // 4th Step compact view prefixes (include ':' in the localized text)
    'compact_prefix_resentment': 'Vred På:',
    'compact_prefix_fear': 'Frygt for:',
    'compact_prefix_harms': 'Skade:',
    'compact_prefix_sexual_harms': 'Skade:',
    'compact_prefix_cause': 'Årsag:',
    'compact_prefix_why': 'Hvorfor:',
    'compact_prefix_what': 'Hvad:',
    // Error and status messages
    'failed_load_backups': 'Kunne ikke indlæse backups',
    'fetch_failed': 'Hentning fejlede',
    'fetch_incomplete':
        'Data kunne ikke gendannes, og dine egne data kunne ikke sættes helt tilbage. Åbn Datahåndtering, og gendan en backup.',
    'json_saved': 'JSON gemt i',
    'export_failed': 'Eksport fejlede',
    'import_failed': 'Import fejlede',
    // Import af en sikkerhedskopi skrevet af Emotional Sobriety-appen
    'import_foreign_title': 'Importér fra Emotional Sobriety',
    'import_foreign_message':
        'Denne fil er skrevet af Emotional Sobriety-appen. Kun de data, som '
        'begge apps deler, kan importeres.',
    'import_foreign_replaced': 'Disse datasæt bliver erstattet:',
    'import_foreign_ignored': 'Ignoreres (denne app har ikke plads til dem):',
    'import_foreign_kept':
        'Alt andet på denne enhed bevares. Der tages en sikkerhedskopi først.',
    'import_foreign_unsupported':
        'Denne sikkerhedskopi er skrevet af en app, som denne version ikke '
        'kan importere.',
    'import_skipped_records':
        'Poster, der ikke kunne læses og blev sprunget over: %count%',
    'dataset_i_am_definitions': 'Jeg Er - definitioner',
    'dataset_entries': '4. trins poster',
    'dataset_agnosticism': 'Barriere/Kraft-par',
    'dataset_morning_ritual_items': 'Morgenritual-elementer',
    'dataset_morning_ritual_entries': 'Morgenritual-historik',
    'dataset_workshop_progress': 'Workshop-fremdrift',
    'dataset_morning_ritual_draft': 'Morgenritual i gang',
    'dataset_emotional_sobriety_settings': 'Emotional Sobriety-indstillinger',
    'sign_in_failed': 'Login fejlede',
    'sign_in_cancelled': 'Login fejlede eller blev annulleret',
    'fetch_success_count':
        'Gendannet: %entries% inventar, %iams% Jeg er, %people% personer, %reflections% refleksioner, %gratitude% taknemmelighed, %agnosticism% barrierer, %ritualItems% ritual elementer, %ritualEntries% ritual indtastninger, %notifications% notifikationer',
    'save_json_export': 'Gem JSON Eksport',
    'help': 'Hjælp',
    'information': 'Information',
    'help_not_available': 'Hjælpeindhold ikke tilgængeligt for denne app.',
    'clear_warning':
        'Dette sletter alt, du har skrevet, i alle værktøjer, fra denne enhed. Der tages først en lokal backup, og backups i Google Drive bevares.',
    'all_cleared': 'Alle data slettet',
    'clear_failed': 'Data kunne ikke slettes',
    // Language names (keep as-is, these are proper nouns)
    'lang_english': 'English',
    'lang_danish': 'Dansk',
    'yes': 'Ja',
    'allow': 'Tillad',
    'not_now': 'Ikke nu',
    'no': 'Nej',
    'morning_ritual_timer_early_complete_title': 'Er du sikker?',
    'morning_ritual_timer_early_complete_message':
        'Meditation er godt for dig?',
    'morning_ritual_alarm_settings': 'Alarmindstillinger',
    'morning_ritual_alarm_vibrate': 'Vibration',
    'morning_ritual_alarm_sound': 'Lyd',
    'morning_ritual_alarm_sound_choice': 'Lydtype',
    'morning_ritual_alarm_sound_default': 'Standard',
    'morning_ritual_alarm_sound_notification': 'Notifikation',
    'morning_ritual_alarm_sound_alarm': 'Alarm',
    'morning_ritual_alarm_sound_ringtone': 'Ringetone',
    'morning_ritual_alarm_sound_desktop_note':
        'På computer slutter timeren med en kort systemlyd i stedet — dette valg gælder på telefon og tablet.',
    // 8th Step Amends
    'eighth_step_title': '8. Trins liste',
    'eighth_step_yes': 'Ja',
    'eighth_step_no': 'Nej',
    'eighth_step_maybe': 'Måske',
    'add_person': 'Tilføj Person',
    'edit_person': 'Rediger Person',
    'delete_person': 'Slet Person',
    'person_name': 'Navn',
    'amends': 'Gøre godt igen',
    'amends_needed': 'Hvordan kan jeg gøre det godt igen?',
    'amends_done_question': 'Er det gjort godt igen?',
    'column': 'Kolonne',
    'confirm_delete_person': 'Slet denne person?',
    'person_name_required': 'Navn er påkrævet',
    'optional': 'Valgfrit',
    'import': 'Importer',
    'upload_to_drive_manual': 'Upload til Google Drive (Manuel)',
    'import_warning':
        'Data i filen eller backuppen vil ERSTATTE dine nuværende data i alle de værktøjer, den dækker, ikke kun i det, du er i.\n\nSørg for at du først har eksporteret dine nuværende data!\n\nVil du fortsætte?',
    // Evening Ritual (Danish)
    'evening_ritual_title': 'Aftenritual',
    'evening_ritual_form_tab': 'I dag',
    'evening_ritual_list_tab': 'Historik',
    'reflection_type_resentful': 'Jeg var vred på',
    'reflection_type_selfish': 'Jeg var selvisk, da',
    'reflection_type_dishonest': 'Jeg var uærlig, da',
    'reflection_type_afraid': 'Jeg var bange, da',
    'reflection_type_apology_owed': 'Jeg skylder en undskyldning til',
    'reflection_type_kept_to_myself':
        'Jeg holdt for mig selv (hvor jeg burde have delt)',
    'reflection_type_kind_loving': 'Jeg var venlig og kærlig overfor',
    'reflection_type_could_do_better': 'Jeg kunne have gjort det bedre ved',
    'reflection_type_gods_forgiveness': 'Guds tilgivelse (hvad jeg beder om)',
    'reflection_type_corrective_measures':
        'Hvad er løsningen? (hvad vil jeg gøre i morgen)',
    'add_reflection': 'Tilføj Refleksion',
    'reflection_detail': 'Detalje',
    'thinking_focus_question': 'Hvor var min opmærksomhed rettet i dag?',
    'thinking_self': 'Tænker på mig selv',
    'thinking_others': 'Tænker på andre',
    'slider_completely_self': 'Fuldstændig Selvfokuseret',
    'slider_mostly_self': 'Mest Selvfokuseret',
    'slider_leaning_self': 'Hælder til Selvfokuseret',
    'slider_balanced': 'Afbalanceret',
    'slider_leaning_others': 'Hælder til fokus på andre',
    'slider_mostly_others': 'Mest fokuseret på andre',
    'slider_completely_others': 'Fuldstændig fokuseret på andre',
    'reflection_saved': 'Refleksion gemt',
    'no_reflections': 'Ingen refleksioner endnu',
    'no_reflections_hint':
        'Tryk på kalenderen for at tilføje din første aftenrefleksion',
    'delete_reflection': 'Slet Refleksion',
    'delete_reflection_confirm': 'Slet denne refleksion?',
    'select_reflection_type': 'Vælg refleksionstype',
    'past_date_read_only':
        'Denne dato er i fortiden og kan ikke redigeres. Kun dagens indtastning kan ændres.',
    'delete_day': 'Slet Alle Refleksioner',
    'confirm_delete_day': 'Slet alt fra {date}? Refleksioner: {count}.',
    'confirm_delete_day_slider_only':
        'Slet alt fra {date}? Der er kun svaret på, hvor din opmærksomhed var.',
    'day_deleted': 'Alle refleksioner slettet',
    // Gratitude (Danish)
    'gratitude_title': 'Taknemmelighed',
    'gratitude_today_tab': 'I dag',
    'gratitude_view_tab': 'Vis',
    'gratitude_today_subtitle': 'Hvad er du taknemmelig for i dag?',
    'gratitude_edit_entry': 'Rediger Taknemmelighed',
    'gratitude_towards_label': 'Taknemmelighed over for',
    'gratitude_towards_hint': 'Person, sted eller ting',
    'gratitude_for_label': 'Taknemmelig for',
    'gratitude_for_hint': 'Hvad ved dem er du taknemmelig for?',
    'gratitude_no_entries': 'Ingen taknemmelighedsindlæg endnu',
    'gratitude_no_entries_today':
        'Ingen taknemmelighedsindtastninger for i dag',
    'gratitude_no_entries_hint':
        'Start din taknemmelighedsdagbog i fanen I dag',
    'gratitude_entries_count': 'Indtastninger: %d',
    'gratitude_delete_title': 'Slet Taknemmelighed',
    'gratitude_delete_confirm': 'Slet denne taknemmelighedsindtastning?',
    'update': 'Opdater',
    'add': 'Tilføj',
    // Agnosticism (Danish)
    'agnosticism_title': 'Agnosticisme',
    'agnosticism_paper_tab': 'Papir',
    'agnosticism_archive_tab': 'Arkiv',
    'agnosticism_barriers_title': 'Ikke overgivet til Gud',
    'agnosticism_powers_title': 'Guds korrigerende handling',
    'agnosticism_flip': 'Vend Papir',
    'agnosticism_add_pair': 'Tilføj Par',
    'agnosticism_edit_pair': 'Rediger Par',
    'agnosticism_empty_paper':
        'Ingen par endnu.\nTryk "Tilføj Par" for at starte.',
    'agnosticism_empty_archive': 'Ingen arkiverede par endnu',
    'agnosticism_barrier': 'Ikke overgivet',
    'agnosticism_power': 'Korrigerende holdning',
    'agnosticism_barrier_hint': 'Hvad har jeg ikke overgivet til Gud?',
    'agnosticism_power_hint': 'Hvilken Gudsgivet holdning korrigerer dette?',
    'agnosticism_barrier_required': 'Dette felt er påkrævet',
    'agnosticism_fear': 'Forbundet frygt',
    'agnosticism_fear_hint': 'Hvilken frygt eller grund hænger sammen med det?',
    'agnosticism_fear_required': 'Dette felt er påkrævet',
    'agnosticism_power_required': 'Dette felt er påkrævet',
    'agnosticism_update': 'Opdater',
    'agnosticism_add': 'Tilføj',
    'agnosticism_archive': 'Arkivér',
    'agnosticism_archive_title': 'Arkivér Par',
    'agnosticism_archive_confirm':
        'Arkivér dette par? Det flyttes til arkivet.',
    'agnosticism_pair_archived': 'Par arkiveret',
    'agnosticism_restore': 'Gendan',
    'agnosticism_pair_restored': 'Par gendannet',
    'agnosticism_delete_title': 'Slet Par',
    'agnosticism_delete_confirm':
        'Slet dette par permanent? Dette kan ikke fortrydes.',
    'agnosticism_pair_deleted': 'Par slettet',
    'agnosticism_archived_on': 'Arkiveret den',
    // Help Content - 4th Step (Danish)
    'help_4th_step_title': '4. trins liste - Formål & Vejledning',
    'help_4th_step_purpose_title': 'Hvorfor denne opgørelse',
    'help_4th_step_purpose':
        'En skriftlig opgørelse over det du er vred over, det du frygter, og den skade du har forvoldt. At skrive det ned er det, der gør mønsteret synligt: hvad der skete, hvad det truede i dig, og hvad din egen del var.',
    'help_4th_step_fields_title': 'Kategorier og felter',
    'help_4th_step_fields':
        'Vælg en kategori, så retter feltnavnene sig efter den: Vrede, Frygt, Skader (ikke seksuelle), Skader (seksuelle).\n\nHver indtastning har de samme fem felter:\n• Hvem/Hvad - personen, institutionen eller princippet\n• Årsagen - hvad der skete\n• Påvirker min - hvad det truede (selvværd, sikkerhed, ambitioner, relationer)\n• Min del - hvor jeg var selvisk, uærlig, selvoptaget eller bange\n• Karakterdefekt(er) - de defekter det afslørede',
    'help_4th_step_i_am_title': '"Jeg Er" Konceptet',
    'help_4th_step_i_am':
        'En "Jeg Er" er en rolle, du kan mærke en indtastning med - "Jeg er sønnen", "Jeg er medarbejderen". Listen viser rollerne på hver indtastning, så du kan se, når den samme bliver ved med at gå igen. Opret og ret dem i fanen Indstillinger.',
    // Help Content - 8th Step (Danish)
    'help_8th_step_title': '8. Trins liste - Formål & Vejledning',
    'help_8th_step_purpose_title': 'Hvorfor lave denne liste?',
    'help_8th_step_purpose':
        'Trin 8 beder os om at lave en liste over alle, vi har gjort fortræd, og blive villige til at gøre det godt igen. Listen forbereder trin 9 - vi bygger parathed og villighed til at tage ansvar for vores del.',
    'help_8th_step_fields_title': 'Forståelse af Kolonnerne',
    'help_8th_step_fields':
        'De tre kolonner viser din villighed, ikke hvilken slags skade det var:\n• Ja - Jeg er villig til at tage ansvar her\n• Måske - Jeg er ikke klar endnu, men jeg siger ikke nej\n• Nej - Jeg er ikke villig i dag\n\nHvert kort indeholder også:\n• Navn - Den person vi har gjort fortræd\n• Hvordan kan jeg gøre det godt igen? - Hvilken skade forvoldte jeg? Hvad skal der til for at rette op på det?\n• Er det gjort godt igen? - Vælg Ja, når du har gjort det godt igen i trin 9',
    'help_8th_step_using_title': 'Sådan arbejder du med listen',
    'help_8th_step_using':
        'Tilføj en person med +-knappen, og træk derefter kortet mellem kolonnerne efterhånden som din villighed ændrer sig - den bevægelse er selve arbejdet i trin 8. Træk inden for en kolonne for at ændre rækkefølgen. Intet slettes ved at blive flyttet, så et "Nej" i dag kan blive et "Ja" senere.',
    // Help Content - Evening Ritual (Danish)
    'help_evening_ritual_title': 'Aftenritual - Formål & Vejledning',
    'help_evening_ritual_purpose_title': 'Hvorfor Gennemgå Hver Dag?',
    'help_evening_ritual_purpose':
        'En kort gennemgang sidst på dagen, mens den stadig er frisk. At notere den dagligt er det, der gør enkelte dage til noget, du kan se tilbage over.',
    'help_evening_ritual_reflection_types_title': 'Kategorierne',
    'help_evening_ritual_reflection_types':
        'Tilføj en indtastning for det, der passer på din dag - at være vred, selvisk, uærlig eller bange, en undskyldning du skylder, noget du holdt for dig selv, hvor du var venlig, hvor du kunne have gjort det bedre, tilgivelse, og hvad du vil rette op på i morgen.\n\nHver indtastning kan have en note, og du kan tilføje så mange du har brug for. I dag kan redigeres; tidligere dage er skrivebeskyttede.',
    'help_evening_ritual_focus_title': 'Selv vs. Andre Fokus',
    'help_evening_ritual_focus':
        'Én skyder om dagen, fra dig selv til andre: hvor din opmærksomhed faktisk gik hen. Den gemmes sammen med dagen, så udviklingen kan ses i listen over tid.',
    // Help Content - Gratitude (Danish)
    'help_gratitude_title': 'Taknemmelighed - Formål & Vejledning',
    'help_gratitude_purpose_title': 'Hvorfor Øve Taknemmelighed?',
    'help_gratitude_purpose':
        'En kort daglig note om det, du er taknemmelig for. To felter frem for ét holder den konkret i stedet for almen.',
    'help_gratitude_practice_title': 'Den Daglige Praksis',
    'help_gratitude_practice':
        'Udfyld hver dag "Taknemmelighed over for" (en person, et sted eller en ting) og "Taknemmelig for" (hvad ved det). For eksempel: over for "Min sponsor", taknemmelig for "At tage telefonen".\n\nIndtastninger kan rettes eller slettes den dag, du skriver dem; derefter står de som en optegnelse.',
    // Help Content - Agnosticism (Danish)
    'help_agnosticism_title': 'Agnosticisme - Formål & Vejledning',
    'help_agnosticism_purpose_title': 'Hvorfor denne øvelse?',
    'help_agnosticism_purpose':
        'Et par korte udsagn: noget der spærrer for dig, og den sandhed der retter det op. At skrive begge dele ned side om side er hele øvelsen.',
    'help_agnosticism_barriers_title': 'Barrieren og frygten under den',
    'help_agnosticism_barriers':
        'Barrieren er det, der står i vejen - en vrede, et behov for at kontrollere, et udfald du holder fast i. Under den navngiver du den frygt, der holder den på plads. Begge dele står på forsiden af papiret.',
    'help_agnosticism_powers_title': 'Kraften der retter det op',
    'help_agnosticism_powers':
        'På bagsiden skriver du det, der retter den op: accept i stedet for kontrol, tillid i stedet for frygt, ydmyghed i stedet for stolthed, taknemmelighed i stedet for vrede. Hvor det kommer fra, er dit at navngive - værktøjet forudsætter intet.',
    'help_agnosticism_process_title': 'Processen',
    'help_agnosticism_process':
        'Hav op til 5 aktive par ad gangen. Vend papiret med knappen eller ved at swipe for at skifte mellem barriererne og kræfterne. Når et par er arbejdet igennem, så arkivér det - arkiverede par bevares, slettes aldrig, og kan hentes frem igen.',
    // Morning Ritual (Danish)
    'morning_ritual_title': 'Morgenritual',
    'morning_ritual_today_tab': 'I dag',
    'morning_ritual_history_tab': 'Historik',
    'morning_ritual_settings_desc':
        'Definer dit morgenritual ved at tilføje timere og bønner. Træk for at omarrangere.',
    'morning_ritual_no_items':
        'Ingen ritualelementer defineret endnu.\nTryk + for at tilføje dit første element.',
    'morning_ritual_add_item': 'Tilføj Ritualelement',
    'morning_ritual_edit_item': 'Rediger Ritualelement',
    'morning_ritual_delete_item': 'Slet Ritualelement',
    'morning_ritual_delete_confirm': 'Slet "%name%"? Dette kan ikke fortrydes.',
    'morning_ritual_item_name': 'Elementnavn',
    'morning_ritual_item_name_hint':
        'f.eks. 5 minutters meditation, 3. trins bøn',
    'morning_ritual_item_type': 'Type',
    'morning_ritual_type_timer': 'Timer',
    'morning_ritual_type_prayer': 'Bøn',
    'morning_ritual_duration': 'Varighed',
    'morning_ritual_minutes': 'Minutter',
    'morning_ritual_seconds': 'Sekunder',
    // Distinct from 'morning_ritual_type_prayer' ("Bøn") on purpose — the type
    // dropdown and this text field sit in the same dialog.
    'morning_ritual_prayer_text': 'Bønnens tekst',
    'morning_ritual_prayer_text_hint':
        'Indtast teksten på bønnen, der skal vises',
    // The reading is called "Just for Today" in both languages — it is the
    // feature's name, not a phrase to translate.
    'morning_ritual_just_for_today': 'Just for Today',
    'morning_ritual_just_for_today_help':
        'Trækker én af de ti Just for Today-læsninger, når dagens ritual '
        'begynder, i stedet for en fast tekst.',
    'morning_ritual_just_for_today_single':
        'Kun ét Just for Today-element understøttes.',
    'morning_ritual_name_required': 'Navn er påkrævet',
    'morning_ritual_ready': 'Klar til at Begynde',
    'morning_ritual_items_count': '%count% elementer i dit ritual',
    'morning_ritual_start': 'Start Ritual',
    'morning_ritual_add_items_hint': 'Tilføj elementer i Indstillinger først',
    'morning_ritual_timer_start': 'Start',
    'morning_ritual_timer_pause': 'Pause',
    'morning_ritual_timer_resume': 'Genoptag',
    'morning_ritual_timer_stop': 'Stop',
    'morning_ritual_timer_done': 'Timeren er færdig',
    'morning_ritual_exact_alarm_title':
        'Ring til tiden, når telefonen er låst?',
    'morning_ritual_exact_alarm_message':
        'Når telefonen er låst, kan Android lade en timer ringe nogle minutter for sent. Slå "Alarmer og påmindelser" til for 12 Steps App på næste skærm for at høre den til tiden.',
    'morning_ritual_skip': 'Spring over',
    'morning_ritual_complete': 'Fuldfør',
    'morning_ritual_completed': 'Morgenritual fuldført!',
    'morning_ritual_fully_completed': 'Fuldført',
    'morning_ritual_partially_completed': 'Delvist Fuldført',
    'morning_ritual_completed_label': 'fuldført',
    'morning_ritual_skipped_label': 'sprunget over',
    'morning_ritual_status_completed': 'Fuldført',
    'morning_ritual_status_skipped': 'Sprunget over',
    'morning_ritual_status_missed': 'Misset',
    'morning_ritual_no_entry': 'Ingen morgenritualer for denne dato',
    'morning_ritual_no_history': 'Ingen morgenritualer endnu',
    'morning_ritual_no_history_hint':
        'Fuldfør dit første morgenritual for at se din historik her.',
    'morning_ritual_delete_entry': 'Slet indtastning',
    'morning_ritual_delete_entry_confirm':
        'Er du sikker på, at du vil slette morgenritual for {date}?',
    'morning_ritual_entry_deleted': 'Indtastning slettet',
    'morning_ritual_previous': 'Forrige',
    'morning_ritual_start_over': 'Start Forfra',
    'morning_ritual_start_over_confirm':
        'Start forfra fra begyndelsen? Din nuværende fremgang vil gå tabt.',
    'more': 'mere',
    'show_less': 'Vis mindre',
    'show_more': 'Vis mere',
    // Help Content - Morning Ritual (Danish)
    'help_morning_ritual_title': 'Morgenritual - Formål & Vejledning',
    'help_morning_ritual_purpose_title': 'Hvorfor et Morgenritual?',
    'help_morning_ritual_purpose':
        'En morgenpraksis, du selv bygger og derefter kører trin for trin, så den sker på samme måde hver dag uden at du skal huske rækkefølgen.',
    'help_morning_ritual_items_title': 'Timere og læsninger',
    'help_morning_ritual_items':
        'Byg dit ritual af to slags elementer:\n• Timer - tæller ned til meditation eller stille bøn og ringer til sidst. Du vælger lyden, og om den skal vibrere. Den ringer i op til et halvt minut, også på en låst telefon. En iPhone gør det kun, hvis appen må sende notifikationer med lyd: den bruger sin egen notifikationslyd og vibration og er stille på lydløs eller i Fokus; en timer uden lyd venter dér, til du åbner appen. På Android 12 og nyere ringer den til tiden, når "Alarmer og påmindelser" er slået til for appen i telefonens indstillinger, og ellers måske nogle minutter for sent.\n• Bøn - tekst du læser. Indsæt det, du bruger.\n\nEt bøn-element kan i stedet trække en "Just for Today"-læsning, som vælger én ud af ti hver morgen. Træk elementerne i den rækkefølge, du vil have dem.',
    'help_morning_ritual_practice_title': 'Daglig Praksis',
    'help_morning_ritual_practice':
        'Start fra fanen I dag og gå elementerne igennem, og fuldfør eller spring hvert enkelt over; du kan også gå tilbage. Kalenderen markerer de dage, du gennemførte, og Historik viser hvad du gjorde og den læsning, du fik.',

    // General Settings - Morning Ritual Auto-Load (Danish)
    'morning_ritual_settings': 'Morgenritual auto-indlæsning',
    'load_morning_ritual_toggle': 'Indlæs morgenritual om morgenen',
    'morning_start_time': 'Morgen starttid',
    'morning_end_time': 'Morgen sluttid',
    'morning_time_error': 'Starttid skal være før sluttid',
    'save_settings': 'Gem indstillinger',
    'settings_saved': 'Indstillinger gemt',
    'unsaved_changes': 'Du har ikke-gemte ændringer',

    // Calendar format toggle (table_calendar)
    'calendar_week': 'Uge',
    'calendar_month': 'Måned',
  },
};

String t(BuildContext context, String key) {
  final locale = Localizations.localeOf(context);
  return localizedValues[locale.languageCode]?[key] ??
      localizedValues['en']?[key] ??
      key; // fallback to key itself
}
