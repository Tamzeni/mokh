# Contributing

Thanks for taking an interest. Bug reports, fixes and new game ideas are welcome.

- **Bugs and ideas:** open an issue using one of the templates.
- **Changes:** open a pull request against `main`; direct pushes are not allowed. Keep it small
  and focused, one logical change per pull request.
- **A new game** is one file under `Mokh/Games/<Area>/` (its `GameInfo`, a pure `Logic` struct and
  its view; `Speed/TwinCheck.swift` is the reference), an entry in `Catalog`, and a generator
  test in `MokhTests`.
- **Keep it original.** Names, art, text and level designs must be your own. Do not copy another
  app's games, characters, artwork or wording.
- **Tests:** the unit tests run on every pull request. Run them locally first (see the README).
  If you change a game, run its area's UI test (for example `-only-testing:MokhUITests/AllGamesUITests/testSpeed`);
  if you change shared round or layout code, run all of `MokhUITests`, and on an iPad simulator `testSmokeOneGamePerArea`.
- **Dependencies:** please do not add new ones without discussing it in an issue first.
- **Commits:** conventional commits with a sentence-case subject, for example
  `fix(sum-drop): Keep answers within four digits`.

Security problems: see [SECURITY.md](SECURITY.md), not the issue tracker.

By contributing you agree that your contribution is licensed under the MIT License, see [LICENSE](LICENSE).

## Leak scan

Every commit is scanned for secrets and personal details (emails, phone numbers, home folder paths, Apple account
IDs, key files). Turn the same check on locally, so a leak is stopped before it is committed:

```sh
brew install gitleaks
git config core.hooksPath .githooks
```

The rules are in `.gitleaks.toml`. Words that may not even be named here go in `~/.config/mokh/private-terms.txt`,
one per line, on your own machine.
