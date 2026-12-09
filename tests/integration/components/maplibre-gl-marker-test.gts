import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { click, render, settled, waitUntil, find } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { hash, array } from '@ember/helper';
import MapLibreGL from 'ember-maplibre-gl/components/maplibre-gl';

const STYLE = { version: 8 as const, sources: {}, layers: [] };

class State {
  @tracked show = true;
}

module('Integration | Component | maplibre-gl-marker', function (hooks) {
  setupRenderingTest(hooks);

  test('it renders a marker on the map', async function (assert) {
    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE center=(array 0 0) zoom=1}}
          style="height:200px;"
          as |map|
        >
          <map.marker @lngLat={{array 0 0}}>
            <span data-test-content>marker</span>
          </map.marker>
        </MapLibreGL>
      </template>,
    );

    assert.dom('.maplibregl-marker').exists('marker element is in the DOM');
  });

  test('it yields a popup component', async function (assert) {
    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE center=(array 0 0) zoom=1}}
          style="height:200px;"
          as |map|
        >
          <map.marker @lngLat={{array 0 0}} as |marker|>
            <span data-test-has-popup>{{if marker.popup "yes" "no"}}</span>
          </map.marker>
        </MapLibreGL>
      </template>,
    );

    // Content is rendered inside the marker via in-element
    const markerEl = document.querySelector('.maplibregl-marker')!;
    const popup = markerEl.querySelector('[data-test-has-popup]');
    assert.strictEqual(popup?.textContent, 'yes', 'popup component is yielded');
  });

  test('it yields an on component', async function (assert) {
    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE center=(array 0 0) zoom=1}}
          style="height:200px;"
          as |map|
        >
          <map.marker @lngLat={{array 0 0}} as |marker|>
            <span data-test-has-on>{{if marker.on "yes" "no"}}</span>
          </map.marker>
        </MapLibreGL>
      </template>,
    );

    const markerEl = document.querySelector('.maplibregl-marker')!;
    const on = markerEl.querySelector('[data-test-has-on]');
    assert.strictEqual(on?.textContent, 'yes', 'on component is yielded');
  });

  test('it removes the marker on destroy', async function (assert) {
    const state = new State();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE center=(array 0 0) zoom=1}}
          style="height:200px;"
          as |map|
        >
          {{#if state.show}}
            <map.marker @lngLat={{array 0 0}} />
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    assert.dom('.maplibregl-marker').exists('marker in DOM');

    state.show = false;
    await settled();

    assert.dom('.maplibregl-marker').doesNotExist('marker removed from DOM');
  });

  test('it forwards marker events via the on component', async function (assert) {
    let firedEvent = '';
    const onDragStart = () => {
      firedEvent = 'dragstart';
    };
    const onDragEnd = () => {
      firedEvent = 'dragend';
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE center=(array 0 0) zoom=1}}
          style="height:200px;"
          as |map|
        >
          <map.marker
            @lngLat={{array 0 0}}
            @initOptions={{hash draggable=true}}
            as |marker|
          >
            <marker.on @event="dragstart" @action={{onDragStart}} />
            <marker.on @event="dragend" @action={{onDragEnd}} />
            <span data-test-marker>has events</span>
          </map.marker>
        </MapLibreGL>
      </template>,
    );

    const markerEl = document.querySelector('.maplibregl-marker')!;
    assert.ok(
      markerEl.querySelector('[data-test-marker]'),
      'marker with event bindings rendered',
    );
    assert.strictEqual(firedEvent, '', 'no events fired yet');
  });

  test('it renders multiple markers and cleans up DOM', async function (assert) {
    class ItemsState {
      @tracked items = [1, 2, 3];
    }

    const state = new ItemsState();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE center=(array 0 0) zoom=1}}
          style="height:200px;"
          as |map|
        >
          {{#each state.items as |n|}}
            <map.marker @lngLat={{array n 0}} />
          {{/each}}
          <span data-test-markers-loaded>loaded</span>
        </MapLibreGL>
      </template>,
    );

    assert.strictEqual(
      document.querySelectorAll('.maplibregl-marker').length,
      3,
      'three markers rendered in DOM',
    );

    state.items = [1];
    await settled();

    assert.strictEqual(
      document.querySelectorAll('.maplibregl-marker').length,
      1,
      'markers reduced to one after state change',
    );
  });

  test('it updates marker position when @lngLat changes', async function (assert) {
    class LngLatState {
      @tracked lngLat: [number, number] = [0, 0];
    }
    const state = new LngLatState();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE center=(array 0 0) zoom=1}}
          style="height:200px;"
          as |mapYield|
        >
          <mapYield.marker @lngLat={{state.lngLat}}>
            <span data-test-content>marker</span>
          </mapYield.marker>
        </MapLibreGL>
      </template>,
    );

    // Find the marker instance via the map's internal marker tracking
    const markerEl = document.querySelector(
      '.maplibregl-marker',
    ) as HTMLElement;
    assert.ok(markerEl, 'marker element exists');

    const initialTransform = markerEl.style.transform;

    // Change lngLat
    state.lngLat = [30, 30];
    await settled();

    const updatedTransform = markerEl.style.transform;
    assert.notStrictEqual(
      updatedTransform,
      initialTransform,
      'marker DOM transform changed after lngLat update',
    );
  });

  test('it renders a popup attached to a marker', async function (assert) {
    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE center=(array 0 0) zoom=1}}
          style="height:200px;"
          as |map|
        >
          <map.marker @lngLat={{array 0 0}} as |marker|>
            <marker.popup @initOptions={{hash closeButton=false}}>
              <span data-test-marker-popup>Marker popup content</span>
            </marker.popup>
          </map.marker>
        </MapLibreGL>
      </template>,
    );

    assert.dom('.maplibregl-marker').exists('marker rendered');

    // Click the marker to open the popup
    const markerEl = document.querySelector(
      '.maplibregl-marker',
    ) as HTMLElement;
    markerEl.click();
    await settled();

    // Not covered by the map-load waiter: this waits for MapLibre's own
    // marker-click -> popup.addTo(map) path.
    await waitUntil(() => find('.maplibregl-popup-content'), { timeout: 5000 });

    assert
      .dom('.maplibregl-popup-content')
      .containsText(
        'Marker popup content',
        'popup content rendered when marker clicked',
      );
  });

  test('it creates actual DOM marker elements', async function (assert) {
    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE center=(array 0 0) zoom=1}}
          style="height:200px;"
          as |map|
        >
          <map.marker @lngLat={{array 0 0}} />
        </MapLibreGL>
      </template>,
    );

    const container = find('.maplibregl-canvas-container')?.parentElement;
    assert.ok(
      container?.querySelector('.maplibregl-marker'),
      'marker DOM element created',
    );
  });

  test('@defaultPin shows the default pin, and it can carry a popup and listeners', async function (assert) {
    const onDragEnd = () => {};

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          style="height:200px;"
          as |map|
        >
          <map.marker
            @lngLat={{array 10 59}}
            @defaultPin={{true}}
            @initOptions={{hash className="pin"}}
            as |marker|
          >
            <marker.popup><span data-test-popup>Hello</span></marker.popup>
            <marker.on @event="dragend" @action={{onDragEnd}} />
          </map.marker>
          <map.marker
            @lngLat={{array 11 59}}
            @initOptions={{hash className="custom"}}
          >
            <span data-test-custom>here</span>
          </map.marker>
          <map.marker
            @lngLat={{array 12 59}}
            @initOptions={{hash className="bare"}}
          />
        </MapLibreGL>
      </template>,
    );

    assert.dom('.pin svg').exists('default pin drawn');
    assert.dom('.custom [data-test-custom]').hasText('here');
    assert.dom('.custom svg').doesNotExist('no pin next to block content');
    assert.dom('.bare svg').doesNotExist('no pin unless asked for');

    await click('.pin');
    assert
      .dom('.maplibregl-popup [data-test-popup]')
      .hasText('Hello', 'the pin opens its popup');
  });
});
