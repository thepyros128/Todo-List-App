# Todo-List-App — "Mes listes"

Offline Android checklist app (Flutter): packing list before each trip, groceries, to-dos.

- Home screen with every list and its progress ("12 sur 27 cochés")
- Tap a title to open the list; tap the box **or** the text to check an item
- Add, edit, delete and drag to reorder items; order never changes when checking
- "Tout décocher" resets only the open list, with a few seconds to undo
- Auto-save after every change, works offline, no account
- French UI, Hebrew items shown right-to-left
- Starts empty: create as many lists as you want

## Build

The `android/` folder is generated in CI (`flutter create`) and patched by
`tool/patch_android.py`. The GitHub Actions workflow runs analyze + tests, then
builds a signed release APK (final signing is done outside GitHub with the owner's key).

Local: `flutter create --org com.thepyros128 --project-name mes_listes --platforms android . && python3 tool/patch_android.py && flutter test && flutter build apk`
