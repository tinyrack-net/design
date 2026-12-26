# Tinyrack UI Repository Guidance

## One language on Web and Flutter

- Change the design language on both platforms in the same change: tokens,
  surface families, named sizes, hierarchy and public vocabulary. Native
  mechanics and APIs may differ. Put shared values in the common or theme
  tokens, not in one platform file. Say so explicitly if a counterpart is
  intentionally absent.
- Floating surfaces have one owner per platform: `layer-parts.css` and
  `internal/floating.dart`. `scripts/floating-language.test.ts` compares them.

## Flutter geometry contracts

- For every new Flutter component or public layout contract, add a rendered
  relationship test against its neighbors and a representative example.
  Document ownership of spacing, interaction and accessibility. When misuse
  is statically identifiable, ship a registered checker rule with failing
  and passing fixtures. Verify both strict and compatibility modes. Never
  suppress a diagnostic to ship an example or consumer.

- Describe the relationship before choosing tokens. Controls own their internal
  layout; a single parent owns related outer insets, gaps and dividers. Promote
  repeated compositions to components instead of layering padding in consumers.
- Use TRListCard for bordered rows, TRNavigationGroup for undivided peers and
  TRDividedRows for an embedded divided section. Do not patch child heights or
  insert per-row spacers. Match skeleton and loaded geometry.
- Measure the painted surface against its neighbors and inner frame using
  packages/ui_flutter/test/support/geometry.dart. A hard-coded token assertion
  alone is not a geometry test. Cover the actual composition and adjacent states
  (selection, hover, press, keyboard focus), densities, direction and text scale.
- For a visual regression capture the same browser route and state before and
  after. Check related call sites and add negative and positive fixtures for
  statically recognizable mistakes in tinyrack_ui_check.


For an established user-visible product defect or regression, use `$fix-bugs`
and follow `.agents/skills/fix-bugs/SKILL.md`. Do not trigger it for routine
documentation corrections, dependency maintenance, unrelated flaky CI, or an
external-service incident unless a product-code defect is established.

When adding a public Tinyrack UI component or changing its public API, behavior,
styling contract, architecture, or package subpath, use
`$tinyrack-component-development` and follow
`.agents/skills/tinyrack-component-development/SKILL.md`. Do not trigger it for
standalone documentation copy edits, generic test review, dependency
maintenance, or release-only work.

For any task that versions, tags, publishes, retries, or verifies an
`@tinyrack/ui`, `@tinyrack/docs`, or `tinyrack_ui` package release, use
`$tinyrack-package-release` and follow
`.agents/skills/tinyrack-package-release/SKILL.md`. This covers both the npm
packages and the `tinyrack_ui` Flutter package published to pub.dev.

When writing, rewriting, translating, or reviewing public Tinyrack UI
documentation under `packages/homepage/app/content`, or documentation-facing
copy and examples under `packages/homepage/app/documentation`, use
`$tinyrack-documentation-writing` and follow
`.agents/skills/tinyrack-documentation-writing/SKILL.md`. Do not trigger it for
release notes, changelogs, contributor README files, source-code comments, or
documentation infrastructure changes without public copy.

For an established public component behavior bug, use both skills and apply
each skill's scope-based verification guidance.

For package releases that contain UI component changes, use both the package
release and component-development skills.

For public component changes that also update localized documentation, use the
component-development and documentation-writing skills together.
