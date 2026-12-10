import { assert } from '@ember/debug';
import { Popup, Marker, Map } from 'maplibre-gl';

/**
 * A map library to use in place of MapLibre GL JS: an object with its `Map`, `Marker`
 * and `Popup` classes, such as the `mapbox-gl` module.
 */

/** A map constructor alone. Markers and popups then come from MapLibre GL JS. */

/** The library as the components use it: typed as MapLibre, whichever library it is. */

const maplibre = {
  Map,
  Marker,
  Popup
};
function resolveLibrary(mapLib) {
  if (!mapLib) return maplibre;
  if (typeof mapLib === 'function') {
    return {
      ...maplibre,
      Map: mapLib
    };
  }
  const library = mapLib;
  assert('@mapLib must be a map constructor or an object with a `Map` class', typeof library.Map === 'function');
  return {
    Map: library.Map,
    Marker: library.Marker ?? maplibre.Marker,
    Popup: library.Popup ?? maplibre.Popup
  };
}

export { maplibre, resolveLibrary };
//# sourceMappingURL=library.js.map
