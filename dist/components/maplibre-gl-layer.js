import Component from '@glimmer/component';
import { guidFor } from '@ember/object/internals';
import { assert } from '@ember/debug';
import { hash } from '@ember/helper';
import { associateDestroyableChild, registerDestructor } from '@ember/destroyable';
import { bumpStyleRevision, consumeStyleRevision, isStyleLoaded } from '../-private/style-revision.js';
import { precompileTemplate } from '@ember/template-compilation';
import { setComponentTemplate } from '@ember/component';

const owners = new WeakMap();
/**
 * Layer options with optional `id` and `source` (auto-filled by the component).
 *
 * Accepts any MapLibre [LayerSpecification ↗](https://maplibre.org/maplibre-style-spec/layers/)
 * (fill, line, circle, symbol, etc.) but makes `id` optional since the component generates one.
 */

/** Signature for {@link MapLibreGLLayer}. */

/**
 * Adds a rendering layer to the map. Layers define how source data is styled and displayed.
 *
 * Usually used via `source.layer` (pre-bound to the source), but can also be used
 * directly via `map.layer` with an explicit source reference. Reactively updates
 * paint, layout, filter, zoom range, and position when args change.
 *
 * @access `<map.source>` as `source.layer`, or `<MapLibreGL>` as `map.layer`
 * @example
 * ```gts
 * <MapLibreGL @initOptions={{this.mapOptions}} as |map|>
 *   <map.source @options={{this.geojsonSource}} as |source|>
 *     <source.layer @options={{hash type="circle" paint=(hash circle-radius=6 circle-color="#007cbf")}} />
 *   </map.source>
 * </MapLibreGL>
 * ```
 */
class MapLibreGLLayer extends Component {
  /** @internal */layerId;
  /** @internal */
  constructor(owner, args) {
    super(owner, args);
    assert('`map` argument is required for `MapLibreGLLayer` component', args.map);
    assert('`options` argument is required for `MapLibreGLLayer` component', args.options);
    this.layerId = args.options?.id ?? guidFor(this);
    const added = owners.get(args.map) ?? {};
    owners.set(args.map, added);
    this.addedBy = added;
    if (args.parent) associateDestroyableChild(args.parent, this);
    registerDestructor(this, () => {
      if (added[this.layerId] !== this) return;
      delete added[this.layerId];
      try {
        if (this.args.map.getLayer(this.layerId)) this.args.map.removeLayer(this.layerId);
      } catch {
        // Map may be in a broken state (e.g. WebGL context lost)
      }
      // A component with the same id may be waiting to add its own layer.
      bumpStyleRevision(this.args.map);
    });
  }
  addedBy;
  prevBefore;
  prevLayout;
  prevPaint;
  prevFilter;
  prevMinzoom;
  prevMaxzoom;
  // A style from setStyle() may lack the layer that @before names.
  existingBefore() {
    const {
      before,
      map
    } = this.args;
    if (!before || map.getLayer(before)) return before;
    console.warn(`ember-maplibre-gl: layer "${this.layerId}" is added on top, because @before layer "${before}" is not in the style.`);
    return undefined;
  }
  /** @internal */
  upsertLayer = options => {
    if (typeof options !== 'object') return;
    // Null on a lost WebGL context, unloaded while setStyle() loads: both throw below.
    // The revision bump on 'style.load' runs this again.
    consumeStyleRevision(this.args.map);
    if (!isStyleLoaded(this.args.map)) return;
    // Another component's layer, until that component is destroyed.
    const owner = this.addedBy[this.layerId];
    if (owner && owner !== this) return;
    if (!this.args.map.getLayer(this.layerId)) {
      this.addedBy[this.layerId] = this;
      const layerOptions = {
        ...options,
        id: this.layerId,
        type: options.type ?? 'line',
        source: this.args.sourceId || options.source
      };
      // @ts-expect-error — LayerSpecification is a discriminated union on `type`;
      // TypeScript can't narrow a spread of the full union to a single variant.
      this.args.map.addLayer(layerOptions, this.existingBefore());
      this.prevBefore = this.args.before;
      this.prevLayout = options.layout;
      this.prevPaint = options.paint;
      this.prevFilter = 'filter' in options ? options.filter : undefined;
      this.prevMinzoom = 'minzoom' in options && options.minzoom != null ? options.minzoom : 0;
      this.prevMaxzoom = 'maxzoom' in options && options.maxzoom != null ? options.maxzoom : 24;
      return;
    }
    // MapLibre resets a property given undefined, so a dropped key goes back to its default.
    if (options.layout !== this.prevLayout) {
      const prev = this.prevLayout;
      const next = options.layout;
      for (const k in {
        ...prev,
        ...next
      }) {
        const key = k;
        if (next?.[key] !== prev?.[key]) {
          this.args.map.setLayoutProperty(this.layerId, key, next?.[key]);
        }
      }
      this.prevLayout = next;
    }
    if (options.paint !== this.prevPaint) {
      const prev = this.prevPaint;
      const next = options.paint;
      for (const k in {
        ...prev,
        ...next
      }) {
        const key = k;
        if (next?.[key] !== prev?.[key]) {
          this.args.map.setPaintProperty(this.layerId, key, next?.[key]);
        }
      }
      this.prevPaint = next;
    }
    const minzoom = 'minzoom' in options && options.minzoom != null ? options.minzoom : 0;
    const maxzoom = 'maxzoom' in options && options.maxzoom != null ? options.maxzoom : 24;
    // A layer the style already had keeps its own zoom range until @options sets one.
    const adopted = this.prevMinzoom === undefined;
    const given = 'minzoom' in options || 'maxzoom' in options;
    if ((!adopted || given) && (minzoom !== this.prevMinzoom || maxzoom !== this.prevMaxzoom)) {
      this.args.map.setLayerZoomRange(this.layerId, minzoom, maxzoom);
      this.prevMinzoom = minzoom;
      this.prevMaxzoom = maxzoom;
    }
    const filter = 'filter' in options ? options.filter : undefined;
    if (filter !== this.prevFilter) {
      this.args.map.setFilter(this.layerId, filter);
      this.prevFilter = filter;
    }
    if (this.args.before !== this.prevBefore) {
      this.prevBefore = this.args.before;
      this.args.map.moveLayer(this.layerId, this.existingBefore());
    }
  };
  static {
    setComponentTemplate(precompileTemplate("{{this.upsertLayer @options}}\n{{yield (hash id=this.layerId)}}", {
      strictMode: true,
      scope: () => ({
        hash
      })
    }), this);
  }
}

export { MapLibreGLLayer as default };
//# sourceMappingURL=maplibre-gl-layer.js.map
