# EduMate

EduMate is an Arabic-first Flutter learning companion with a native floating
window on Android and Windows, local PDF/image text recognition, and a
grounded Gemini tutor API.

## Start here

- [Validation report and verified feature list](docs/VALIDATION_REPORT.md)
- [Architecture and current limitations](docs/ARCHITECTURE.md)
- [Flutter app notes](edumate_app/README.md)
- [Backend setup and API](backend/README.md)
- [دليل تجربة التطبيق على التليفون / Phone trial guide](docs/PHONE_TRIAL.md)

## Repository layout

```text
edumate_app/   Flutter client (Android, Windows, web)
backend/       Express + TypeScript pedagogical API
docs/          Architecture and engineering validation
```

## Important status note

Runtime overlay behavior, Rive animation, and some OCR paths are not fully
verified in this environment. Do not treat those items as working until the
checks listed in `docs/VALIDATION_REPORT.md` are completed on target devices.
