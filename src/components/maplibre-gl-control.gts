import {
  associateDestroyableChild,
  registerDestructor,
} from '@ember/destroyable';
import Component from '@glimmer/component';
import { assert } from '@ember/debug';
import { hash } from '@ember/helper';
import MapLibreGLOn from './maplibre-gl-on.gts';
import type MapLibreGL from './maplibre-gl.gts';
import type { WithBoundArgs } from '@glint/template';
import type { Evented, IControl, Map as MaplibreMap } from 'maplibre-gl';
import type Owner from '@ember/owner';

/**
 * Resolves toMapLibre [ControlPosition ↗](https://maplibre.org/maplibre-gl-js/docs/API/type-aliases/ControlPosition/) type.
 *
 * One of `"top-left"`, `"top-right"`, `"bottom-left"`, or `"bottom-right"`.
 */
export type ControlPosition = Parameters<MaplibreMap['addControl']>['1'];

/** Signature for {@link MapLibreGLControl}. */
export interface MapLibreGLControlSignature {
  Args: {
    /** The MapLibre map instance (pre-bound by parent). */
    map: MaplibreMap;
    /** A MapLibre IControl instance. Controls that extend Evented (e.g. `GeolocateControl`) support event binding via the yielded `on` component. */
    control: IControl;
    /** Corner placement: "top-left", "top-right", "bottom-left", or "bottom-right". */
    position: ControlPosition;
    /** Parent component for destroyable association (pre-bound by parent). */
    parent?: MapLibreGL;
  };
  Blocks: {
    /** Yields an `on` component for listening to control events (e.g. geolocate). */
    default: [
      {
        /** Listen to control events. Pre-bound with eventSource. Only works for controls that extend Evented. */
        on: WithBoundArgs<typeof MapLibreGLOn, 'eventSource'>;
      },
    ];
  };
}

/**
 * Adds a UI control to the map (navigation, scale, attribution, geolocation, etc.).
 * The control is removed when the component is destroyed. Reactively updates
 * when `@control` or `@position` changes.
 *
 * @access `<MapLibreGL>` as `map.control`
 * @example
 * ```gts
 * <MapLibreGL @initOptions={{this.mapOptions}} as |map|>
 *   <map.control @control={{this.navControl}} @position="top-right" />
 * </MapLibreGL>
 * ```
 */
export default class MapLibreGLControl extends Component<MapLibreGLControlSignature> {
  /** @internal */
  private _currentControl?: IControl;
  private _currentPosition?: MapLibreGLControlSignature['Args']['position'];

  /** @internal */
  constructor(owner: Owner, args: MapLibreGLControlSignature['Args']) {
    super(owner, args);

    assert(
      '`map` argument is required for `MapLibreGLControl` component',
      args.map,
    );
    assert(
      '`control` argument is required for `MapLibreGLControl` component',
      args.control,
    );

    const { control, position, map } = args;
    this._currentControl = control;
    this._currentPosition = position;
    map.addControl(control, position);

    if (args.parent) associateDestroyableChild(args.parent, this);

    registerDestructor(this, () => {
      try {
        if (this._currentControl)
          this.args.map?.removeControl(this._currentControl);
      } catch {
        // Map may be in a broken state (e.g. WebGL context lost)
      }
    });
  }

  /** @internal */
  updateControl = (
    control: IControl,
    position: MapLibreGLControlSignature['Args']['position'],
  ) => {
    if (control === this._currentControl && position === this._currentPosition)
      return;

    if (this._currentControl) {
      try {
        this.args.map.removeControl(this._currentControl);
      } catch {
        // Map may be in a broken state
      }
    }

    this._currentControl = control;
    this._currentPosition = position;
    if (control) this.args.map.addControl(control, position);
  };

  /** @internal */
  get eventSource(): Evented | undefined {
    // From the argument, so that the yielded `on` follows a new @control.
    const ctrl = this.args.control;
    return ctrl && 'on' in ctrl && typeof ctrl.on === 'function'
      ? (ctrl as unknown as Evented)
      : undefined;
  }

  <template>
    {{this.updateControl @control @position}}
    {{yield (hash on=(component MapLibreGLOn eventSource=this.eventSource))}}
  </template>
}
