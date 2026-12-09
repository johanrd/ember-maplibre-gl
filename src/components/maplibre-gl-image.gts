import Component from '@glimmer/component';
import { assert } from '@ember/debug';
import type MapLibreGL from './maplibre-gl.gts';
import {
  associateDestroyableChild,
  isDestroyed,
  isDestroying,
  registerDestructor,
} from '@ember/destroyable';
import { buildWaiter } from '@ember/test-waiters';
import { beginWait } from '../-private/wait.ts';
import type { Map as MaplibreMap } from 'maplibre-gl';
import type Owner from '@ember/owner';
import {
  consumeStyleRevision,
  isStyleLoaded,
} from '../-private/style-revision.ts';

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

function noop() {}

// Holds settled() open while an image loads, so it is on the map once
// `await render()` returns.
const imageWaiter = buildWaiter('ember-maplibre-gl:image-load');

/**
 * Passed to `@onError` when `@name` is already an image on the map that this component
 * did not add: one from the style's sprite, from the app, or from another `<map.image>`.
 */
export class ImageNameTakenError extends Error {
  imageName: string;

  constructor(imageName: string) {
    super(`An image named "${imageName}" already exists.`);
    this.imageName = imageName;
  }
}

/** Error thrown when an SVG image fails to load. Contains the original load event. */
export class SvgLoadError extends Error {
  event: Event | string;

  constructor(message: string, event: Event | string) {
    super(message);
    this.event = event;
  }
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
  private _lastLoadUrl?: typeof this.args.url;
  private _lastLoadName?: string;
  private _lastLoadWidth?: typeof this.args.width;
  private _lastLoadHeight?: typeof this.args.height;
  private _lastLoadOptions?: typeof this.args.options;
  private _endLoadWait?: () => void;
  private _load = 0;

  /** @internal */
  get onError() {
    return this.args.onError || noop;
  }
  /** @internal */
  get onLoad() {
    return this.args.onLoad || noop;
  }

  /** @internal */
  get isSvg(): boolean {
    const url = this.args.url;
    if (!url || typeof url !== 'string') {
      return false;
    }
    return /\.svg(?:[?#]|$)/i.test(url) || url.startsWith('data:image/svg+xml');
  }

  /** @internal */
  constructor(owner: Owner, args: MapLibreGLImageSignature['Args']) {
    super(owner, args);

    assert(
      '`map` argument is required for `MapLibreGLImage` component',
      args.map,
    );
    assert(
      '`name` argument is required for `MapLibreGLImage` component',
      args.name,
    );

    if (args.parent) associateDestroyableChild(args.parent, this);
    registerDestructor(this, () => {
      this._endLoadWait?.();
      try {
        // Only the image this component added, by its @name.
        if (this._lastName && this.args.map?.hasImage(this._lastName)) {
          this.args.map.removeImage(this._lastName);
        }
      } catch {
        // Map may be in a broken state (e.g. WebGL context lost)
      }
    });
  }

  /** @internal */
  loadImage = (
    url: MapLibreGLImageSignature['Args']['url'],
    name: MapLibreGLImageSignature['Args']['name'],
    options?: MapLibreGLImageSignature['Args']['options'],
    width?: MapLibreGLImageSignature['Args']['width'],
    height?: MapLibreGLImageSignature['Args']['height'],
  ) => {
    const { map } = this.args;
    consumeStyleRevision(map);
    // A new style drops the image, so load it again then.
    const dropped =
      this._lastName !== undefined &&
      isStyleLoaded(map) &&
      !map.hasImage(this._lastName);
    if (
      url === this._lastLoadUrl &&
      name === this._lastLoadName &&
      width === this._lastLoadWidth &&
      height === this._lastLoadHeight &&
      options === this._lastLoadOptions &&
      !dropped
    )
      return;
    this._lastLoadUrl = url;
    this._lastLoadName = name;
    this._lastLoadWidth = width;
    this._lastLoadHeight = height;
    this._lastLoadOptions = options;

    // A newer load replaces any in-flight one, whose result _onImage discards.
    this._endLoadWait?.();

    // While the style is unloaded (a lost WebGL context, or a new style loading) the
    // image cannot be removed, and stays this component's.
    if (isStyleLoaded(map)) {
      if (this._lastName && map.hasImage(this._lastName)) {
        map.removeImage(this._lastName);
      }
      this._lastName = undefined;
    }

    const load = ++this._load;

    if (!url) {
      return;
    }

    const endWait = beginWait(imageWaiter, `the image "${name}"`);
    this._endLoadWait = endWait;

    if (this.isSvg) {
      const image = new Image();
      if (width) {
        image.width = width;
      }

      if (height) {
        image.height = height;
      }

      const loaded = new Promise<void>((resolve, reject) => {
        image.onload = () => resolve();
        image.onerror = reject;
        image.src = url;
      });
      void loaded
        .then(
          () => this._onImage(load, url, name, options, image),
          (event: Event | string) => {
            throw new SvgLoadError('Failed to load svg', event);
          },
        )
        .then(this._onAdded, (error) => this._onLoadError(load, error))
        .finally(endWait);
    } else {
      this.fetchImage(url)
        .then((data) => this._onImage(load, url, name, options, data))
        .then(this._onAdded, (error) => this._onLoadError(load, error))
        .finally(endWait);
    }
  };

  // MapLibre GL returns a promise; Mapbox GL calls back.
  private fetchImage(url: string) {
    type MapImage = Parameters<MaplibreMap['addImage']>[1];
    type LoadImage = (
      url: string,
      callback: (error?: Error | null, image?: MapImage) => void,
    ) => Promise<{ data: MapImage }> | undefined;

    return new Promise<MapImage>((resolve, reject) => {
      const map = this.args.map as unknown as { loadImage: LoadImage };
      const promise = map.loadImage(url, (error, image) =>
        error || !image
          ? reject(error ?? new Error(`Could not load image "${url}"`))
          : resolve(image),
      );
      promise?.then(({ data }) => resolve(data), reject);
    });
  }

  /** @internal */
  _onLoadError = (load: number, error: unknown) => {
    if (isDestroying(this) || isDestroyed(this) || load !== this._load) return;
    this.onError(error);
  };

  /** @internal */
  _onImage = (
    load: number,
    url: MapLibreGLImageSignature['Args']['url'],
    name: MapLibreGLImageSignature['Args']['name'],
    options?: MapLibreGLImageSignature['Args']['options'],
    image?: Parameters<MaplibreMap['addImage']>[1],
  ) => {
    if (isDestroying(this) || isDestroyed(this)) {
      return;
    }

    // Stale: a newer load started, or the arguments changed and one will.
    if (
      load !== this._load ||
      this.args.url !== url ||
      this.args.name !== name
    ) {
      return;
    }

    const { map } = this.args;

    if (!isStyleLoaded(map)) {
      // Loaded while a new style loads: load again after its 'style.load'.
      this._lastLoadUrl = undefined;
      return;
    }

    // Still there from before the style was unloaded: taken as this component's own.
    if (this._lastName && map.hasImage(this._lastName)) {
      map.removeImage(this._lastName);
    }
    this._lastName = undefined;

    // Not this component's image: adding fails, and removing it later would take it
    // from whoever owns it.
    if (map.hasImage(name)) {
      // Try again when a later style may no longer have it.
      this._lastLoadUrl = undefined;
      if (!this.args.onError) {
        console.warn(
          `ember-maplibre-gl: image "${name}" is not added, because the map already has an image with that name.`,
        );
      }
      throw new ImageNameTakenError(name);
    }

    map.addImage(name, image!, options);

    this._lastName = name;
    return true;
  };

  // Outside _onImage, so that an error in @onLoad does not reach @onError.
  private _onAdded = (added?: boolean) => {
    if (added) this.onLoad();
  };

  <template>{{this.loadImage @url @name @options @width @height}}</template>
}
