import { assert } from '@ember/debug';
import { Map, Marker, Popup, type MapOptions } from 'maplibre-gl';

/**
 * A map library to use in place of MapLibre GL JS: an object with its `Map`, `Marker`
 * and `Popup` classes, such as the `mapbox-gl` module.
 */
export interface MapLibrary {
  Map: new (...args: never[]) => unknown;
  /** MapLibre's when left out. */
  Marker?: new (...args: never[]) => unknown;
  /** MapLibre's when left out. */
  Popup?: new (...args: never[]) => unknown;
}

/** A map constructor alone. Markers and popups then come from MapLibre GL JS. */
export type MapConstructor = new (...args: never[]) => unknown;

/** The library as the components use it: typed as MapLibre, whichever library it is. */
export interface Library {
  Map: new (options: MapOptions) => Map;
  Marker: typeof Marker;
  Popup: typeof Popup;
}

export const maplibre: Library = { Map, Marker, Popup };

export function resolveLibrary(mapLib?: MapLibrary | MapConstructor): Library {
  if (!mapLib) return maplibre;
  if (typeof mapLib === 'function') {
    return { ...maplibre, Map: mapLib as unknown as Library['Map'] };
  }
  const library = mapLib as unknown as Partial<Library>;
  assert(
    '@mapLib must be a map constructor or an object with a `Map` class',
    typeof library.Map === 'function',
  );
  return {
    Map: library.Map,
    Marker: library.Marker ?? maplibre.Marker,
    Popup: library.Popup ?? maplibre.Popup,
  };
}
