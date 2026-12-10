import Component from '@glimmer/component';
import { guidFor } from '@ember/object/internals';
import { assert } from '@ember/debug';
import type {
  Map as MaplibreMap,
  FilterSpecification,
  LayerSpecification,
} from 'maplibre-gl';
import { hash } from '@ember/helper';
import {
  associateDestroyableChild,
  registerDestructor,
} from '@ember/destroyable';
import type MapLibreGLSource from './maplibre-gl-source.gts';
import type MapLibreGL from './maplibre-gl.gts';
import type Owner from '@ember/owner';
import {
  bumpStyleRevision,
  consumeStyleRevision,
  isStyleLoaded,
} from '../-private/style-revision.ts';

// The component that added each layer, per map and id.
const owners = new WeakMap<MaplibreMap, Record<string, MapLibreGLLayer>>();

/**
 * Layer options with optional `id` and `source` (auto-filled by the component).
 *
 * Accepts any MapLibre [LayerSpecification ↗](https://maplibre.org/maplibre-style-spec/layers/)
 * (fill, line, circle, symbol, etc.) but makes `id` optional since the component generates one.
 */
export type LayerOptions = Omit<LayerSpecification, 'id'> & {
  id?: LayerSpecification['id'];
  source?: string;
};

/** Signature for {@link MapLibreGLLayer}. */
export interface MapLibreGLLayerSignature {
  Args: {
    /** The MapLibre map instance (pre-bound by parent). */
    map: MaplibreMap;
    /** Source ID to render data from (pre-bound when used via `source.layer`). */
    sourceId: string;
    /**
     * Layer specification (type, paint, layout, filter, etc.). The `id` and `source` are optional and auto-filled.
     *
     * The object is the full state: a `paint` or `layout` key, `filter`, `minzoom` or `maxzoom`
     * that is left out on a later render goes back to its default (`maxzoom` to 24).
     * A layer the style already had keeps its own zoom bounds for those `@options` leaves out.
     * `type`, `source` and `source-layer` are read only when the layer is added.
     *
     * A component whose `id` is already another component's layer waits until that one is
     * destroyed, then adds its own. Destroying the component leaves a layer the style already had.
     */
    options: LayerOptions;
    /** Layer ID or position to insert this layer before in the stack. */
    before?: Parameters<MaplibreMap['addLayer']>[1];
    /** Parent component for destroyable association (pre-bound by parent). */
    parent?: MapLibreGLSource | MapLibreGL;
  };
  Blocks: {
    /** Yields the layer's ID, useful for event binding or querying features. */
    default: [
      {
        /** The ID of this layer on the map. */
        id: string;
      },
    ];
  };
}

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
export default class MapLibreGLLayer extends Component<MapLibreGLLayerSignature> {
  /** @internal */
  layerId: string;

  /** @internal */
  constructor(owner: Owner, args: MapLibreGLLayerSignature['Args']) {
    super(owner, args);

    assert(
      '`map` argument is required for `MapLibreGLLayer` component',
      args.map,
    );
    assert(
      '`options` argument is required for `MapLibreGLLayer` component',
      args.options,
    );

    this.layerId = args.options?.id ?? guidFor(this);

    const added = owners.get(args.map) ?? {};
    owners.set(args.map, added);
    this.addedBy = added;

    if (args.parent) associateDestroyableChild(args.parent, this);
    registerDestructor(this, () => {
      if (added[this.layerId] !== this) return;
      delete added[this.layerId];
      try {
        if (this.args.map.getLayer(this.layerId))
          this.args.map.removeLayer(this.layerId);
      } catch {
        // Map may be in a broken state (e.g. WebGL context lost)
      }
      // A component with the same id may be waiting to add its own layer.
      bumpStyleRevision(this.args.map);
    });
  }

  private addedBy: Record<string, MapLibreGLLayer>;
  private prevBefore?: MapLibreGLLayerSignature['Args']['before'];
  private prevLayout?: LayerOptions['layout'];
  private prevPaint?: LayerOptions['paint'];
  private prevFilter?: FilterSpecification;
  private prevMinzoom?: number;
  private prevMaxzoom?: number;
  private zoomDefaults: [number, number] = [0, 24];

  // A style from setStyle() may lack the layer that @before names.
  private existingBefore() {
    const { before, map } = this.args;
    if (!before || map.getLayer(before)) return before;
    console.warn(
      `ember-maplibre-gl: layer "${this.layerId}" is added on top, because @before layer "${before}" is not in the style.`,
    );
    return undefined;
  }

  /** @internal */
  upsertLayer = (options?: MapLibreGLLayerSignature['Args']['options']) => {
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
        source: this.args.sourceId || options.source,
      };

      // @ts-expect-error — LayerSpecification is a discriminated union on `type`;
      // TypeScript can't narrow a spread of the full union to a single variant.
      this.args.map.addLayer(layerOptions, this.existingBefore());
      this.prevBefore = this.args.before;
      this.prevLayout = options.layout;
      this.prevPaint = options.paint;
      this.prevFilter =
        'filter' in options
          ? (options.filter as FilterSpecification | undefined)
          : undefined;
      this.zoomDefaults = [0, 24];
      this.prevMinzoom = options.minzoom ?? 0;
      this.prevMaxzoom = options.maxzoom ?? 24;
      return;
    }

    // MapLibre resets a property given undefined, so a dropped key goes back to its default.
    if (options.layout !== this.prevLayout) {
      const prev = this.prevLayout;
      const next = options.layout;
      for (const k in { ...prev, ...next }) {
        const key = k as keyof NonNullable<typeof next>;
        if (next?.[key] !== prev?.[key]) {
          this.args.map.setLayoutProperty(this.layerId, key, next?.[key]);
        }
      }
      this.prevLayout = next;
    }

    if (options.paint !== this.prevPaint) {
      const prev = this.prevPaint;
      const next = options.paint;
      for (const k in { ...prev, ...next }) {
        const key = k as keyof NonNullable<typeof next>;
        if (next?.[key] !== prev?.[key]) {
          this.args.map.setPaintProperty(this.layerId, key, next?.[key]);
        }
      }
      this.prevPaint = next;
    }

    if (this.prevMinzoom === undefined) {
      // A layer the style already had keeps its own bounds for those @options leaves out.
      const layer = this.args.map.getLayer(this.layerId)!;
      this.zoomDefaults = [layer.minzoom ?? 0, layer.maxzoom ?? 24];
      [this.prevMinzoom, this.prevMaxzoom] = this.zoomDefaults;
    }
    const minzoom = options.minzoom ?? this.zoomDefaults[0];
    const maxzoom = options.maxzoom ?? this.zoomDefaults[1];
    if (minzoom !== this.prevMinzoom || maxzoom !== this.prevMaxzoom) {
      this.args.map.setLayerZoomRange(this.layerId, minzoom, maxzoom);
      this.prevMinzoom = minzoom;
      this.prevMaxzoom = maxzoom;
    }

    const filter =
      'filter' in options
        ? (options.filter as FilterSpecification | undefined)
        : undefined;
    if (filter !== this.prevFilter) {
      this.args.map.setFilter(this.layerId, filter);
      this.prevFilter = filter;
    }

    if (this.args.before !== this.prevBefore) {
      this.prevBefore = this.args.before;
      this.args.map.moveLayer(this.layerId, this.existingBefore());
    }
  };

  <template>
    {{this.upsertLayer @options}}
    {{yield (hash id=this.layerId)}}
  </template>
}
