import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import MapLibreGLCall from './maplibre-gl-call.js';
import MapLibreGLOn from './maplibre-gl-on.js';
import MapLibreGLPopup from './maplibre-gl-popup.js';
import MapLibreGLControl from './maplibre-gl-control.js';
import MapLibreGLImage from './maplibre-gl-image.js';
import MapLibreGLSource from './maplibre-gl-source.js';
import MapLibreGLLayer from './maplibre-gl-layer.js';
import MapLibreGLMarker from './maplibre-gl-marker.js';
import { hash } from '@ember/helper';
import { modifier } from 'ember-modifier';
import { resolveLibrary } from '../-private/library.js';
import { registerDestructor, isDestroying, isDestroyed } from '@ember/destroyable';
import { buildWaiter } from '@ember/test-waiters';
import { beginWait } from '../-private/wait.js';
import { waitForStyleChanges, isStyleLoaded, markStyleFailed, bumpStyleRevision } from '../-private/style-revision.js';
import { precompileTemplate } from '@ember/template-compilation';
import { setComponentTemplate } from '@ember/component';
import { g, i } from 'decorator-transforms/runtime-esm';

const loadWaiter = buildWaiter('ember-maplibre-gl:map-load');
// Map instance reuse, following react-map-gl's reuseMaps pattern.
// See reuse: https://github.com/visgl/react-map-gl/blob/c41e00c/modules/react-maplibre/src/maplibre/maplibre.ts#L217-L269
// See recycle: https://github.com/visgl/react-map-gl/blob/c41e00c/modules/react-maplibre/src/maplibre/maplibre.ts#L342-L349

const savedMaps = new Map();
/**
 * MapLibre [MapOptions ↗](https://maplibre.org/maplibre-gl-js/docs/API/type-aliases/MapOptions/) without `container`, which is managed internally.
 */
/** Signature for {@link MapLibreGL}. */

/**
 * The root map component. Renders a MapLibre GL JS map and yields pre-bound child
 * components for adding sources, layers, markers, popups, controls, and event listeners.
 *
 * The block is only rendered after the map has fully loaded.
 *
 * @example
 * ```gts
 * <MapLibreGL
 *   @initOptions={{hash style="https://demotiles.maplibre.org/style.json" center=(array 0 0) zoom=1}}
 *   @mapLoaded={{this.onMapLoaded}}
 *   as |map|
 * >
 *   <map.source @options={{this.geojsonSource}} as |source|>
 *     <source.layer @options={{this.circleLayer}} />
 *   </map.source>
 *   <map.marker @lngLat={{this.markerPosition}} @defaultPin={{true}} />
 *   <map.on @event="click" @action={{this.onClick}} />
 * </MapLibreGL>
 * ```
 */
class MapLibreGL extends Component {
  /** @internal */library = resolveLibrary(this.args.mapLib);
  /** @internal */
  static {
    g(this.prototype, "mapLoaded", [tracked], function () {
      return false;
    });
  }
  #mapLoaded = (i(this, "mapLoaded"), void 0);
  /** @internal */map;
  /** @internal */
  static {
    g(this.prototype, "error", [tracked]);
  }
  #error = (i(this, "error"), void 0);
  /** @internal */registerElement = modifier((element, [options]) => {
    if (this.map) return;
    const endWait = beginWait(loadWaiter, 'the map load');
    // From the first load on: a first style that fails is the load waiter's.
    let stopWaitingForStyles = () => {};
    let poolable = true;
    const onLoad = () => {
      if (this.map) stopWaitingForStyles = waitForStyleChanges(this.map);
      this.mapLoaded = true;
      try {
        this.args.mapLoaded?.(this.map);
      } catch (error) {
        // The callback may have left the map half set up: don't pool it.
        poolable = false;
        throw error;
      } finally {
        endWait();
      }
    };
    const onError = event => {
      console.error('MapLibre GL error:', event.error?.message ?? event.error);
      // A style that fails to fetch or validate never loads, and getStyle()
      // stays undefined until it has. Later errors (a tile, a sprite) don't
      // prevent 'load'. getStyle() throws on a dead map, which counts as
      // "no style" rather than stalling the wait.
      let styleLoaded = false;
      try {
        // getStyle() serialises the style: not needed once the map has loaded.
        styleLoaded = this.mapLoaded || Boolean(this.map?.getStyle());
      } catch {
        // Map is in a broken state (e.g. WebGL context lost)
      }
      if (!styleLoaded) {
        // Only this one keeps the map from loading, so only it shows the error block.
        this.error = event.error instanceof Error ? event.error : new Error(event.error?.message ?? 'MapLibre GL error');
        endWait();
      }
      // After load, an error before the new style has loaded is that style failing.
      if (this.mapLoaded && this.map && !isStyleLoaded(this.map)) {
        markStyleFailed(this.map);
      }
    };
    // Every style after the first drops what the block added, so it upserts again.
    let styleChanged = false;
    const onStyleLoad = () => {
      if (!this.mapLoaded) return;
      styleChanged = true;
      // A diffed setStyle() fires this inside a render that may have read the revision.
      queueMicrotask(() => {
        if (isDestroying(this) || isDestroyed(this) || !this.map) return;
        bumpStyleRevision(this.map);
      });
    };
    const onContextLost = event => {
      console.warn('WebGL context lost', event);
      event.originalEvent.preventDefault();
    };
    const onContextRestored = () => {
      console.log('WebGL context restored');
      this.map?.resize();
      this.map?.redraw();
    };
    // Reuse is only enabled when style is a URL string — object styles can't be
    // reliably compared, so we skip pooling for them.
    // Construction-only options (attributionControl, hash, interactive, etc.) are not
    // reapplied on reuse — same limitation as react-map-gl. Callers sharing a style
    // URL should use compatible initOptions.
    const styleUrl = typeof options.style === 'string' ? options.style : undefined;
    const pooled = this.args.reuseMaps && styleUrl ? savedMaps.get(styleUrl) : undefined;
    // A pooled map from another library is not reused; this component's teardown replaces it.
    const reused = pooled?.Map === this.library.Map ? pooled : undefined;
    // Type for MapLibre private internals we depend on for reuse.

    // Guard: reuse relies on MapLibre private internals (_container).
    // If a future MapLibre version removes them, fall through to fresh creation.
    const canReuse = reused && '_container' in reused.map;
    let loadReused = false;
    if (reused && canReuse && styleUrl) {
      savedMaps.delete(styleUrl);
      this.map = reused.map;
      const mapInternals = this.map;
      const oldContainer = reused.container;
      // Step 1: move the library's own elements (canvas, controls) into the new
      // container, and add its `<prefix>map` class there; leave stale Ember content.
      const prefix = oldContainer.querySelector(':scope > .mapboxgl-canvas-container') ? 'mapboxgl-' : 'maplibregl-';
      element.classList.add(`${prefix}map`);
      for (const child of [...oldContainer.childNodes]) {
        const isMapInternal = child instanceof Element && [...child.classList].some(c => c.startsWith(prefix));
        if (isMapInternal) element.appendChild(child);
      }
      // Step 2: replace the internal container reference
      mapInternals._container = element;
      // Step 3: reconnect ResizeObserver to new container
      if (mapInternals._resizeObserver) {
        mapInternals._resizeObserver.disconnect();
        mapInternals._resizeObserver.observe(element);
      }
      // Step 4: apply new options.
      // Note: react-map-gl calls setProps({styleDiffing: false}) here, which may change
      // the style via setStyle(). We don't need that because savedMaps is keyed by style
      // URL — we only reuse maps with a matching style.
      this.map.resize();
      // One call, so that the zoom applies before the center is constrained. A key
      // that is present but undefined becomes NaN in Mapbox GL v1.
      if (options.center !== undefined || options.zoom !== undefined) {
        this.map.jumpTo({
          ...(options.center !== undefined && {
            center: options.center
          }),
          ...(options.zoom !== undefined && {
            zoom: options.zoom
          })
        });
      }
      loadReused = true;
    } else {
      if (reused) {
        // Internals missing — can't reuse, destroy the cached map.
        // This means a MapLibre upgrade removed the private APIs we depend on.
        console.warn('MapLibre reuse failed: expected _container/_update internals missing');
        if (styleUrl) savedMaps.delete(styleUrl);
        reused.map.remove();
      }
      try {
        this.map = new this.library.Map({
          ...options,
          container: element
        });
        this.map.on('load', onLoad);
      } catch (error) {
        console.error('Failed to initialize map (likely WebGL issue):', error);
        this.error = error instanceof Error ? error : new Error(String(error));
        endWait();
        return;
      }
    }
    this.map.on('error', onError);
    this.map.on('style.load', onStyleLoad);
    this.map.on('webglcontextlost', onContextLost);
    this.map.on('webglcontextrestored', onContextRestored);
    registerDestructor(this, () => {
      endWait();
      this.map?.off('load', onLoad);
      this.map?.off('error', onError);
      this.map?.off('style.load', onStyleLoad);
      stopWaitingForStyles();
      this.map?.off('webglcontextlost', onContextLost);
      this.map?.off('webglcontextrestored', onContextRestored);
      // The pool is keyed by the first style: skip a map that shows, or fetches, another.
      if (this.args.reuseMaps && this.map && styleUrl && poolable && !styleChanged && !this.map._diffStyleRequest) {
        // Don't pool broken maps. getStyle() returns null when the style hasn't loaded,
        // and throws when the map is dead (e.g. WebGL context lost). Either way, the map
        // is unusable — destroy it instead of caching. react-map-gl doesn't do this check;
        // it's our defensive addition since WebGL context loss can happen between teardown steps.
        try {
          if (!this.map.getStyle()) throw new Error();
        } catch {
          try {
            this.map.remove();
          } catch {
            /* already dead */}
          return;
        }
        // Recycle: see https://github.com/visgl/react-map-gl/blob/c41e00c/modules/react-maplibre/src/maplibre/maplibre.ts#L342-L349
        const existing = savedMaps.get(styleUrl);
        if (existing) {
          try {
            existing.map.remove();
          } catch {
            /* ignore */}
        }
        // Pool hygiene: halt in-flight camera animations and stop observing
        // the about-to-be-detached container. Without this, an unfinished
        // fitBounds(…, {duration}) keeps rendering frames after pooling, and
        // a parent CSS layout transition keeps the ResizeObserver firing on
        // the orphan container (each tick reallocates the canvas backing store).
        // Step 3 of the reuse path reconnects the observer on remount.
        try {
          this.map.stop();
        } catch {
          /* ignore */}
        this.map._resizeObserver?.disconnect();
        savedMaps.set(styleUrl, {
          map: this.map,
          Map: this.library.Map,
          container: this.map.getContainer()
        });
      } else {
        this.map?.remove();
      }
    });
    // Step 5: a pooled map has loaded already and fires no 'load' again: call
    // onLoad here, after the listeners and the destructor are in place.
    if (loadReused) {
      onLoad();
      this.map.triggerRepaint();
    }
  });
  static {
    setComponentTemplate(precompileTemplate("<div {{this.registerElement @initOptions}} ...attributes>\n  {{#if this.mapLoaded}}\n    {{yield (hash call=(component MapLibreGLCall obj=this.map) control=(component MapLibreGLControl map=this.map parent=this) image=(component MapLibreGLImage map=this.map parent=this) layer=(component MapLibreGLLayer map=this.map parent=this) marker=(component MapLibreGLMarker map=this.map parent=this mapLib=this.library) on=(component MapLibreGLOn eventSource=this.map) popup=(component MapLibreGLPopup map=this.map mapLib=this.library) source=(component MapLibreGLSource map=this.map parent=this) instance=this.map component=this)}}\n  {{else if this.error}}\n    {{#if (has-block \"error\")}}\n      {{yield this.error to=\"error\"}}\n    {{/if}}\n  {{/if}}\n</div>", {
      strictMode: true,
      scope: () => ({
        hash,
        MapLibreGLCall,
        MapLibreGLControl,
        MapLibreGLImage,
        MapLibreGLLayer,
        MapLibreGLMarker,
        MapLibreGLOn,
        MapLibreGLPopup,
        MapLibreGLSource
      })
    }), this);
  }
}

export { MapLibreGL as default };
//# sourceMappingURL=maplibre-gl.js.map
