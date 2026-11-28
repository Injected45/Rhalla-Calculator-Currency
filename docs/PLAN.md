# Flutter conversion

User approved implementation for Android and iOS, preserving the supplied HTML design and behavior.

1. Generate native Flutter platforms.
2. Test and implement the nine reference rates, Arabic/Persian decimal normalization, validation, sale formula and formatting.
3. Implement RTL green/gold UI, preset profit, live validation, serial local persistence, clipboard fallback and confirmed reset.
4. Test calculations, corrupt storage, UI edits/reset and small screens; analyze; attempt Android build.
5. Deliver source archive and Arabic run/build instructions. iOS compilation requires macOS/Xcode.

Structure: lib/calculator.dart (pure domain), lib/storage.dart (persistence), lib/main.dart (UI), test/ (regressions). No backend, accounts or market-rate service.
