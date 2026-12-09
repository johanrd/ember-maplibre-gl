import Component from '@glimmer/component';
import { guidFor } from '@ember/object/internals';
import { assert } from '@ember/debug';

import MapLibreGLLayer from './maplibre-gl-layer.gts';
import type MapLibreGL from './maplibre-gl.gts';

import { hash } from '@ember/helper';
import type { WithBoundArgs } from '@glint/template';
import {
  associateDestroyableChild,
  registerDestructor,
} from '@ember/destroyable';
import type {
  Map,
  GeoJSONSourceSpecification,
  ImageSourceSpecification,
  VectorSourceSpecification,
} from 'maplibre-gl';
import type Owner from '@ember/owner';
import {
  consumeStyleRevision,
  isStyleLoaded,
} from '../-private/style-revision.ts';

/**
 * Source specification passed to `map.addSource()` — defines the data backing a layer.
 *
 * Resolves to [SourceSpecification ↗](https://maplibre.org/maplibre-style-spec/sources/) from MapLibre, a union of GeoJSON, vector, raster,
 * raster-dem, image, and video source types.
 */
export type SourceOptions = Parameters<Map['addSource']>['1'];

/**
 * A GeoJSON source whose `data` may be missing while it is not there yet (e.g. during a fetch).
 * The source is added empty and gets the data when it arrives. While `data` is missing later
 * on, the source keeps its features: pass an empty FeatureCollection to clear it.
 */
export type PendingGeoJSONSourceOptions = Omit<
  GeoJSONSourceSpecification,
  'data'
> &
  Partial<Pick<GeoJSONSourceSpecification, 'data'>>;

const hasData = (
  options: SourceOptions | PendingGeoJSONSourceOptions,
): options is SourceOptions =>
  options.type !== 'geojson' || options.data != null;

// Source components rendered per map and id: more than one while one replaces another.
const rendered = new WeakMap<Map, Record<string, number>>();

/** Signature for {@link MapLibreGLSource}. */
export interface MapLibreGLSourceSignature {
  Args: {
    /** The MapLibre map instance (pre-bound by parent). */
    map: Map;
    /** Custom source ID. Auto-generated if omitted. */
    sourceId?: string;
    /**
     * Source specification matching MapLibre's `addSource` API (type, data, tiles, url, etc.).
     * A GeoJSON source may leave out `data` until it is there.
     */
    options: SourceOptions | PendingGeoJSONSourceOptions;
    /** Parent component for destroyable association (pre-bound by parent). */
    parent?: MapLibreGL;
  };
  Blocks: {
    /** Yields the source ID and a pre-bound `layer` component scoped to this source. */
    default: [
      {
        /** The ID of this source on the map. */
        id: string;
        /** Add a layer that renders data from this source. Pre-bound with map, sourceId, and parent. */
        layer: WithBoundArgs<
          typeof MapLibreGLLayer,
          'map' | 'sourceId' | 'parent'
        >;
      },
    ];
  };
}

/**
 * Adds a data source to the map. Sources provide the data that layers render.
 * Supports GeoJSON, vector tiles, raster, image, and video source types.
 *
 * A change to `data`, `coordinates`, `url` or `tiles` in `@options` updates the source.
 * Other keys, such as `type` or `cluster`, are read only when the source is added.
 *
 * @access `<MapLibreGL>` as `map.source`
 * @example
 * ```gts
 * <MapLibreGL @initOptions={{this.mapOptions}} as |map|>
 *   <map.source @options={{this.geojsonSource}} as |source|>
 *     <source.layer @options={{this.circleLayer}} />
 *   </map.source>
 * </MapLibreGL>
 * ```
 */
export default class MapLibreGLSource extends Component<MapLibreGLSourceSignature> {
  /** @internal */
  sourceId: string;

  /** @internal */
  constructor(owner: Owner, args: MapLibreGLSource['args']) {
    super(owner, args);

    assert(
      '`map` argument is required for `MapLibreGLSource` component',
      args.map,
    );

    this.sourceId = args.sourceId || guidFor(this);

    if (args.parent) associateDestroyableChild(args.parent, this);

    const counts = rendered.get(args.map) ?? {};
    rendered.set(args.map, counts);
    counts[this.sourceId] = (counts[this.sourceId] ?? 0) + 1;

    registerDestructor(this, () => {
      const { map } = this.args;
      counts[this.sourceId]!--;
      const remove = () => {
        // Another component with this id has taken the source over.
        if (counts[this.sourceId]! > 0) return true;
        try {
          // Mapbox GL v1 has no getLayersOrder().
          const layerIds =
            map.getLayersOrder?.() ??
            map.getStyle().layers.map((layer) => layer.id);
          const used = layerIds.some(
            (id) => map.getLayer(id)?.source === this.sourceId,
          );
          if (map.getSource(this.sourceId) && !used) {
            map.removeSource(this.sourceId);
          }
          return !used;
        } catch {
          // Map may be in a broken state (e.g. WebGL context lost)
          return true;
        }
      };
      // MapLibre refuses to remove a source that a layer uses. A sibling map.layer
      // is destroyed after this source: try again when it is gone.
      if (!remove()) queueMicrotask(remove);
    });
  }

  private prevData?: GeoJSONSourceSpecification['data'];
  private prevCoordinates?: ImageSourceSpecification['coordinates'];
  private prevUrl?: string;
  private prevTiles?: VectorSourceSpecification['tiles'];

  /** @internal */
  upsertSource = (options: MapLibreGLSource['args']['options']) => {
    // Null on a lost WebGL context, unloaded while setStyle() loads: both throw below.
    // The revision bump on 'style.load' runs this again.
    consumeStyleRevision(this.args.map);
    if (!isStyleLoaded(this.args.map)) return;

    const source = this.args.map.getSource(this.sourceId);

    if (!source) {
      this.args.map.addSource(
        this.sourceId,
        hasData(options)
          ? // A copy: MapLibre writes a new url to the object an image source was given.
            options.type === 'image'
            ? { ...options }
            : options
          : {
              ...options,
              // What the source had before a new style dropped it, or nothing yet.
              data: this.prevData ?? {
                type: 'FeatureCollection',
                features: [],
              },
            },
      );
      // Seed prev-refs so the first revalidation after creation is a no-op
      // when the consumer's @options reference is stable.
      if (hasData(options) && 'data' in options) this.prevData = options.data;
      if ('coordinates' in options) this.prevCoordinates = options.coordinates;
      if ('url' in options) this.prevUrl = options.url;
      if ('tiles' in options) this.prevTiles = options.tiles;
      return;
    }

    if (
      'setData' in source &&
      typeof source.setData === 'function' &&
      'data' in options &&
      options.data &&
      options.data !== this.prevData
    ) {
      if (
        typeof options.data === 'object' &&
        'type' in options.data &&
        options.data.type !== 'Feature' &&
        options.data.type !== 'FeatureCollection'
      ) {
        // eslint-disable-next-line @typescript-eslint/no-unsafe-call -- duck-typed: verified via 'in' + typeof
        source.setData({
          type: 'Feature',
          properties: {},
          geometry: options.data,
        });
      } else {
        // eslint-disable-next-line @typescript-eslint/no-unsafe-call -- duck-typed: verified via 'in' + typeof
        source.setData(options.data);
      }
      this.prevData = options.data;
    }
    if (
      'updateImage' in source &&
      typeof source.updateImage === 'function' &&
      options.type === 'image' &&
      options.url &&
      options.url !== this.prevUrl
    ) {
      // eslint-disable-next-line @typescript-eslint/no-unsafe-call
      source.updateImage({ url: options.url });
      this.prevUrl = options.url;
    }
    if (
      'setCoordinates' in source &&
      typeof source.setCoordinates === 'function' &&
      'coordinates' in options &&
      options.coordinates &&
      options.coordinates !== this.prevCoordinates
    ) {
      // eslint-disable-next-line @typescript-eslint/no-unsafe-call
      source.setCoordinates(options.coordinates);
      this.prevCoordinates = options.coordinates;
    }
    if (
      'setUrl' in source &&
      typeof source.setUrl === 'function' &&
      'url' in options &&
      options.url &&
      options.url !== this.prevUrl
    ) {
      // eslint-disable-next-line @typescript-eslint/no-unsafe-call
      source.setUrl(options.url);
      this.prevUrl = options.url;
    }
    if (
      'setTiles' in source &&
      typeof source.setTiles === 'function' &&
      'tiles' in options &&
      options.tiles &&
      options.tiles !== this.prevTiles
    ) {
      // eslint-disable-next-line @typescript-eslint/no-unsafe-call
      source.setTiles(options.tiles);
      this.prevTiles = options.tiles;
    }
  };

  <template>
    {{this.upsertSource @options}}

    {{yield
      (hash
        id=this.sourceId
        layer=(component
          MapLibreGLLayer map=@map sourceId=this.sourceId parent=this
        )
      )
    }}
  </template>
}
