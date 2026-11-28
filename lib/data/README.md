# data

`PlayerProfile` stores the local best score, top ten rounds, selected ball, background, sound, vibration, and language in `shared_preferences`. The JSON format is version 1; the `hoopflick.profile` key is preserved across updates.

`customization_catalog.dart` contains nine ball designs and three built-in backgrounds. `background_photo.dart` imports photos from the system gallery into the app's local files. `challenges.dart` defines six challenges and tracks progress; this module has no Flutter or Flame dependencies. `app_language.dart` defines the RU/EN options.
