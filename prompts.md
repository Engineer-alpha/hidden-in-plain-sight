==================== PROMPT 1: MAP AND PINS ====================

Work ONLY inside this project folder. Never create files anywhere else.

This is a Serverpod + Flutter project for a hackathon called "Hidden in Plain Sight".
The app is "CampusChronicles": it shows the history and stories of places on
Delhi University North Campus, tied to the exact spot where the user is standing.

Rules for the whole project:
- Every story must have a visible source. Use clearly labelled PLACEHOLDER stories
  (title starts with "[Sample]") until I add real sourced ones. Never invent real history.
- Never store a user's own location. GPS is only compared with places on the device.
- Keep any API keys on the server only, never in the Flutter app.
- Target Chrome (web) first. I don't have the Android SDK or Visual Studio installed.
- Keep code simple and explain each file you change in plain words. I'm a beginner.

Step 1 only:
1. Add a Place model (YAML) with: title, story, source, latitude, longitude,
   radiusMeters (int), photoPath (optional), audioPath (optional), createdAt.
2. Add a server endpoint with getPlaces() that returns all places, and seed 6 sample
   places with coordinates around Delhi University North Campus.
3. Remove the default hello-world example.
4. In Flutter, show a full-screen map using flutter_map with OpenStreetMap tiles
   (no API key). Show a pin for every place from the server.
5. Tapping a pin opens a card with the title, story, and a "Source:" label.
6. Run serverpod generate and apply the migration. Then START the server and the
   Flutter app in Chrome yourself, and tell me when both are running.


==================== PROMPT 2: LOCATION FEATURE ====================

Work ONLY inside this project folder. Step 2 only: add the "you are here" feature.

1. Add the geolocator package and ask for location permission. It must work in
   Chrome (web). If permission is denied, show a friendly message and keep the
   map usable.
2. Show the user's position as a blue dot on the map.
3. Compare the user's position with every place. When the user is within a place's
   radiusMeters, automatically open that place's story card with a "You are here"
   label. Open it only once per place until the user leaves the radius.
4. Add a DEBUG panel (a small button in the upper-right corner) with a button
   "Simulate walking to <place>" for each place. It fakes the user's position next
   to that place so I can demo without moving. The blue dot should move smoothly
   toward the place over about 3 seconds.
5. Privacy: never send the user's location to the server and never store it. All
   distance checks happen on the device.
6. Restart the Flutter app yourself if needed, and tell me exactly what to click
   to test it. Explain the files you changed in plain words.


==================== PROMPT 3: ADD YOUR OWN STORY ====================

Work ONLY inside this project folder. Step 3 only: let users add their own story.

1. Add an "Add a story" button on the map screen.
2. It opens a form with: title, story, source, and a location picker. The user picks
   the location by tapping on the map (show a temporary pin where they tapped, and
   show its latitude and longitude). Use a default radiusMeters of 40.
3. The source field is REQUIRED. If it is empty, show an error and do not save.
   Also show this note on the form: "Only share stories you have the right to share.
   Do not include private details about people."
4. Add a server endpoint addStory that validates the fields (non-empty title, story
   and source, and latitude and longitude inside a sensible range) and saves the
   Place to the database.
5. After saving, the new pin must appear on the map immediately, without restarting
   the app, and the form closes.
6. Mark user-added stories with a small label "Community story" on the story card.
7. Never store or send the user's own GPS location. Only the location they pick on
   the map is saved.
8. Restart the server and app yourself if needed, run any migration, and tell me
   exactly how to test it. Explain the files you changed in plain words.


==================== PROMPT 4A: SMOOTHER MAP ====================

Work ONLY inside this project folder. Step 4A only: make the map zoom and pan
feel smoother.

Do NOT remove or change any existing feature. Keep the "Add a story" button, the
DEBUG panel with "Simulate walking", the blue dot, the pins and the story cards
exactly as they are.

1. Tune flutter_map for smooth zoom and pan on the web: enable scroll-wheel zoom
   and pinch zoom, set a sensible min and max zoom, and add a tile buffer so
   tiles load before they appear. Use a cancellable tile provider if the package
   supports it.
2. Add + and - zoom buttons on the map.
3. Add a "My location" button that recentres the map on the blue dot.
4. Don't change any server code, database model or generated files.
5. Restart the Flutter app yourself if needed and tell me what to click to test.
   Explain what you changed in plain words.


==================== PROMPT 4B: ANIMATIONS AND STORY CARD ====================

Work ONLY inside this project folder. Step 4B only: add animations and a better
story card.

Do NOT remove or change any existing feature. Keep the "Add a story" button, the
DEBUG panel with "Simulate walking", the blue dot, the zoom buttons, the
"My location" button, the pins and the story cards working exactly as they do now.

1. When the user taps a pin, move the map smoothly to that pin (a short animated
   fly-to) instead of jumping.
2. Add a gentle pulse or bounce animation to the pins. The pin the user is
   currently inside the radius of should pulse more strongly.
3. Show the story card as a bottom sheet that slides up smoothly and can be
   dragged down to close. Keep the title, the story, the "Source:" line and the
   "Community story" label visible. Make the source easy to read.
4. Keep the "You are here" label when the card opens because the user entered
   a place's radius.
5. Don't change any server code, database model or generated files.
6. Restart the Flutter app yourself if needed and tell me what to click to test.
   Explain what you changed in plain words.


==================== PROMPT 4C-1: INSTANT PIN AFTER SAVING ====================

Work ONLY inside this project folder. Do NOT remove or change any existing feature.
Keep the map draggable and zoomable, the "Add a story" button, the DEBUG panel,
the blue dot, the + and - buttons, the animations and the story cards.

Task: when a story is saved with addStory, show its pin on the map immediately,
without a page refresh. After the server returns the saved Place, add it to the
in-memory list of places and rebuild the map right away. Then move the map to the
new pin and open its card. If saving fails, show an error and add no pin.
Make small, careful edits and make sure the file has no syntax errors.
Don't touch server code, the database model or generated files.
Restart the app yourself and tell me how to test.


==================== PROMPT 4C-2: SWIPE TO PAN, PINCH TO ZOOM ====================

Work ONLY inside this project folder. Do NOT remove or change any existing feature.
Keep the "Add a story" button, DEBUG panel, blue dot, + and - buttons, My location
button, animations and story cards.

Task: on BOTH maps (the main map and the "pick a location" map in the Add a story
form) change how trackpad, mouse and touch input works, like Google Maps:

1. A two-finger swipe on a trackpad (it arrives as scroll events) must PAN the
   map in that direction. It must not zoom.
2. A trackpad pinch must ZOOM the map. In Chrome a pinch arrives either as
   PointerScaleEvent or as a scroll event with the Ctrl key held. Handle both.
   Ctrl + mouse wheel must also zoom. Keep the + and - buttons.
3. Click-and-drag with the mouse and one-finger drag on a touch screen must pan the
   map. Two-finger pinch on a touch screen must zoom. Double-tap or double-click
   zooms in one step.
4. Turn off the plain scroll-wheel zoom in InteractionOptions, and handle pointer
   signal events with a Listener around the map: scroll without Ctrl moves the map
   by the scroll delta (use the MapController and the current zoom), and Ctrl-scroll
   or scale events change the zoom smoothly around the cursor. Check the installed
   flutter_map version's documentation for the right names.
5. Prevent the browser page from scrolling or zooming while the cursor is over the map.
6. On the "pick a location" map, tapping must still place the pin at the exact
   tapped latitude and longitude, even after panning and zooming.
7. Make small, careful edits and make sure the files have no syntax errors.
   Don't touch server code, the database model or generated files.
Restart the app yourself and tell me how to test it.