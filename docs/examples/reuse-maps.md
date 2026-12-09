# Reuse Maps

By default, navigating away from a route destroys the map instance and recreates it when the user navigates back. This causes a visible reload — tiles are re-fetched, the style is re-parsed, and there is a flash of empty canvas.

The `@reuseMaps` arg tells the component to **cache the map instance** instead of destroying it. When a component mounts with the same style URL, the cached map is re-attached to the DOM — the style is not loaded again.

## Usage

```gts
import MapLibreGL from 'ember-maplibre-gl/components/maplibre-gl';

const options = {
  style: 'https://tiles.openfreemap.org/styles/bright',
  center: [12.5, 41.88],
  zoom: 5,
};

<template>
  <MapLibreGL
    @initOptions={{options}}
    @reuseMaps={{true}}
    style="height: 400px; width: 100%;"
  />
</template>
```

## When to use it

- **Multi-tab or wizard UIs** where the user switches between a map view and other views
- **Route transitions** where the same map appears on multiple routes (e.g. a sidebar map)
- **Dashboards** with conditional rendering that toggles the map on and off

## How it works

When `@reuseMaps` is `true` and the component is torn down, the map canvas is detached from the DOM but kept in memory. The next `<MapLibreGL>` component that mounts with `@reuseMaps={{true}}` and the same `style` URL in `@initOptions` re-attaches the cached map, with its style and loaded tiles.

What the new component's `@initOptions` do on a reused map:

| Option | On reuse |
| --- | --- |
| `center`, `zoom` | Applied: the map jumps there. Leave them out to keep the viewport the map had. |
| `bearing`, `pitch` | Not applied: the map keeps the ones it had. |
| All others (`interactive`, `hash`, `attributionControl`, …) | Not applied: they are read only when a map is built. |

Components that share a style URL should therefore use compatible `@initOptions`. Sources, layers, markers and other content from the block are removed with the old component and added by the new one.

::: tip
Combine `@reuseMaps` with route-level `model` hooks to avoid unnecessary data refetching alongside the instant map restore.
:::
