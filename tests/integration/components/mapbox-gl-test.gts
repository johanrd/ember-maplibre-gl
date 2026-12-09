import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { hash, array } from '@ember/helper';
import MapLibreGL from 'ember-maplibre-gl/components/maplibre-gl';
import mapboxgl from 'mapbox-gl';
import sinon from 'sinon';
import type { Map, GeoJSONSource } from 'maplibre-gl';
import type { FeatureCollection } from 'geojson';

// Mapbox GL JS v1 draws an inline style without an access token.
const STYLE = { version: 8 as const, sources: {}, layers: [] };
// @reuseMaps needs a style URL. A blob URL keeps the test off the network.
const STYLE_URL = URL.createObjectURL(
  new Blob([JSON.stringify(STYLE)], { type: 'application/json' }),
);

const PNG_DATA_URL =
  'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgqNn/HwAD9gI71V1GUAAAAABJRU5ErkJggg==';
const SVG_DATA_URL = `data:image/svg+xml,${encodeURIComponent(
  '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"></svg>',
)}`;

const point = (lng: number): FeatureCollection => ({
  type: 'FeatureCollection',
  features: [
    {
      type: 'Feature',
      properties: {},
      geometry: { type: 'Point', coordinates: [lng, 0] },
    },
  ],
});

class State {
  @tracked show = true;
  @tracked lngLat: [number, number] = [0, 0];
  @tracked data = point(0);
  @tracked color = '#ff0000';
  @tracked control = new mapboxgl.NavigationControl();
}

module('Integration | Mapbox GL JS via @mapLib', function (hooks) {
  setupRenderingTest(hooks);

  test('the map is a Mapbox GL map', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => (map = m);

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLib={{mapboxgl}}
          @mapLoaded={{setMap}}
          style="height:100px;"
        />
      </template>,
    );

    assert.true(map instanceof mapboxgl.Map);
    assert.dom('.mapboxgl-map canvas.mapboxgl-canvas').exists();
  });

  test('a marker with a popup uses the Mapbox classes, moves and is removed', async function (assert) {
    const state = new State();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLib={{mapboxgl}}
          style="height:200px;"
          as |map|
        >
          {{#if state.show}}
            <map.marker @lngLat={{state.lngLat}} as |marker|>
              <span data-test-marker>here</span>
              <marker.popup><span data-test-popup>hi</span></marker.popup>
            </map.marker>
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    assert.dom('.mapboxgl-marker [data-test-marker]').hasText('here');
    assert.dom('.maplibregl-marker').doesNotExist();

    const marker = document.querySelector<HTMLElement>('.mapboxgl-marker')!;
    const before = marker.style.transform;

    state.lngLat = [20, 20];
    await settled();
    assert.notStrictEqual(marker.style.transform, before, 'the marker moved');

    marker.click();
    await settled();
    assert.dom('.mapboxgl-popup [data-test-popup]').hasText('hi');

    state.show = false;
    await settled();
    assert.dom('.mapboxgl-marker').doesNotExist();
    assert.dom('.mapboxgl-popup').doesNotExist();
  });

  test('a standalone popup opens, follows @lngLat and is removed', async function (assert) {
    const state = new State();
    const onClose = () => assert.step('close');

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLib={{mapboxgl}}
          style="height:200px;"
          as |map|
        >
          {{#if state.show}}
            <map.popup @lngLat={{state.lngLat}} as |popup|>
              <span data-test-popup>hi</span>
              <popup.on @event="close" @action={{onClose}} />
            </map.popup>
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    assert.dom('.mapboxgl-popup [data-test-popup]').hasText('hi');

    document
      .querySelector<HTMLElement>('.mapboxgl-popup-close-button')!
      .click();
    await settled();
    assert.verifySteps(['close']);
    assert.dom('.mapboxgl-popup').doesNotExist();

    state.lngLat = [5, 5];
    await settled();
    assert.dom('.mapboxgl-popup').exists('a new @lngLat reopens it');

    state.show = false;
    await settled();
    assert.dom('.mapboxgl-popup').doesNotExist();
  });

  test('a source and its layer are added, updated and removed', async function (assert) {
    const errors: string[] = [];
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
      m.on('error', (e) => errors.push(e.error.message));
    };
    const state = new State();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLib={{mapboxgl}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          {{#if state.show}}
            <m.source
              @sourceId="points"
              @options={{hash type="geojson" data=state.data}}
              as |source|
            >
              <source.layer
                @options={{hash
                  id="points-layer"
                  type="circle"
                  paint=(hash circle-color=state.color)
                }}
              />
            </m.source>
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    const source = () => map!.getSource<GeoJSONSource>('points')!;
    assert.strictEqual(source().serialize().data, state.data);
    assert.strictEqual(map!.getLayer('points-layer')?.source, 'points');

    state.data = point(10);
    state.color = '#00ff00';
    await settled();
    assert.strictEqual(source().serialize().data, state.data, 'setData');
    assert.strictEqual(
      map!.getPaintProperty('points-layer', 'circle-color'),
      '#00ff00',
      'setPaintProperty',
    );

    state.show = false;
    await settled();
    assert.notOk(map!.getLayer('points-layer'), 'layer removed');
    assert.notOk(map!.getSource('points'), 'source removed');
    assert.deepEqual(errors, [], 'no map error events');
  });

  test('images load from a raster and an SVG url, and are removed', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => (map = m);
    const state = new State();
    const loaded: string[] = [];
    const onLoad = (name: string) => () => loaded.push(name);

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLib={{mapboxgl}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          {{#if state.show}}
            <m.image
              @name="raster"
              @url={{PNG_DATA_URL}}
              @onLoad={{onLoad "raster"}}
            />
            <m.image
              @name="vector"
              @url={{SVG_DATA_URL}}
              @onLoad={{onLoad "vector"}}
            />
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    assert.deepEqual(loaded.sort(), ['raster', 'vector'], 'both loaded');
    assert.true(map!.hasImage('raster'));
    assert.true(map!.hasImage('vector'));

    state.show = false;
    await settled();
    assert.false(map!.hasImage('raster'));
    assert.false(map!.hasImage('vector'));
  });

  test('a failed image load calls onError', async function (assert) {
    const onError = () => assert.step('error');

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLib={{mapboxgl}}
          style="height:100px;"
          as |m|
        >
          <m.image
            @name="missing"
            @url="/missing-image.png"
            @onError={{onError}}
          />
        </MapLibreGL>
      </template>,
    );

    assert.verifySteps(['error']);
  });

  test('a control is added, swapped and removed, and map.on listens', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => (map = m);
    const state = new State();
    const onZoom = () => assert.step('zoom');

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLib={{mapboxgl}}
          @mapLoaded={{setMap}}
          style="height:200px;"
          as |m|
        >
          {{#if state.show}}
            {{! @glint-expect-error: a Mapbox control, typed by @types/mapbox-gl }}
            <m.control @control={{state.control}} @position="top-right" />
            <m.on @event="zoomend" @action={{onZoom}} />
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    assert.dom('.mapboxgl-ctrl-zoom-in').exists();

    map!.jumpTo({ zoom: 3 });
    assert.verifySteps(['zoom']);

    state.show = false;
    await settled();
    assert.dom('.mapboxgl-ctrl-zoom-in').doesNotExist();

    map!.jumpTo({ zoom: 4 });
    assert.verifySteps([], 'listener removed');
  });

  test('map.call calls a map method', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => (map = m);

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLib={{mapboxgl}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.call @func="setZoom" @positionalArguments={{array 5}} />
        </MapLibreGL>
      </template>,
    );

    assert.strictEqual(map!.getZoom(), 5);
  });

  test('sources, layers and images are added again after setStyle()', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => (map = m);
    const state = new State();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLib={{mapboxgl}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="points"
            @options={{hash type="geojson" data=state.data}}
            as |source|
          >
            <source.layer @options={{hash id="points-layer" type="circle"}} />
          </m.source>
          <m.image @name="raster" @url={{PNG_DATA_URL}} />
        </MapLibreGL>
      </template>,
    );

    map!.setStyle(
      {
        version: 8,
        sources: {},
        layers: [{ id: 'background', type: 'background' }],
      },
      { diff: false },
    );
    await settled();

    assert.ok(map!.getLayer('background'), 'the new style is in');
    assert.ok(map!.getSource('points'), 'source added again');
    assert.ok(map!.getLayer('points-layer'), 'layer added again');
    assert.true(map!.hasImage('raster'), 'image added again');
  });

  test('@reuseMaps reuses the Mapbox map, and not for a MapLibre component', async function (assert) {
    class Reuse {
      @tracked show: 'mapbox' | 'maplibre' | undefined = 'mapbox';
    }
    const state = new Reuse();
    const maps: Map[] = [];
    const setMap = (m: Map) => maps.push(m);
    const isMapbox = (show: Reuse['show']) => show === 'mapbox';

    await render(
      <template>
        {{#if (isMapbox state.show)}}
          <MapLibreGL
            @initOptions={{hash style=STYLE_URL center=(array 10 60)}}
            @mapLib={{mapboxgl}}
            @reuseMaps={{true}}
            @mapLoaded={{setMap}}
            style="height:200px;"
          >
            <span data-test-loaded>loaded</span>
          </MapLibreGL>
        {{else if state.show}}
          <MapLibreGL
            @initOptions={{hash style=STYLE_URL}}
            @reuseMaps={{true}}
            @mapLoaded={{setMap}}
            style="height:200px;"
          />
        {{/if}}
      </template>,
    );

    state.show = undefined;
    await settled();
    state.show = 'mapbox';
    await settled();

    assert.strictEqual(maps[1], maps[0], 'the same Mapbox map');
    assert.false(Number.isNaN(maps[1]!.getZoom()), 'zoom survives the reuse');
    assert.dom('.mapboxgl-map canvas').exists('its canvas moved along');
    assert.dom('[data-test-loaded]').exists();

    state.show = undefined;
    await settled();
    state.show = 'maplibre';
    await settled();

    assert.false(
      maps[2] instanceof mapboxgl.Map,
      'a MapLibre component gets a MapLibre map',
    );

    // The pool is module-global and never evicts. A map whose style changed is
    // removed on teardown, not pooled.
    maps[2]!.setStyle(STYLE, { diff: false });
    await settled();
    state.show = undefined;
    await settled();

    state.show = 'mapbox';
    await settled();
    assert.strictEqual(maps[3], maps[0], 'the Mapbox map was still pooled');
    maps[3]!.setStyle(STYLE, { diff: false });
    await settled();
    const remove = sinon.spy(maps[3]!, 'remove');
    state.show = undefined;
    await settled();
    assert.true(remove.calledOnce, 'nothing is left in the pool');
  });
});
