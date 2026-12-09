# MapLibreGL

<!-- DESCRIPTION -->
The root map component. Renders a MapLibre GL JS map and yields pre-bound child
components for adding sources, layers, markers, popups, controls, and event listeners.

The block is only rendered after the map has fully loaded.
<!-- /DESCRIPTION -->

## Import

```ts
import MapLibreGL from 'ember-maplibre-gl/components/maplibre-gl';
```

<!-- EXAMPLE -->
## Example

```gts
<MapLibreGL
  @initOptions={{hash style="https://demotiles.maplibre.org/style.json" center=(array 0 0) zoom=1}}
  @mapLoaded={{this.onMapLoaded}}
  as |map|
>
  <map.source @options={{this.geojsonSource}} as |source|>
    <source.layer @options={{this.circleLayer}} />
  </map.source>
  <map.marker @lngLat={{this.markerPosition}} @defaultPin={{true}} />
  <map.on @event="click" @action={{this.onClick}} />
</MapLibreGL>
```
<!-- /EXAMPLE -->

<!-- SIGNATURE -->
## Signature

```ts
interface MapLibreGLSignature {
    Element: HTMLDivElement;
    Args: {
        /**
         * MapLibre map options (style, center, zoom, etc.). Passed once at construction; later changes are ignored.
         * The `container` property is managed internally and should be omitted.
         *
         * To change the style later, call `map.setStyle()` on the instance. The sources, layers and
         * images declared in the block are added again when the new style has loaded.
         *
         * @see https://maplibre.org/maplibre-gl-js/docs/API/type-aliases/MapOptions/
         */
        initOptions: MapInitOptions;
        /**
         * Called once the map's style and tiles have loaded. Receives the map instance.
         * On a reused map it is called at mount, while tiles may still be loading.
         */
        mapLoaded?: (map: MaplibreMap) => void;
        /**
         * Cache the WebGL map instance on teardown and reuse it on remount.
         * Avoids expensive context creation on repeated route transitions.
         * Only works when `initOptions.style` is a URL string.
         *
         * A reused map takes `center` and `zoom` from `initOptions`. The other options are
         * not applied again.
         */
        reuseMaps?: boolean;
        /**
         * The map library to use in place of MapLibre GL JS, e.g. the `mapbox-gl` module:
         * an object with `Map`, `Marker` and `Popup` classes.
         *
         * A map constructor alone is also accepted (e.g. for testing). Markers and popups
         * then still come from MapLibre GL JS.
         */
        mapLib?: MapLibrary | MapConstructor;
    };
    Blocks: {
        /**
         * Yields an object with pre-bound child components and the map instance.
         * Available after the map has loaded.
         */
        default: [
            {
                /** Invoke a method on the map instance declaratively. */
                call: WithBoundArgs<typeof MapLibreGLCall, 'obj'>;
                /** Add a UI control (navigation, scale, etc.) to the map. */
                control: WithBoundArgs<typeof MapLibreGLControl, 'map' | 'parent'>;
                /** Load and register a custom image for use in symbol layers. */
                image: WithBoundArgs<typeof MapLibreGLImage, 'map' | 'parent'>;
                /** Add a rendering layer directly (without an explicit source component). */
                layer: WithBoundArgs<typeof MapLibreGLLayer, 'map' | 'parent'>;
                /** Place a draggable marker on the map. */
                marker: WithBoundArgs<typeof MapLibreGLMarker, 'map' | 'parent' | 'mapLib'>;
                /** Bind an event listener to the map. */
                on: WithBoundArgs<typeof MapLibreGLOn, 'eventSource'>;
                /** Show a popup overlay on the map. */
                popup: WithBoundArgs<typeof MapLibreGLPopup, 'map' | 'mapLib'>;
                /** Add a data source (GeoJSON, vector tiles, etc.) to the map. */
                source: WithBoundArgs<typeof MapLibreGLSource, 'map' | 'parent'>;
                /** The underlying MapLibre map instance (always defined inside the default block). */
                instance: MaplibreMap | undefined;
                /** The Ember component instance (useful for associateDestroyableChild). */
                component: MapLibreGL;
            }
        ];
        /**
         * Yielded when the map cannot be created (e.g. no WebGL) or its first style fails to load.
         * Receives an `Error` with a `.message` property. Other errors are logged to the console.
         */
        error: [Error];
    };
}
```
<!-- /SIGNATURE -->

<!-- ARGS -->
## Args

| Arg | Type | Required | Description |
|-----|------|----------|-------------|
| `initOptions` | [MapInitOptions](#mapinitoptions) | Yes | MapLibre map options (style, center, zoom, etc.). Passed once at construction; later changes are ignored. The `container` property is managed internally and should be omitted.  To change the style later, call `map.setStyle()` on the instance. The sources, layers and images declared in the block are added again when the new style has loaded. |
| `mapLoaded` | `Function` | No | Called once the map's style and tiles have loaded. Receives the map instance. On a reused map it is called at mount, while tiles may still be loading. |
| `reuseMaps` | `boolean` | No | Cache the WebGL map instance on teardown and reuse it on remount. Avoids expensive context creation on repeated route transitions. Only works when `initOptions.style` is a URL string.  A reused map takes `center` and `zoom` from `initOptions`. The other options are not applied again. |
| `mapLib` | `MapLibrary \| MapConstructor` | No | The map library to use in place of MapLibre GL JS, e.g. the `mapbox-gl` module: an object with `Map`, `Marker` and `Popup` classes.  A map constructor alone is also accepted (e.g. for testing). Markers and popups then still come from MapLibre GL JS. |

### MapInitOptions

MapLibre [MapOptions ↗](https://maplibre.org/maplibre-gl-js/docs/API/type-aliases/MapOptions/) without `container`, which is managed internally.

```ts
type MapInitOptions = Omit<MapOptions, 'container'>
```

<!-- /ARGS -->
<!-- YIELDS -->
## Yields

| Property | Type | Description |
|----------|------|-------------|
| `call` | [MapLibreGLCall](./call) | Invoke a method on the map instance declaratively. |
| `control` | [MapLibreGLControl](./control) | Add a UI control (navigation, scale, etc.) to the map. |
| `image` | [MapLibreGLImage](./image) | Load and register a custom image for use in symbol layers. |
| `layer` | [MapLibreGLLayer](./layer) | Add a rendering layer directly (without an explicit source component). |
| `marker` | [MapLibreGLMarker](./marker) | Place a draggable marker on the map. |
| `on` | [MapLibreGLOn](./on) | Bind an event listener to the map. |
| `popup` | [MapLibreGLPopup](./popup) | Show a popup overlay on the map. |
| `source` | [MapLibreGLSource](./source) | Add a data source (GeoJSON, vector tiles, etc.) to the map. |
| `instance` | `MaplibreMap | undefined` | The underlying MapLibre map instance (always defined inside the default block). |
| `component` | `MapLibreGL` | The Ember component instance (useful for associateDestroyableChild). |

<!-- /YIELDS -->
## Demo

```gts live preview
import MapLibreGL from 'ember-maplibre-gl/components/maplibre-gl';

const options = {
  style: 'https://tiles.openfreemap.org/styles/bright',
  center: [12.5, 41.88],
  zoom: 5,
};

<template>
  <MapLibreGL
    @initOptions={{options}}
    style="height: 300px; width: 100%; border-radius: 8px;"
  />
</template>
```

## Error Handling

The component supports an `error` named block. The yielded value is an `Error` object with a `.message` property:

```hbs
<MapLibreGL @initOptions={{this.options}}>
  <:default as |map|>
    <!-- map content -->
  </:default>
  <:error as |error|>
    <p>Map failed to load: {{error.message}}</p>
  </:error>
</MapLibreGL>
```

The block renders in two cases:

- The map cannot be created, for example when WebGL is not available.
- The first style, from `@initOptions`, fails to load. A style from a later `map.setStyle()` that fails is only logged.

Other errors, such as a sprite or a tile that fails, are logged to the console and do not render the block. A lost WebGL context does not render it either.

Older maplibre-gl versions have errors after which the map never fires `load`. Neither block renders then:

| maplibre-gl | Error |
| --- | --- |
| before 5.7.2 | A vector or raster source whose TileJSON fails |
| before 6.14.0 | The last tile to load fails with a status other than 404 |

## Changing the style

`@initOptions` is read once, so a new `style` there does nothing. Call `setStyle` on the instance:

```gts
<MapLibreGL @initOptions={{this.mapOptions}} as |map|>
  <map.source @options={{this.points}} as |source|>
    <source.layer @options={{this.circles}} />
  </map.source>
  <button type="button" {{on "click" (fn this.useStyle map.instance this.darkStyle)}}>Dark</button>
</MapLibreGL>
```

```ts
useStyle = (map: Map, style: string) => map.setStyle(style);
```

MapLibre drops the sources, layers and images that were added at runtime when the style changes. `<map.source>`, `<source.layer>`, `<map.layer>` and `<map.image>` add theirs again once the new style has loaded, in template order. Markers, popups and controls are not part of the style and stay where they are.

- With a diffed `setStyle()` (the default), this needs maplibre-gl 5.16 or later, the first version that fires `style.load` on a diff.
- If the new style does not have the layer that `@before` names, the layer is added on top and a warning is logged.
- An image `@name` must not be an image id in the style's sprite, and a source or layer id must not be one in the new style. Otherwise the style's own is kept, and removed when the component is destroyed.
- With `@reuseMaps`, a map whose style was changed is destroyed on teardown, not pooled: the pool is keyed by the style the map was built with. A map that is still fetching a diffed `setStyle(url)` is seen only from maplibre-gl 5.22. A restored WebGL context loads the style again and counts as a change too. A `setStyle()` before the map's first `load` is not seen, so such a map is pooled under its first style.

## Testing

`await render()` and `await visit()` wait for the map's `load` event, and for images that `<map.image>` loads. `await settled()` after `map.setStyle()` waits until the new style has loaded and the block has added its sources, layers and images again. The new style's sprite can still be loading. Waiting for a diffed `setStyle(url)` while it is fetched needs maplibre-gl 5.22 or later. Assertions about those need no `waitUntil`.

Sources, layers, markers and popups need no waiting either, but for a different reason: they act on the map while the block renders, so `await render()` already covers them. What is still yours to wait for is anything that happens after that — a popup opened by a marker click, or tile loading.

A wait ends when:

- the map loads, the image is added, or the style from `setStyle()` has loaded (a `setStyle()` that changes nothing ends it at once)
- the map cannot load: its constructor throws (no WebGL), or an `error` arrives before the style has loaded. The `error` block then renders.
- a style from `setStyle()` fails: an `error` arrives before it has loaded. With `diff: false` the old style is already removed, so the map stays blank until the next `setStyle()`.
- a newer image load replaces one still in flight
- the component is destroyed
- 10 seconds pass, which prints a console warning. This covers a request that never answers.

A stub constructor passed to `@mapLib` must fire `load`, or each test waits 10 seconds. The waiters and their timers live in development builds, which includes test builds. A production build has neither.

## Custom Map Library

The `@mapLib` arg replaces MapLibre GL JS. It takes one of two forms:

| Form | Use |
| --- | --- |
| A library object with `Map`, `Marker` and `Popup` classes, such as the `mapbox-gl` module | The map, markers and popups come from that library. A missing `Marker` or `Popup` falls back to MapLibre's. |
| A map constructor | Only the map is replaced: a subclass of `maplibregl.Map`, or a stub in tests. |

```gts
import MapLibreGL from 'ember-maplibre-gl/components/maplibre-gl';
import mapboxgl from 'mapbox-gl';

const options = { style: '...', center: [0, 0], zoom: 2 };

<template>
  <MapLibreGL @initOptions={{options}} @mapLib={{mapboxgl}} />
</template>
```

Mapbox GL JS v1 (1.13) is covered by the tests, with these limits:

- Change the style with `map.setStyle(style, { diff: false })`. A diffed `setStyle()` fires no `style.load` in Mapbox GL JS v1, so the components do not add their sources, layers and images again.
- The component types are MapLibre's, so Mapbox-only options may need a cast.

::: warning
The classes must be API-compatible with MapLibre's. Other libraries and versions are not tested.
:::
