# Changelog

## Release (2026-12-10)

* ember-maplibre-gl 0.10.1 (patch)

#### :bug: Bug Fix
* `ember-maplibre-gl`
  * [#78](https://github.com/johanrd/ember-maplibre-gl/pull/78) Same-id layer replacement adds the new layer; destroy leaves a style's layer ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- Johan Røed ([@johanrd](https://github.com/johanrd))

## Release (2026-12-09)

* ember-maplibre-gl 0.10.0 (minor)

#### :rocket: Enhancement
* `ember-maplibre-gl`
  * [#71](https://github.com/johanrd/ember-maplibre-gl/pull/71) Support Mapbox GL JS through @mapLib ([@johanrd](https://github.com/johanrd))
  * [#66](https://github.com/johanrd/ember-maplibre-gl/pull/66) Add @defaultPin to show MapLibre's default pin for a marker ([@johanrd](https://github.com/johanrd))

#### :bug: Bug Fix
* `ember-maplibre-gl`
  * [#75](https://github.com/johanrd/ember-maplibre-gl/pull/75) Keep a source that a same-id component took over ([@johanrd](https://github.com/johanrd))
  * [#63](https://github.com/johanrd/ember-maplibre-gl/pull/63) Remove a source that a sibling map.layer uses; update image source url ([@johanrd](https://github.com/johanrd))
  * [#65](https://github.com/johanrd/ember-maplibre-gl/pull/65) Add a GeoJSON source empty while its data is missing ([@johanrd](https://github.com/johanrd))
  * [#67](https://github.com/johanrd/ember-maplibre-gl/pull/67) Make control.on listen to the new control after @control changes ([@johanrd](https://github.com/johanrd))
  * [#68](https://github.com/johanrd/ember-maplibre-gl/pull/68) Show the error block only when the map's style fails to load ([@johanrd](https://github.com/johanrd))
  * [#64](https://github.com/johanrd/ember-maplibre-gl/pull/64) Reset a layer's paint, layout, filter and zoom range when dropped from @options ([@johanrd](https://github.com/johanrd))
  * [#70](https://github.com/johanrd/ember-maplibre-gl/pull/70) Call @mapLoaded on a reused map after its listeners and destructor are registered ([@johanrd](https://github.com/johanrd))
  * [#69](https://github.com/johanrd/ember-maplibre-gl/pull/69) Don't claim or remove an image whose name is already taken ([@johanrd](https://github.com/johanrd))

#### :house: Internal
* `ember-maplibre-gl`
  * [#76](https://github.com/johanrd/ember-maplibre-gl/pull/76) Trim comments that restate the code; document the image name limit after setStyle() ([@johanrd](https://github.com/johanrd))
  * [#74](https://github.com/johanrd/ember-maplibre-gl/pull/74) Docs: what stays on a reused map, when a map is not kept, and when @mapLoaded runs ([@johanrd](https://github.com/johanrd))
  * [#72](https://github.com/johanrd/ember-maplibre-gl/pull/72) Docs: say what a reused map takes from @initOptions ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- Johan Røed ([@johanrd](https://github.com/johanrd))

## Release (2026-11-13)

* ember-maplibre-gl 0.9.0 (minor)

#### :rocket: Enhancement
* `ember-maplibre-gl`
  * [#61](https://github.com/johanrd/ember-maplibre-gl/pull/61) Add sources, layers and images again after setStyle() (needs maplibre-gl 5.16+; a missing @before now adds the layer on top) ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- Johan Røed ([@johanrd](https://github.com/johanrd))

## Release (2026-10-30)

* ember-maplibre-gl 0.8.0 (minor)

#### :rocket: Enhancement
* `ember-maplibre-gl`
  * [#58](https://github.com/johanrd/ember-maplibre-gl/pull/58) Wait for map and image loads in tests ([@johanrd](https://github.com/johanrd))

#### :bug: Bug Fix
* `ember-maplibre-gl`
  * [#59](https://github.com/johanrd/ember-maplibre-gl/pull/59) Replace isPresent from @ember/utils with native checks ([@johanrd](https://github.com/johanrd))

#### :house: Internal
* `ember-maplibre-gl`
  * [#57](https://github.com/johanrd/ember-maplibre-gl/pull/57) docs: better perf and precision in hero example ([@johanrd](https://github.com/johanrd))
  * [#56](https://github.com/johanrd/ember-maplibre-gl/pull/56) fix(docs): configure the MapLibre v6 worker so the examples render ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- Johan Røed ([@johanrd](https://github.com/johanrd))

## Release (2026-08-25)

* ember-maplibre-gl 0.7.1 (patch)

#### :bug: Bug Fix
* `ember-maplibre-gl`
  * [#52](https://github.com/johanrd/ember-maplibre-gl/pull/52) fix: match an evented object structurally, not as MapLibre `Evented` ([@johanrd](https://github.com/johanrd))

#### :memo: Documentation
* `ember-maplibre-gl`
  * [#49](https://github.com/johanrd/ember-maplibre-gl/pull/49) fix(docs): use the named MercatorCoordinate import for MapLibre v6 ([@johanrd](https://github.com/johanrd))
  * [#50](https://github.com/johanrd/ember-maplibre-gl/pull/50) docs(call): correct the reactivity contract, and prove it with a test ([@johanrd](https://github.com/johanrd))
  * [#47](https://github.com/johanrd/ember-maplibre-gl/pull/47) Recommend excluding maplibre-gl from Vite dep optimization ([@johanrd](https://github.com/johanrd))

#### :house: Internal
* `ember-maplibre-gl`
  * [#55](https://github.com/johanrd/ember-maplibre-gl/pull/55) ci: add the trailing newline release-plan omits ([@johanrd](https://github.com/johanrd))
  * [#54](https://github.com/johanrd/ember-maplibre-gl/pull/54) chore: update dev dependencies, modernise docs examples ([@johanrd](https://github.com/johanrd))
  * [#51](https://github.com/johanrd/ember-maplibre-gl/pull/51) deps: update the docs app, declare maplibre-gl, move to TypeScript 6 ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- Johan Røed ([@johanrd](https://github.com/johanrd))

## Release (2026-07-26)

* ember-maplibre-gl 0.7.0 (minor)

#### :rocket: Enhancement
* `ember-maplibre-gl`
  * [#45](https://github.com/johanrd/ember-maplibre-gl/pull/45) Support MapLibre GL JS v6 — v6 apps must configure the map worker (see README) ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- Johan Røed ([@johanrd](https://github.com/johanrd))

## Release (2026-06-05)

* ember-maplibre-gl 0.6.2 (patch)

#### :house: Internal
* `ember-maplibre-gl`
  * [#43](https://github.com/johanrd/ember-maplibre-gl/pull/43) update release plan settings ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- Johan Røed ([@johanrd](https://github.com/johanrd))

## Release (2026-06-05)

* ember-maplibre-gl 0.6.1 (patch)

#### :bug: Bug Fix
* `ember-maplibre-gl`
  * [#41](https://github.com/johanrd/ember-maplibre-gl/pull/41) Guard source/layer upserts against WebGL context loss ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- Johan Røed ([@johanrd](https://github.com/johanrd))

## Release (2026-05-06)

* ember-maplibre-gl 0.6.0 (minor)

#### :rocket: Enhancement
* `ember-maplibre-gl`
  * [#40](https://github.com/johanrd/ember-maplibre-gl/pull/40) perf: equality-guard layer/source upserts and harden reuse pool ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- Johan Røed ([@johanrd](https://github.com/johanrd))

## Release (2026-03-23)

* ember-maplibre-gl 0.5.0 (minor)

#### :rocket: Enhancement
* `ember-maplibre-gl`
  * [#38](https://github.com/johanrd/ember-maplibre-gl/pull/38) feat: export named option types for consumer use ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- [@johanrd](https://github.com/johanrd)

## Release (2026-03-23)

* ember-maplibre-gl 0.4.1 (patch)

#### :bug: Bug Fix
* `ember-maplibre-gl`
  * [#35](https://github.com/johanrd/ember-maplibre-gl/pull/35) fix: override @babel/runtime to resolve GHSA-968p-4wvh-cqc8 ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- [@johanrd](https://github.com/johanrd)

## Release (2026-03-22)

* ember-maplibre-gl 0.4.0 (minor)

#### :rocket: Enhancement
* `ember-maplibre-gl`
  * [#29](https://github.com/johanrd/ember-maplibre-gl/pull/29) Yield the `on` component also from the Control component ([@johanrd](https://github.com/johanrd))

#### :memo: Documentation
* `ember-maplibre-gl`
  * [#28](https://github.com/johanrd/ember-maplibre-gl/pull/28) add tests and clarify effectful onMapLoaded should use requestAnimationFrame ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- [@johanrd](https://github.com/johanrd)

## Release (2026-03-22)

* ember-maplibre-gl 0.3.1 (patch)

#### :bug: Bug Fix
* `ember-maplibre-gl`
  * [#26](https://github.com/johanrd/ember-maplibre-gl/pull/26) Generate API docs from JSdocs ([@johanrd](https://github.com/johanrd))

#### :house: Internal
* `ember-maplibre-gl`
  * [#24](https://github.com/johanrd/ember-maplibre-gl/pull/24) fix ci ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- [@johanrd](https://github.com/johanrd)

## Release (2026-03-22)

* ember-maplibre-gl 0.3.0 (minor)

#### :rocket: Enhancement
* `ember-maplibre-gl`
  * [#19](https://github.com/johanrd/ember-maplibre-gl/pull/19) Add Mapbox example ([@johanrd](https://github.com/johanrd))

#### :house: Internal
* `ember-maplibre-gl`
  * [#21](https://github.com/johanrd/ember-maplibre-gl/pull/21) Update description ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- [@johanrd](https://github.com/johanrd)

## Release (2026-03-21)

* ember-maplibre-gl 0.2.5 (patch)

#### :bug: Bug Fix
* `ember-maplibre-gl`
  * [#18](https://github.com/johanrd/ember-maplibre-gl/pull/18) Error handling ([@johanrd](https://github.com/johanrd))
  * [#16](https://github.com/johanrd/ember-maplibre-gl/pull/16) flaky ci ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- [@johanrd](https://github.com/johanrd)

## Release (2026-03-21)

* ember-maplibre-gl 0.2.4 (patch)

#### :bug: Bug Fix
* `ember-maplibre-gl`
  * [#14](https://github.com/johanrd/ember-maplibre-gl/pull/14) Docs generation ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- [@johanrd](https://github.com/johanrd)

## Release (2026-03-21)

* ember-maplibre-gl 0.2.3 (patch)

#### :bug: Bug Fix
* `ember-maplibre-gl`
  * [#12](https://github.com/johanrd/ember-maplibre-gl/pull/12) any arg ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- [@johanrd](https://github.com/johanrd)

## Release (2026-03-21)

* ember-maplibre-gl 0.2.2 (patch)

#### :bug: Bug Fix
* `ember-maplibre-gl`
  * [#10](https://github.com/johanrd/ember-maplibre-gl/pull/10) add maplibre as peer ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- [@johanrd](https://github.com/johanrd)

## Release (2026-03-21)

* ember-maplibre-gl 0.2.1 (patch)

#### :bug: Bug Fix
* `ember-maplibre-gl`
  * [#9](https://github.com/johanrd/ember-maplibre-gl/pull/9) m2 ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- [@johanrd](https://github.com/johanrd)

## Release (2026-03-21)

* ember-maplibre-gl 0.2.0 (minor)

#### :rocket: Enhancement
* `ember-maplibre-gl`
  * [#6](https://github.com/johanrd/ember-maplibre-gl/pull/6) m ([@johanrd](https://github.com/johanrd))

#### :house: Internal
* `ember-maplibre-gl`
  * [#5](https://github.com/johanrd/ember-maplibre-gl/pull/5) Prepare Release vnull ([@github-actions[bot]](https://github.com/apps/github-actions))

#### Committers: 2
- GitHub Actions [Bot] ([@github-actions](https://github.com/apps/github-actions))
- [@johanrd](https://github.com/johanrd)






## Release (2026-03-21)

* ember-maplibre-gl 0.1.2 (patch)

#### :house: Internal
* `ember-maplibre-gl`
  * [#4](https://github.com/johanrd/ember-maplibre-gl/pull/4) docs/styles ([@johanrd](https://github.com/johanrd))
  * [#2](https://github.com/johanrd/ember-maplibre-gl/pull/2) release-plan ([@johanrd](https://github.com/johanrd))

#### Committers: 1
- [@johanrd](https://github.com/johanrd)
