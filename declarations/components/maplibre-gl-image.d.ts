import Component from '@glimmer/component';
import type MapLibreGL from './maplibre-gl';
import type { Map as MaplibreMap } from 'maplibre-gl';
import type Owner from '@ember/owner';
/**
 * Options passed to MapLibre's [map.addImage ↗](https://maplibre.org/maplibre-gl-js/docs/API/classes/Map/#addimage).
 *
 * Supports `pixelRatio` (for HiDPI images) and `sdf` (to enable runtime recoloring).
 *
 */
export type ImageOptions = Parameters<MaplibreMap['addImage']>['2'];
/** Signature for {@link MapLibreGLImage}. */
export interface MapLibreGLImageSignature {
    Args: {
        /** The MapLibre map instance (pre-bound by parent). */
        map: MaplibreMap;
        /** URL of the image to load. Supports PNG, JPEG, and SVG formats. */
        url?: Parameters<MaplibreMap['loadImage']>['0'];
        /** Name to register the image under. Use this name in symbol layer `icon-image`. Must not be a name in the style's sprite or of another `<map.image>`, also not in a style that `setStyle()` loads later: such an image can be taken as this component's and removed with it. */
        name: Parameters<MaplibreMap['addImage']>['0'];
        /** Image options (pixelRatio, sdf) passed to `map.addImage`. */
        options?: ImageOptions;
        /** Explicit width for SVG images (ignored for raster formats). */
        width?: HTMLImageElement['width'];
        /** Explicit height for SVG images (ignored for raster formats). */
        height?: HTMLImageElement['height'];
        /** Called when the image has been loaded and added to the map. */
        onLoad?: () => void;
        /**
         * Called if the image fails to load, or with an `ImageNameTakenError` if `@name`
         * is already taken on the map. `@onLoad` is not called then.
         */
        onError?: (err: unknown) => void;
        /** Parent component for destroyable association (pre-bound by parent). */
        parent?: MapLibreGL;
    };
}
/**
 * Passed to `@onError` when `@name` is already an image on the map that this component
 * did not add: one from the style's sprite, from the app, or from another `<map.image>`.
 */
export declare class ImageNameTakenError extends Error {
    imageName: string;
    constructor(imageName: string);
}
/** Error thrown when an SVG image fails to load. Contains the original load event. */
export declare class SvgLoadError extends Error {
    event: Event | string;
    constructor(message: string, event: Event | string);
}
/**
 * Loads an image from a URL and registers it on the map for use in symbol layers.
 * Handles both raster (PNG/JPEG via `map.loadImage`) and SVG images (via `<img>`).
 * The image is removed from the map when the component is destroyed.
 *
 * @access `<MapLibreGL>` as `map.image`
 * @example
 * ```gts
 * <MapLibreGL @initOptions={{this.mapOptions}} as |map|>
 *   <map.image @url="/icons/pin.png" @name="pin-icon" @onLoad={{this.onImageReady}} />
 * </MapLibreGL>
 * ```
 */
export default class MapLibreGLImage extends Component<MapLibreGLImageSignature> {
    /** @internal */
    _lastName?: string;
    private _lastLoadUrl?;
    private _lastLoadName?;
    private _lastLoadWidth?;
    private _lastLoadHeight?;
    private _lastLoadOptions?;
    private _endLoadWait?;
    private _load;
    /** @internal */
    get onError(): (err: unknown) => void;
    /** @internal */
    get onLoad(): () => void;
    /** @internal */
    get isSvg(): boolean;
    /** @internal */
    constructor(owner: Owner, args: MapLibreGLImageSignature['Args']);
    /** @internal */
    loadImage: (url: MapLibreGLImageSignature["Args"]["url"], name: MapLibreGLImageSignature["Args"]["name"], options?: MapLibreGLImageSignature["Args"]["options"], width?: MapLibreGLImageSignature["Args"]["width"], height?: MapLibreGLImageSignature["Args"]["height"]) => void;
    private fetchImage;
    /** @internal */
    _onLoadError: (load: number, error: unknown) => void;
    /** @internal */
    _onImage: (load: number, url: MapLibreGLImageSignature["Args"]["url"], name: MapLibreGLImageSignature["Args"]["name"], options?: MapLibreGLImageSignature["Args"]["options"], image?: Parameters<MaplibreMap["addImage"]>[1]) => void;
}
//# sourceMappingURL=maplibre-gl-image.d.ts.map