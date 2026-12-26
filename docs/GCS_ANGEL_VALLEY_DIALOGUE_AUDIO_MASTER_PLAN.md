# GCS: Grand City Stories — Angel Valley Dialogue & Audio Master Plan

Status: Approved planning baseline; dialogue writing and audio implementation are separate tasks.

## Creative direction
Preserve the established GCS identity and Angel Valley city design. Keep the existing city/world plan, normal civilian NPCs, police, Army, Military Base, Navy and other planned locations. Dialogue must support the game's fictional story and ambient city life. Do not replace the established design with a new concept.

## Dialogue libraries to author
1. Civilian NPCs: greetings, short conversations, directions, shops, markets, traffic comments, weather, tourists, vendors, family-friendly everyday lines.
2. Pedestrians and crowds: ambient chatter, reactions to the player, location-specific comments, day/night variations.
3. Police: routine patrol greetings, traffic directions, public-safety announcements, station desk dialogue, respectful interactions and non-graphic arrest/custody story lines.
4. Army and Military Base: gate reception, visitor guidance, training-ground ambience, base announcements, duty changes, general fictional service dialogue.
5. Navy and Naval Area: harbour greetings, dock/visitor guidance, ship-tour ambience, weather/sea announcements, patrol-status flavour lines, base reception.
6. Air Force / Airport / aviation staff: terminal announcements, ground crew ambience, visitor directions and flight-status flavour lines.
7. Shops, malls, restaurants, garages and services: greetings, opening hours, purchase/service prompts, queue chatter and directions.
8. Emergency and city services: ambulance/fire station reception, road maintenance, public transport and civic announcements.
9. Story characters and missions: protagonist conversations, mission briefings, follow-up lines and location-triggered scenes.
10. Wildlife ambience: non-verbal animal/bird calls and environmental sounds, separate from spoken NPC dialogue.

## Language and voice
- Primary: natural Hindi / Hinglish, with optional English lines for airport, tourist and international-city flavour.
- Write original dialogue; use licensed voice packs or recordings with permission. Do not rip dialogue from films, games, YouTube or other copyrighted sources.
- Keep each line short enough for mobile play. Provide subtitles and a text fallback.
- Use distinct voice profiles by character role without stereotyping; support mute, volume and subtitle controls.
- Keep offline NPC voice conversation / mic-driven AI as the separately planned Update 2 proposal unless deliberately re-scoped.

## Audio asset plan
- Organize by role, location, language and context (e.g. audio/dialogue/hi/civilian/market/).
- Use OGG Vorbis or another Godot-supported compressed format for long dialogue; keep source masters separately.
- Track speaker, line ID, language, licence/source, subtitle, file path and intended trigger in a manifest.
- Ambient crowd beds should be low-volume and non-repeating where practical; avoid playing every NPC line at once.
- Use original/licensed audio only; record attribution and licence in the manifest.

## Trigger and performance design
- Use proximity, conversation/interact button, mission state, location, time-of-day and NPC schedule triggers.
- Add cooldowns and random selection to prevent repetitive lines.
- Use voice priority: mission/story > direct interaction > nearby NPC > distant ambience.
- Limit simultaneous voices for mobile performance; stream longer files and preload only nearby lines.
- Provide subtitles and text if a voice file is missing.

## Implementation sequence
1. Inventory current NPC, police, military, navy, airport and city scene scripts/assets; do not overwrite existing authored designs.
2. Build a dialogue manifest and reusable dialogue trigger/player system.
3. Write and review Hindi/Hinglish lines by category.
4. Record or obtain licensed voice files and validate format, duration, volume and licence.
5. Connect dialogue triggers to NPCs and locations.
6. Add subtitles, settings, cooldowns and mobile audio limits.
7. Validate in one consolidated Godot run after the planned content pass.

## Explicit non-goals
- Do not claim voice packs or dialogue are installed until the actual files exist in the repository and are referenced by scenes/scripts.
- Do not claim the live mic-based offline AI conversation system is part of the current release; it remains a separately scoped Update 2 proposal.
- Do not replace the existing GCS city design or remove police, Army, Military Base or Navy content as part of dialogue work.
