# ember-maplibre-gl

Declarative [MapLibre GL JS](https://maplibre.org/maplibre-gl-js/docs/) components for [Ember.js](https://emberjs.com/).

[Demo and docs](https://johanrd.github.io/ember-maplibre-gl)

## Installation

```bash
pnpm add ember-maplibre-gl
```

Import the MapLibre CSS in your app CSS, or in the module below:

```css
@import 'maplibre-gl/dist/maplibre-gl.css';
```

### MapLibre v6+: configure the worker

In a bundled app, MapLibre v6 cannot find its worker file. Call `setWorkerUrl`
before the first map is created. With Vite, you can wrap the component in a module:

```ts
// app/components/maplibre-gl.ts
import 'maplibre-gl/dist/maplibre-gl.css';
import { setWorkerUrl } from 'maplibre-gl';
import maplibreWorkerUrl from 'maplibre-gl/dist/maplibre-gl-worker.mjs?worker&url';

setWorkerUrl(maplibreWorkerUrl);

export { default } from 'ember-maplibre-gl/components/maplibre-gl';
```

Import `MapLibreGL` from this module, not from `ember-maplibre-gl`. Then
MapLibre loads only with the code that shows a map.

See the [MapLibre installation docs](https://maplibre.org/maplibre-gl-js/docs/#installation)
for webpack and other bundlers, and the
[v5 → v6 migration guide](https://maplibre.org/maplibre-gl-js/docs/guides/v5-to-v6-migration-guide/)
for the other v6 changes. MapLibre v5 needs no worker setup.

Also add to your `vite.config`:

```js
optimizeDeps: {
  // maplibre-gl is a single pre-bundled ESM file; prebundling it only breaks
  // its sourcemap paths (a wall of "source file outside its package" warnings
  // at dev startup). Served directly, the maps resolve to the package's src/.
  exclude: ['maplibre-gl'],
},
```

## Usage

```gts
import MapLibreGL from 'ember-maplibre-gl/components/maplibre-gl';

<template>
  <MapLibreGL 
    @initOptions={{hash style="https://demotiles.maplibre.org/style.json" center=(array -74.5 40) zoom=9 }} 
  as |map|>
    <map.source @options={{hash type="geojson" data=this.geojson}} as |source|>
      <source.layer @options={{hash type="circle" paint=(hash circle-color="#007cbf" circle-radius=8)}} />
    </map.source>
    <map.marker @lngLat={{array -74.5 40}} @defaultPin={{true}} as |marker|>
      <marker.popup>Hello!</marker.popup>
    </map.marker>
    <map.on @event="click" @action={{this.handleClick}} />
  </MapLibreGL>
</template>
```

### Using Mapbox GL JS

Pass the `mapbox-gl` module as `@mapLib`. The map, markers and popups then come from Mapbox GL JS:

```gts
import mapboxgl from 'mapbox-gl';
import 'mapbox-gl/dist/mapbox-gl.css';

<template>
  <MapLibreGL @mapLib={{mapboxgl}} @initOptions={{hash style=this.style}} as |map|>
    <map.marker @lngLat={{array -74.5 40}}>Here</map.marker>
  </MapLibreGL>
</template>
```

- Tested with Mapbox GL JS v1 (1.13). Later versions need an access token and are not covered by the tests.
- The component types are MapLibre's, so Mapbox-only options and controls may need a cast.
- An image source's `url` changed before its first image has loaded is ignored by Mapbox GL JS v1.
- Change the style with `map.setStyle(style, { diff: false })`. Mapbox GL JS v1 fires no `style.load` for a diffed `setStyle()`, so the components do not add their sources, layers and images again, and `@reuseMaps` pools the map under its first style.
- `maplibre-gl` stays a peer dependency.

## Components

| Component | Description |
|-----------|-------------|
| `<MapLibreGL>` | Main map container, yields all sub-components |
| `<map.source>` | Add data sources (GeoJSON, vector, raster) |
| `<source.layer>` | Style and render source data |
| `<map.marker>` | Place markers with custom Ember content |
| `<map.popup>` | Standalone or marker-attached popups |
| `<map.on>` | Declarative event handling |
| `<map.control>` | Add map controls |
| `<map.image>` | Load images for symbol layers |
| `<map.call>` | Call map methods imperatively |


## Compatibility
- Ember.js v3.28 or above
- Embroider v2 addon
- MapLibre GL JS v5 and above (for v6+, configure the worker — see
  [Installation](#maplibre-v6-configure-the-worker) and the
  [v5 → v6 migration guide](https://maplibre.org/maplibre-gl-js/docs/guides/v5-to-v6-migration-guide/))
- Mapbox GL JS v1 through `@mapLib` (see [Using Mapbox GL JS](#using-mapbox-gl-js))


## Acknowledgements

This project is derived from [ember-mapbox-gl](https://github.com/kturney/ember-mapbox-gl) by [Kyle Turney](https://github.com/kturney) and contributors, rewritten for [MapLibre GL JS](https://maplibre.org/) and modern Ember (Glimmer components, template-tag `.gts`, Embroider v2).

## Contributing

See the [Contributing](CONTRIBUTING.md) guide for details.

## License

This project is licensed under the [MIT License](LICENSE.md).
