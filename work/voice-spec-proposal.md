# Proposed spec sentences for the Phonon voice (waits for Vince's yes)

| Where | Now | New |
| --- | --- | --- |
| engineering-spec 2, rule 4 | No server, no account, no third-party packages. | No server, no account, no third-party packages except Phonon, the voice. |
| engineering-spec Settings, Voice | Voices already on the device only (D-43). Best installed Apple voice (D-44) | Zoey, Toby and Easton come with the app (Phonon). Apple's voices on the device can be chosen too (D-43). Default Zoey (D-44) |
| engineering-spec, before the framework table | Apple frameworks only. [S] | Apple frameworks only, except Phonon for the voice. [S] |
| engineering-spec framework table, Voice | `AVSpeechSynthesizer`, best installed voice by default (D-43) | Phonon 31M on the device. `AVSpeechSynthesizer`, best installed voice, reads while Phonon loads and whenever it fails |
| engineering-spec rules and CLAUDE.md | No third-party packages, no network calls, no analytics. | No third-party packages except Phonon for the voice, no network calls, no analytics. |
| ui-spec 4.17, Voice (83) | Automatic: The best voice on this iPhone. Then the voices on the device. "Only voices already on this iPhone show up here." | Zoey, Toby, Easton. Then the Apple voices on the device. "Zoey, Toby and Easton come with Blyndfold. The others are already on this iPhone." |
| ui-spec Settings list, Voice | Automatic | Zoey |
| ui-spec film, line 1299 | The voice is an Apple voice on the device, at normal speed | The voice is Zoey, at normal speed |
| ui-spec 9.1, credits | - | Phonon 31M by Gradium, with its package and voices, and their licences |

After the yes: the voice loads by itself when the app opens, the switch and the test page go, and the credits are checked against the licence files.
