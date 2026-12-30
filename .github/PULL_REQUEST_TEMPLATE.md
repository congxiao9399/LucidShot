## Summary
- Briefly describe what this PR adds or fixes.

## Platform(s) Affected
- [ ] macOS (`Sources/LucidShotCore`, `Sources/LucidShot`)
- [ ] Windows (`windows/src/LucidShot.Core`, `windows/src/LucidShot.Windows`)
- [ ] Localizations (`Sources/LucidShotCore/Resources/Locales/*.json`)
- [ ] Documentation / Website (`README*.md`, `docs/`)

## Verification Checklist
- [ ] `swift test` passes on macOS (if macOS code or shared Locales changed)
- [ ] `dotnet test windows/tests/LucidShot.Core.Tests/LucidShot.Core.Tests.csproj` passes (if Windows or shared Locales changed)
- [ ] No personal API keys, local paths, or secrets committed
