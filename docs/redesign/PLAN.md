# InteChat 2.0 redesign: plan

Reference mockups: 25 PNG files (kept outside the repository).

## Screens, files, widgets

| Phase | Screen | File (lib/features/) | Built from (lib/core/ui/) |
|---|---|---|---|
| 1 done | Tokens, themes, components, gallery | core/ | all of the below |
| 2 done | Adaptive shell | new core/ui/app_shell.dart, home/home_screen.dart | bottom bar, rail, sidebar, right panel |
| 2 done | Home | dashboard/presentation/* | LiveBanner, advisor card, AppCard, AppAvatar, ChannelTile |
| 3 done | Sign in, sign up, reset, splash | auth/*.dart | AppTextField, AppButton, AppChip; new AuthHero |
| 4 done | Messages | home/chat_list_screen.dart | ChatListTile, AppChip, AppAvatar |
| 4 done | Chat, channel chat | chat/chat_screen.dart, channels/presentation/channel_chat_screen.dart | MessageBubble, DateChip, composer; voice waveform in core/media |
| 4 done | New chat, new group, group info, profile | search/presentation/user_search_screen.dart, chat/create_group_screen.dart, chat/group_info_screen.dart, profile/user_profile_screen.dart | AppTextField, AppChip, AppCard |
| 5 done | Channels and create sheet | channels/presentation/channel_discovery_screen.dart (new tab) | ChannelTile, AppChip |
| 5 done | Events, detail (new route), host, schedule | conference/presentation/*, events/my_schedule_screen.dart | EventCard, EventDateBlock, LiveBadge; new WeekStrip |
| 6 | Search, AI chat, advisor, notifications | search/, ai_advisor/, notifications/ | SectionLabel, MessageBubble, EmptyState |
| 6 | Me, edit profile, change password, presence | settings/presentation/*, profile/edit_profile_screen.dart, presence/presence.dart | AppCard, AppTextField, AppAvatar |
| 7 | Polish | all | no hard-coded colors, dark pass, 360px at 1.3x, web build |

## Where the app cannot match the design

No backend is added. Hidden behind `lib/core/feature_flags.dart` or left out:

| Design element | Why | Instead |
|---|---|---|
| Feed, posts, jobs, "New post" | no data | live events, active channels, advisor, people |
| Voice lounges, calls in chat, screen sharing | no feature | call buttons hidden; events keep "Join" by link |
| Threads, reactions, "Seen by", typing, mentions | no data | left out |
| Connections, "Open to mentor", stats, headline, skills, city | not in the user model | name, @username, bio |
| Skill path "5/8" | no milestones | advisor card without progress |
| Member and online totals, "N online" per channel | would need new reads | channel member counts only |
| Community name "Astana Dev Hub", other spaces | one community | "InteChat", one item in the rail |
| "Keep me signed in" | sessions always persist | left out |
| Language switch | no translations | left out |
| Agenda, end time, "link unlocks 10 min before" | not in the event model | description; 2 hours, as the calendar link assumes |
| "Powered by Gemini" | the advisor runs on Claude | "Powered by Claude" |
| Channel categories Mobile/AI/Cloud | stored: Development, Infrastructure, Community, General | stored ones |

## Deviations so far

- The app still starts dark. The default becomes light at the end of phase 6, when no screen
  has hard-coded dark backgrounds left.
- The gallery: `flutter run -d chrome --dart-define=UI_GALLERY=true`.
- Phase 2: the old `features/dashboard` is replaced by `home/home_view.dart`; the Chats list|chat
  split on tablet and desktop is done with the chat list in phase 4. On desktop a channel opens
  next to the sidebar; on phones it opens full screen.
- "People to meet" reads a few other profiles (`suggestedPeople`), and "Message" opens a direct
  chat. There is no Connect.
- Phase 3: sign-up shows "Looks good" for a username with a valid format, not "Available":
  checking whether a name is taken needs a signed-in user (the database rules), so a taken name is
  reported when the account is created. "Terms of Service" and "Privacy Policy" are bold, not links:
  there are no such pages yet. "Keep me signed in" is left out: sessions always persist. The
  theme now uses standard visual density: Flutter's compact default on web shrank buttons to 44px.
- Phase 4: the list | chat split works from tablet width; on phones a chat opens full screen.
  "Online now" reads the profiles of up to twelve recent direct chats (already cached for avatars).
  Chat headers have no call buttons (`kEnableInAppCalls`); group info has Mute, Add and Photo in
  place of Call, Video, Mute and Search, and no "Media, files & links" row (it would need a new
  query). The profile no longer shows the e-mail address of other people. The "Mentions" filter,
  read ticks and "is typing" stay off: there is no data.
- Phase 5: the detailed `ConferenceCard` is gone; every list uses `EventCard` and a tap opens
  the new event page, where "I'm going", add-to-calendar and, for the host, edit and delete live.
  An event has no end time, so the page shows the start only; the calendar link and the "live"
  window assume two hours. There is no share button (no page to link to) and no "link unlocks
  10 minutes before". "Reminder on" is not shown: reminders do not exist. Channel categories are
  the stored ones; "N online" per channel is not shown. Initialize-default-channels is in the
  channels overflow menu.
- Phase 6: search tabs and highlight, AI advisor ("Powered by Claude"), notifications built from
  live unread data, Me, edit profile (no skills or mentor: no backend), change password with a
  rules checklist. Light is now the default theme.
- Phase 7: remaining literals are the category palette (`categories.dart`), white overlays on
  coloured headers and stored channel colours in `channel_service.dart` (data, not styling).
  Analyze clean, 82 tests pass, web and debug APK build. Not deployed; no PR opened.
