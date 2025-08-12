Drzemki Dziecka — repo do łatwego pobrania podpisanego APK (GitHub Actions)
==========================================================================

Jak użyć (skrót):
1) Wgraj zawartość tej paczki do pustego repo na GitHub.
2) Dodaj sekrety: ANDROID_KEYSTORE_B64, ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS, ANDROID_KEY_PASSWORD.
3) Actions → Build Signed Flutter APK → Run workflow → pobierz artefakt 'drzemki-apk' (app-release.apk).

Zawartość:
- app_payload/ (kod Flutter + pliki widżetu Android + manifest snippet)
- .github/workflows/build_signed.yml (workflow: tworzy projekt, wstrzykuje kod, podpisuje, buduje i publikuje APK)

Domyślny package: com.example.drzemki (możesz zmienić w workflow i pliku Kotlin).
