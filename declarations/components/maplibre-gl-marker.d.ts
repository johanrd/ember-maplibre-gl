import Component from '@glimmer/component';
import type { Marker, MarkerOptions, LngLatLike, Map as MaplibreMap } from 'maplibre-gl';
import { type Library } from '../-private/library.ts';
import MapLibreGLOn from './maplibre-gl-on';
import MapLibreGLPopup from './maplibre-gl-popup';
import type MapLibreGL from './maplibre-gl';
import type { WithBoundArgs } from '@glint/template';
import type Owner from '@ember/owner';
/** Signature for {@link MapLibreGLMarker}. */
export interface MapLibreGLMarkerSignature {
    Args: {
        /** The MapLibre map instance (pre-bound by parent). */
        map: MaplibreMap;
        /** Geographic position of the marker. Reactively updates when changed. */
        lngLat: LngLatLike;
        /** Marker configuration passed once at construction (draggable, color, anchor, etc.). */
        initOptions?: MarkerOptions;
        /**
         * Show MapLibre's default pin in place of the block content. `color` and `scale` in
         * `@initOptions` apply to it. Read once at construction.
         *
         * The block still renders, for `marker.popup` and `marker.on`, but anything else in it
         * is not shown.
         */
        defaultPin?: boolean;
        /** Parent component for destroyable association (pre-bound by parent). */
        parent?: MapLibreGL;
        /** The map library whose `Marker` and `Popup` to use (pre-bound by parent). */
        mapLib?: Library;
    };
    Blocks: {
        /** Yields a pre-bound `popup` (attached to this marker) and `on` for marker events (e.g. dragend). */
        default: [
            {
                /** Attach a popup to this marker. Pre-bound with map and marker reference. */
                popup: WithBoundArgs<typeof MapLibreGLPopup, 'map' | 'marker' | 'mapLib'>;
                /** Listen to marker events (drag, dragstart, dragend). Pre-bound with eventSource. */
                on: WithBoundArgs<typeof MapLibreGLOn, 'eventSource'>;
            }
        ];
    };
}
/**
 * Places a marker on the map at a given position. The block content becomes the
 * marker's DOM element, so you can render any Ember template inside it.
 * Without visible block content the marker is an empty element: set
 * `@defaultPin` to true for MapLibre's default pin.
 *
 * @access `<MapLibreGL>` as `map.marker`
 * @example
 * ```gts
 * <MapLibreGL @initOptions={{this.mapOptions}} as |map|>
 *   <map.marker
 *     @lngLat={{array -96.79 32.77}}
 *     @defaultPin={{true}}
 *     @initOptions={{hash draggable=true}}
 *     as |marker|
 *   >
 *     <marker.popup>
 *       <p>Hello from Dallas!</p>
 *     </marker.popup>
 *     <marker.on @event="dragend" @action={{this.onDragEnd}} />
 *   </map.marker>
 * </MapLibreGL>
 * ```
 */
export default class MapLibreGLMarker extends Component<MapLibreGLMarkerSignature> {
    /** @internal */
    marker: Marker | undefined;
    /** @internal */
    domContent: HTMLDivElement;
    /** @internal */
    constructor(owner: Owner, args: MapLibreGLMarkerSignature['Args']);
    /** @internal */
    get markerOptions(): MarkerOptions;
    private _prevLngLat?;
    /** @internal */
    updateMarker: (lngLat: LngLatLike) => void;
}
//# sourceMappingURL=maplibre-gl-marker.d.ts.map